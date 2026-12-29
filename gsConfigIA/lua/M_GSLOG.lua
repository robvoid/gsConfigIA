-- gsConfigIA u010: 消息记录（战斗日志）按人员过滤
--
-- 数据源：InfinityUI UI.MENU 里的全局 combatLog（引擎维护的格式化消息行数组）。
-- 安装期把 UI.MENU 三个消息框列表的 table/text 从 combatLog 改成本文件的
-- 全局表 gsLogView（原地重建，不替换表对象）。筛选按钮通过 EEex 模板注入到
-- 三个消息菜单（gslogui.menu）：第一行 [全部] [各队员，最多 6 个] [其它] 最多 8 格，
-- 选中具体队员后第二行出现 [全部] [施法] [无效] [伤害] [效果移除]；
-- 选中的按钮文本用 [] 包起；解锁消息框宽度不足时第一行自动折成两行。
--
-- 顶层只放纯 Lua；引擎调用都在 EEex 回调与每帧 tick（UI.MENU 的 WORLD_ACTIONBAR
-- 逐帧 enabled 表达式）里执行。

gsLogView = gsLogView or {}

local gsLogFilterKind = "all"   -- "all" | "member" | "other"
local gsLogFilterName = nil
local gsLogSubFilter = "all"    -- "all" | "cast" | "invalid" | "damage" | "removed"
local gsLogNames = {}
local gsLogNamesSig = ""
local gsLogLastCount = -1
local gsLogLastFirst = nil
local gsLogLastLast = nil
local gsLogLastFilterKey = nil
local gsLogLastPartySig = nil
local gsLogLastNameCheck = -1
local gsLogFrame = 0
local gsLogBtns = {}
local gsLogSlotPx = {}
local gsLogSubPx = {}
local gsLogLoadWarned = false
local gsLogInjectWarned = false

local GSLOG_MAX_SLOTS = 8
local GSLOG_SUB_SLOTS = 5
local GSLOG_SUB_DEFS = {
	{ key = "all", label = "全部" },
	{ key = "cast", label = "施法" },
	{ key = "invalid", label = "无效" },
	{ key = "damage", label = "伤害" },
	{ key = "removed", label = "效果移除" },
}

local function gsLogStripColors(s)
	if type(s) ~= "string" then return "" end
	s = string.gsub(s, "%^0x%x%x%x%x%x%x%x%x", "")
	s = string.gsub(s, "%^%-", "")
	return s
end

local function gsLogCharLen(b)
	if b >= 240 then return 4 end
	if b >= 224 then return 3 end
	if b >= 192 then return 2 end
	return 1
end

local function gsLogTextPx(s)
	local i, n, px = 1, #s, 0
	while i <= n do
		local b = string.byte(s, i) or 0
		if b < 128 then px = px + 6 else px = px + 13 end
		i = i + gsLogCharLen(b)
	end
	return px
end

local function gsLogFitText(s, maxPx)
	if type(s) ~= "string" then return "" end
	if maxPx <= 0 then return "" end
	if gsLogTextPx(s) <= maxPx then return s end
	local ell = ".."
	local ellPx = 12
	local limit = maxPx - ellPx
	if limit < 13 then limit = 13 end
	local out = {}
	local px = 0
	local i, n = 1, #s
	while i <= n do
		local b = string.byte(s, i) or 0
		local len = gsLogCharLen(b)
		local w = (b < 128) and 6 or 13
		if px + w > limit then break end
		out[#out + 1] = string.sub(s, i, i + len - 1)
		px = px + w
		i = i + len
	end
	local res = table.concat(out) .. ell
	if #out == 0 then res = ell end
	return res
end

local function gsLogHasName(name)
	if not name or name == "" then return false end
	for i = 1, #gsLogNames do
		if gsLogNames[i] == name then return true end
	end
	return false
end

local function gsLogLineHasAnyName(stripped, names)
	for i = 1, #names do
		local nm = names[i]
		if nm ~= "" and string.find(stripped, nm, 1, true) then
			return true
		end
	end
	return false
end

local function gsLogTrim(s)
	s = string.gsub(s, "^%s+", "")
	s = string.gsub(s, "%s+$", "")
	return s
end

local function gsLogSplitLine(stripped)
	local label, body = string.match(stripped, "^([^:：]-)[:：]%s*(.*)$")
	if label then
		return gsLogTrim(label), gsLogTrim(body)
	end
	return "", gsLogTrim(stripped)
end

local function gsLogIsDamageBody(body)
	if string.find(body, "点.-伤害", 1, false) then return true end
	local lower = string.lower(body)
	if string.find(lower, "^takes .- damage", 1, false) then return true end
	if string.find(lower, " damage from ", 1, true) then return true end
	return false
end

local function gsLogIsInvalidBody(body)
	local b = string.gsub(gsLogTrim(body), "[%.。!！%s]+$", "")
	if b == "武器无效" or b == "法术无效" then return true end
	local lower = string.lower(b)
	return lower == "weapon ineffective" or lower == "spell ineffective"
end

local function gsLogIsCastBody(body)
	if body == "" then return false end
	if string.find(body, "失败", 1, true) then return false end
	local lower = string.lower(body)
	if string.find(lower, "failure", 1, true) or string.find(lower, "failed", 1, true) then return false end
	if string.match(body, "^施法者") then return false end
	if string.match(body, "^施法") or string.match(body, "^施放") or string.match(body, "^施展") then return true end
	if string.match(lower, "^casts%W") or lower == "casts" or string.match(lower, "^cast spell") then return true end
	return false
end

local function gsLogIsEffectRemovedBody(body)
	if string.find(body, "→", 1, true) then
		return string.find(body, "：失去 ", 1, true) ~= nil
	end
	local prefix = "被 "
	if string.sub(body, 1, #prefix) == prefix then
		return string.find(body, " 移除了 ", 1, true) ~= nil
	end
	return false
end

local function gsLogLineMatchesSub(stripped, sub)
	if sub == "all" then return true end
	local label, body = gsLogSplitLine(stripped)
	if sub == "cast" then return gsLogIsCastBody(body) end
	if sub == "invalid" then return gsLogIsInvalidBody(body) end
	if sub == "damage" then return gsLogIsDamageBody(body) end
	if sub == "removed" then return gsLogIsEffectRemovedBody(body) end
	return true
end

local function gsLogRefreshNames()
	if type(Infinity_GetNumCharacters) ~= "function" or type(Infinity_GetPortraitTooltip) ~= "function" then
		return
	end
	local ok, n = pcall(Infinity_GetNumCharacters)
	if not ok or type(n) ~= "number" then return end
	if n > 6 then n = 6 end
	local names = {}
	for i = 0, n - 1 do
		local ok2, tip = pcall(Infinity_GetPortraitTooltip, i)
		if ok2 and type(tip) == "string" then
			local first = string.match(tip, "[^\r\n]+")
			if first then
				first = string.gsub(first, "^%s+", "")
				first = string.gsub(first, "%s+$", "")
				first = gsLogStripColors(first)
				if first ~= "" then
					names[#names + 1] = first
				end
			end
		end
	end
	local sig = table.concat(names, "\1")
	if sig ~= gsLogNamesSig then
		gsLogNamesSig = sig
		gsLogNames = names
		if gsLogFilterKind == "member" and not gsLogHasName(gsLogFilterName) then
			gsLogFilterKind = "all"
			gsLogFilterName = nil
			gsLogSubFilter = "all"
		end
	end
end

local function gsLogRebuildView()
	local src = combatLog
	if type(src) ~= "table" then
		if type(gsLogView) ~= "table" then gsLogView = {} end
		for i = #gsLogView, 1, -1 do gsLogView[i] = nil end
		gsLogLastCount = -1
		return
	end
	local count = #src
	local first, last = src[1], src[count]
	local filterKey = gsLogFilterKind .. "\1" .. tostring(gsLogFilterName) .. "\1" .. gsLogSubFilter
	if count == gsLogLastCount and first == gsLogLastFirst and last == gsLogLastLast
		and filterKey == gsLogLastFilterKey and gsLogNamesSig == gsLogLastPartySig then
		return
	end
	gsLogLastCount, gsLogLastFirst, gsLogLastLast = count, first, last
	gsLogLastFilterKey, gsLogLastPartySig = filterKey, gsLogNamesSig
	local view = gsLogView
	if type(view) ~= "table" then
		view = {}
		gsLogView = view
	end
	for i = #view, 1, -1 do view[i] = nil end
	if gsLogFilterKind == "all" then
		for i = 1, count do view[i] = src[i] end
	elseif gsLogFilterKind == "other" then
		for i = 1, count do
			local line = src[i]
			if not gsLogLineHasAnyName(gsLogStripColors(line), gsLogNames) then
				view[#view + 1] = line
			end
		end
	else
		local nm = gsLogFilterName
		if not nm or nm == "" then
			for i = 1, count do view[i] = src[i] end
		else
			local sub = gsLogSubFilter
			for i = 1, count do
				local line = src[i]
				local stripped = gsLogStripColors(line)
				if string.find(stripped, nm, 1, true) then
					if sub == "all" or gsLogLineMatchesSub(stripped, sub) then
						view[#view + 1] = line
					end
				end
			end
		end
	end
end

local function gsLogResetScroll()
	chatboxScrollToBottom = 1
	if type(Infinity_GetClockTicks) == "function" then
		local ok, v = pcall(Infinity_GetClockTicks)
		if ok and type(v) == "number" then
			chatboxScrollTimeLast = v
		end
	end
end

-- 槽位映射：1 = 全部；2..(#names+1) = 队员；(#names+2) = 其它
local function gsLogSlotCount()
	return #gsLogNames + 2
end

local function gsLogSlotDescribe(slot)
	local n = gsLogSlotCount()
	if slot == 1 then
		return "all", nil
	end
	if slot == n then
		return "other", nil
	end
	if slot >= 2 and slot <= n - 1 then
		local nm = gsLogNames[slot - 1]
		if nm and nm ~= "" then
			return "member", nm
		end
	end
	return nil, nil
end

function gsLogBtnVisible(slot)
	return type(slot) == "number" and slot >= 1 and slot <= gsLogSlotCount()
end

function gsLogBtnLabel(slot)
	local kind, nm = gsLogSlotDescribe(slot)
	if not kind then return "" end
	local base
	if kind == "all" then
		base = "全部"
	elseif kind == "other" then
		base = "其它"
	else
		base = nm
	end
	local active = false
	if kind == "all" then
		active = (gsLogFilterKind == "all")
	elseif kind == "other" then
		active = (gsLogFilterKind == "other")
	else
		active = (gsLogFilterKind == "member" and gsLogFilterName == nm)
	end
	local avail = (gsLogSlotPx[slot] or 100) - 4
	if active then
		local inner = avail - 8
		if inner < 13 then inner = 13 end
		return "[" .. gsLogFitText(base, inner) .. "]"
	end
	return gsLogFitText(base, avail)
end

function gsLogSubBtnVisible(i)
	return type(i) == "number" and i >= 1 and i <= GSLOG_SUB_SLOTS
		and gsLogFilterKind == "member" and gsLogFilterName ~= nil
end

function gsLogSubBtnLabel(i)
	if type(i) ~= "number" or i < 1 or i > GSLOG_SUB_SLOTS then return "" end
	local def = GSLOG_SUB_DEFS[i]
	if not def then return "" end
	local active = (gsLogFilterKind == "member" and gsLogSubFilter == def.key)
	local avail = (gsLogSubPx[i] or 100) - 4
	if active then
		local inner = avail - 8
		if inner < 13 then inner = 13 end
		return "[" .. gsLogFitText(def.label, inner) .. "]"
	end
	return gsLogFitText(def.label, avail)
end

local function gsLogSetFilter(slot)
	gsLogRefreshNames()
	local kind, nm = gsLogSlotDescribe(slot)
	if not kind then return end
	if kind ~= "member" then
		gsLogSubFilter = "all"
	end
	gsLogFilterKind = kind
	if kind == "member" then
		gsLogFilterName = nm
	else
		gsLogFilterName = nil
	end
	gsLogLastFilterKey = nil
	gsLogRebuildView()
	gsLogResetScroll()
end

local function gsLogSetSubFilter(i)
	if gsLogFilterKind ~= "member" or gsLogFilterName == nil then return end
	local def = GSLOG_SUB_DEFS[i]
	if not def then return end
	if gsLogSubFilter == def.key then return end
	gsLogSubFilter = def.key
	gsLogLastFilterKey = nil
	gsLogRebuildView()
	gsLogResetScroll()
end

function gsLogClickSubBtn(i)
	local ok, err = pcall(gsLogSetSubFilter, i)
	if not ok then
		if not gsLogInjectWarned then
			gsLogInjectWarned = true
			print("[gslog] sub filter click failed: " .. tostring(err))
		end
	end
	return false
end

function gsLogClickBtn(slot)
	local ok, err = pcall(gsLogSetFilter, slot)
	if not ok then
		if not gsLogInjectWarned then
			gsLogInjectWarned = true
			print("[gslog] filter click failed: " .. tostring(err))
		end
	end
	return false
end

local function gsLogPlaceMenu(menuKey, listName, listY, listX, listW, rows, recordPx)
	local n = gsLogSlotCount()
	local btns = gsLogBtns[menuKey]
	if type(btns) ~= "table" then return end
	local gap = 4
	local rowH, rowGap = 20, 2
	local perRow = math.ceil(n / rows)
	local totalRows = rows + 1
	local blockH = totalRows * rowH + (totalRows - 1) * rowGap
	local blockTop = listY - 6 - blockH
	for r = 0, rows - 1 do
		local startIdx = r * perRow
		local count = n - startIdx
		if count > perRow then count = perRow end
		if count > 0 then
			local cellW = math.floor((listW - gap * (count - 1)) / count)
			if cellW < 12 then cellW = 12 end
			for c = 0, count - 1 do
				local slot = startIdx + c + 1
				local item = btns[slot]
				if item then
					pcall(function()
						item.area.x = listX + c * (cellW + gap)
						item.area.y = blockTop + r * (rowH + rowGap)
						item.area.w = cellW
						item.area.h = rowH
					end)
					if recordPx then
						gsLogSlotPx[slot] = cellW
					end
				end
			end
		end
	end
	local subCount = GSLOG_SUB_SLOTS
	local subCellW = math.floor((listW - gap * (subCount - 1)) / subCount)
	if subCellW < 12 then subCellW = 12 end
	local subY = blockTop + rows * (rowH + rowGap)
	for c = 0, subCount - 1 do
		local i = c + 1
		local slot = GSLOG_MAX_SLOTS + i
		local item = btns[slot]
		if item then
			pcall(function()
				item.area.x = listX + c * (subCellW + gap)
				item.area.y = subY
				item.area.w = subCellW
				item.area.h = rowH
			end)
		end
		if recordPx then
			gsLogSubPx[i] = subCellW
		end
	end
end

local function gsLogUpdateLayouts()
	local n = gsLogSlotCount()
	local activeMode = "pc"
	if RgMessageboxUnlocked == 1 then
		activeMode = "unlocked"
	elseif RgIsModernHud == 1 then
		activeMode = "modern"
	end
	gsLogSlotPx = {}
	gsLogSubPx = {}
	if type(Infinity_GetArea) ~= "function" then return end
	local ok, x, y, w, h = pcall(Infinity_GetArea, "worldMessageBox")
	if ok and type(x) == "number" and type(y) == "number" and type(w) == "number" and w > 0 then
		gsLogPlaceMenu("pc", "worldMessageBox", y, x, w, 1, activeMode == "pc")
	end
	ok, x, y, w, h = pcall(Infinity_GetArea, "rgworldMessageBox")
	if ok and type(x) == "number" and type(y) == "number" and type(w) == "number" and w > 0 then
		gsLogPlaceMenu("modern", "rgworldMessageBox", y, x, w, 1, activeMode == "modern")
	end
	if RgMessageboxUnlocked == 1 then
		local oku, rx, ry, rw, rh = pcall(Infinity_GetArea, "rgMessagesRectUnlocked")
		if oku and type(rx) == "number" and type(ry) == "number" and type(rw) == "number" and type(rh) == "number" and rw > 0 and rh > 0 then
			local innerW = rw - 24
			if innerW < 1 then innerW = 1 end
			local threshold = n * 40 + (n - 1) * 4
			local rows = 1
			if innerW < threshold then rows = 2 end
			local topOff = 50 + (rows - 1) * 22
			local nx, ny, nw, nh = rx + 12, ry + topOff, innerW, rh - topOff - 12
			if nh < 1 then nh = 1 end
			local ok2, lx, ly, lw, lh = pcall(Infinity_GetArea, "rgWorldMessageBoxUnlocked")
			if (not ok2) or lx ~= nx or ly ~= ny or lw ~= nw or lh ~= nh then
				pcall(Infinity_SetArea, "rgWorldMessageBoxUnlocked", nx, ny, nw, nh)
			end
			gsLogPlaceMenu("unlocked", "rgWorldMessageBoxUnlocked", ny, nx, nw, rows, activeMode == "unlocked")
		end
	end
end

function gsLogFilterTick()
	gsLogFrame = gsLogFrame + 1
	local now = -1
	if type(Infinity_GetClockTicks) == "function" then
		local ok, v = pcall(Infinity_GetClockTicks)
		if ok and type(v) == "number" then now = v end
	end
	local needNames = false
	if now >= 0 then
		if gsLogLastNameCheck < 0 or now - gsLogLastNameCheck >= 250 or now < gsLogLastNameCheck then
			needNames = true
		end
	else
		if gsLogFrame % 15 == 0 then
			needNames = true
		end
	end
	if needNames then
		gsLogLastNameCheck = now
		pcall(gsLogRefreshNames)
	end
	pcall(gsLogRebuildView)
	pcall(gsLogUpdateLayouts)
	return false
end

local function gsLogInjectButtons()
	if type(EEex_Menu_InjectTemplateInstance) ~= "function" then return end
	gsLogBtns = {}
	local menus = {
		pc = { menu = "WORLD_MESSAGES", fmt = "GSCLF_PC_%d", subfmt = "GSCLF2_PC_%d" },
		modern = { menu = "RGWORLD_MESSAGES", fmt = "GSCLF_MOD_%d", subfmt = "GSCLF2_MOD_%d" },
		unlocked = { menu = "RGWORLD_MESSAGES_UNLOCKED", fmt = "GSCLF_UNL_%d", subfmt = "GSCLF2_UNL_%d" },
	}
	for key, spec in pairs(menus) do
		local list = {}
		for slot = 1, GSLOG_MAX_SLOTS do
			local tpl = string.format(spec.fmt, slot)
			local ok, item = pcall(EEex_Menu_InjectTemplateInstance, spec.menu, tpl, slot, 0, 0, 60, 20)
			if ok and item then
				list[slot] = item
			elseif not gsLogInjectWarned then
				gsLogInjectWarned = true
				print("[gslog] filter button inject failed for " .. tostring(spec.menu) .. "/" .. tostring(tpl) .. ": " .. tostring(item))
			end
		end
		for i = 1, GSLOG_SUB_SLOTS do
			local slot = GSLOG_MAX_SLOTS + i
			local tpl = string.format(spec.subfmt, i)
			local ok, item = pcall(EEex_Menu_InjectTemplateInstance, spec.menu, tpl, slot, 0, 0, 60, 20)
			if ok and item then
				list[slot] = item
			elseif not gsLogInjectWarned then
				gsLogInjectWarned = true
				print("[gslog] filter button inject failed for " .. tostring(spec.menu) .. "/" .. tostring(tpl) .. ": " .. tostring(item))
			end
		end
		gsLogBtns[key] = list
	end
	gsLogUpdateLayouts()
end

local function gsLogOnUIReady()
	if type(EEex_Menu_LoadFile) == "function" then
		local ok, err = pcall(EEex_Menu_LoadFile, "gslogui")
		if not ok and not gsLogLoadWarned then
			gsLogLoadWarned = true
			print("[gslog] load gslogui.menu failed: " .. tostring(err))
		end
	end
	gsLogInjectButtons()
end

if type(EEex_Menu_AddAfterMainFileLoadedListener) == "function" then
	EEex_Menu_AddAfterMainFileLoadedListener(function()
		pcall(gsLogOnUIReady)
	end)
end
