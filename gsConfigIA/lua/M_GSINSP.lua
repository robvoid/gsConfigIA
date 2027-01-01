-- gsConfigIA 原型组件：属性 / 免疫多窗口查看器（M_GSINSP.lua）
-- 纯 EEex Lua API，只读游戏状态；不打原生汇编钩子、不写 dialog.tlk、不用外部美术资源。
-- 免疫/附魔展示思路参考 BG2RadarOverlay（MIT, Copyright (c) 2022 Aleksandra Lukianchenko），Lua 实现为独立重写。
-- 交互：鼠标指向活着的生物按一下 V（默认）-> 弹出一个独立窗口，可拖动、点按钮关闭、最多开 8 个。
-- 自动关闭：窗口绑定的生物死亡 / 离开当前区域时自动关闭；读档 / 回主菜单时全部清理。
-- Baldur.lua 配置（[gsInspector] 节，改完重启游戏生效）：
--   SetPrivateProfileString('gsInspector','InspectKey','x')  开窗快捷键（默认 'v'）
--   SetPrivateProfileString('gsInspector','Enable','0')      关闭查看器（默认 1）

if EEex_Active == false then return end

GSINSP = GSINSP or {}
local M = GSINSP

M.REFRESH_MS = 500
M.MENU_FILE = "GSINSP"
M.MENU_PREFIX = "GSINSP"

M.slots = M.slots or {}
M.slotByActor = M.slotByActor or {}
-- 会话销毁（回主菜单 / 读档 / 退出）时可能残留的已 push 菜单槽位：
-- 销毁回调里不能碰界面栈（会崩），记下来等主菜单的 tick 回调安全时 PopMenu
M.orphanedMenus = M.orphanedMenus or {}
M.spellNameCache = M.spellNameCache or {}
M.spellIconCache = M.spellIconCache or {}
M.itemInfoCache = M.itemInfoCache or {}
M.effOpCache = M.effOpCache or {}
M._installed = M._installed or false
M._listenersAdded = M._listenersAdded or false

-- 构建期注入：GSINSP_LAYOUT = { w=..., h=..., slots=... }、GSINSP_OPCODE_IDS = { ... }、GSINSP_L10N_TABLES

local function winW()
	local l = rawget(_G, "GSINSP_LAYOUT")
	return (type(l) == "table" and tonumber(l.w)) or 360
end

local function winH()
	local l = rawget(_G, "GSINSP_LAYOUT")
	return (type(l) == "table" and tonumber(l.h)) or 440
end

local function maxSlots()
	local l = rawget(_G, "GSINSP_LAYOUT")
	local s = (type(l) == "table" and tonumber(l.slots)) or 8
	if s < 1 then s = 1 end
	return math.floor(s)
end

local function menuName(i)
	return M.MENU_PREFIX .. tostring(i)
end

local function gfield(t, k)
	return t[k]
end

local function gnum(t, k, def)
	if t == nil then return def or 0 end
	local ok, v = pcall(gfield, t, k)
	if ok and type(v) == "number" then return v end
	return def or 0
end

local function resStr(r)
	if r == nil then return "" end
	local ok, v = pcall(function() return r:get() end)
	if ok and type(v) == "string" then return v end
	return ""
end

local function langNow()
	if type(Infinity_GetINIString) ~= "function" then return "zh_CN" end
	local ok, v = pcall(Infinity_GetINIString, "Language", "Text", "zh_CN")
	if ok and type(v) == "string" and v ~= "" then return v end
	return "zh_CN"
end

local function lookupStr(key)
	local tables = rawget(_G, "GSINSP_L10N_TABLES")
	if type(tables) ~= "table" then return nil end
	local t = tables[langNow()]
	if type(t) == "table" and type(t[key]) == "string" then return t[key] end
	local en = tables["en_US"]
	if type(en) == "table" and type(en[key]) == "string" then return en[key] end
	return nil
end

local function T(key)
	return lookupStr(key) or ("[" .. key .. "]")
end

local function TF(key, ...)
	local fmt = T(key)
	local ok, out = pcall(string.format, fmt, ...)
	if ok then return out end
	return fmt
end

M.T = T
M.TF = TF

local function cleanText(s)
	if type(s) ~= "string" then return "" end
	s = s:gsub("\r\n", " "):gsub("\r", " "):gsub("\n", " ")
	s = s:gsub("^%s+", ""):gsub("%s+$", "")
	return s
end

local function fetchStrRef(sr)
	if type(sr) ~= "number" or sr <= 0 or sr == 0xFFFFFFFF then return "" end
	if type(Infinity_FetchString) ~= "function" then return "" end
	local ok, s = pcall(Infinity_FetchString, sr)
	if not ok then return "" end
	s = cleanText(s)
	if s == "" or s:match("^Invalid:") or s:match("^INVALID:") then return "" end
	return s
end

local function creatureName(sprite, actorId)
	local base = gfield(sprite, "m_baseStats")
	local sr = gnum(base, "m_apparentName", 0)
	local name = fetchStrRef(sr)
	if name == "" then name = fetchStrRef(gnum(base, "m_name", 0)) end
	if name == "" and type(EEex_Sprite_GetName) == "function" then
		local ok, s = pcall(EEex_Sprite_GetName, sprite)
		if ok then name = cleanText(s) end
	end
	if name == "" then name = "ID " .. tostring(actorId) end
	return name
end

local function currentAreaResref()
	if type(EEex_Area_GetVisible) ~= "function" then return "" end
	local ok, area = pcall(EEex_Area_GetVisible)
	if not ok or area == nil then return "" end
	return resStr(gfield(area, "m_resref"))
end

local function isAliveSpriteId(actorId)
	if type(EEex_GameObject_IsSpriteID) == "function" then
		local ok, v = pcall(EEex_GameObject_IsSpriteID, actorId, false)
		return ok and (v == true or v == 1)
	end
	if type(EEex_GameObject_Get) == "function" then
		local ok, obj = pcall(EEex_GameObject_Get, actorId)
		return ok and obj ~= nil
	end
	return false
end

-- 纯视觉 / 文字 / 颜色类 opcode：不参与「效果免疫」展示，避免刷出无意义条目
local SKIP_OPCODES = {
	[7] = true, [8] = true, [9] = true, [14] = true, [41] = true,
	[50] = true, [51] = true, [52] = true, [53] = true, [61] = true,
	[66] = true, [103] = true, [107] = true, [110] = true, [113] = true,
	[114] = true, [118] = true, [121] = true, [138] = true, [139] = true,
	[140] = true, [141] = true, [169] = true, [170] = true, [174] = true,
	[215] = true, [240] = true, [267] = true, [269] = true, [271] = true,
	[287] = true, [290] = true, [291] = true, [295] = true, [296] = true,
	[315] = true, [327] = true, [330] = true, [336] = true,
}

local opNameIds
local function hasOpName(id)
	if opNameIds == nil then
		opNameIds = {}
		local arr = rawget(_G, "GSINSP_OPCODE_IDS")
		if type(arr) == "table" then
			for i = 1, #arr do
				local v = tonumber(arr[i])
				if v then opNameIds[v] = true end
			end
		end
	end
	return opNameIds[id] == true
end

local function opcodeLabel(id)
	local label = hasOpName(id) and lookupStr("op." .. tostring(id)) or nil
	if label == nil or label == "" then label = "OP#" .. tostring(id) end
	return label
end

local function gameTimeNow()
	local ok, t = pcall(function()
		local eg = rawget(_G, "EngineGlobals")
		return eg.g_pBaldurChitin.m_pObjectGame.m_worldTime.m_gameTime
	end)
	if ok and type(t) == "number" then return t end
	return nil
end

-- 只遍历正常规模的链表；异常膨胀时跳过本次（整窗刷新不卡帧）
local function iterateEffects(list, fn)
	if list == nil or type(EEex_Utility_IterateCPtrList) ~= "function" then return end
	local n = tonumber(gnum(list, "m_nCount", 0)) or 0
	if n > 900 then return end
	pcall(EEex_Utility_IterateCPtrList, list, fn)
end

local function iterateSpriteList(sprite, field, fn)
	iterateEffects(gfield(sprite, field), fn)
end

local function collectOpcodeImmunities(ds)
	local seenId = {}
	local list = gfield(ds, "m_cImmunitiesEffect")
	if list ~= nil and type(EEex_Utility_IterateCPtrList) == "function" then
		pcall(EEex_Utility_IterateCPtrList, list, function(effect)
			local id = tonumber(gnum(effect, "m_effectId", 0))
			if id and id > 0 and not SKIP_OPCODES[id] then
				seenId[id] = true
			end
		end)
	end
	local ids = {}
	for id in pairs(seenId) do ids[#ids + 1] = id end
	table.sort(ids)

	local seenLabel, labels = {}, {}
	for i = 1, #ids do
		local label = opcodeLabel(ids[i])
		if not seenLabel[label] then
			seenLabel[label] = true
			labels[#labels + 1] = label
		end
	end
	return labels
end

local function spellTlkName(resref)
	local cache = M.spellNameCache
	if cache[resref] ~= nil then return cache[resref] end
	local name = ""
	if type(EEex_Resource_Demand) == "function" then
		local ok, header = pcall(EEex_Resource_Demand, resref, "SPL")
		if ok and header ~= nil then
			name = fetchStrRef(gnum(header, "genericName", 0))
		end
	end
	cache[resref] = name
	return name
end

local function spellDisplayName(resref)
	local name = spellTlkName(resref)
	if name == "" then return resref end
	return name
end

local function resAndName(resref, name)
	resref = cleanText(resref or ""):upper()
	name = cleanText(name or "")
	if resref == "" then return name end
	if name == "" or name:upper() == resref then return resref end
	return resref .. " " .. name
end

local function collectSpellImmunities(ds)
	local resSet = {}
	local list = gfield(ds, "m_cImmunitiesSpell")
	if list ~= nil and type(EEex_Utility_IterateCPtrList) == "function" then
		pcall(EEex_Utility_IterateCPtrList, list, function(item)
			local r = cleanText(resStr(gfield(item, "m_res")))
			if r ~= "" then resSet[r:upper()] = true end
		end)
	end
	local labels, seen = {}, {}
	for r in pairs(resSet) do
		local label = spellDisplayName(r)
		if not seen[label] then
			seen[label] = true
			labels[#labels + 1] = label
		end
	end
	table.sort(labels)
	return labels
end

local function collectWeaponProtections(ds)
	local count, protectNormal, otherRules = 0, false, 0
	local bestEnh
	local list = gfield(ds, "m_cImmunitiesWeapon")
	if list ~= nil and type(EEex_Utility_IterateCPtrList) == "function" then
		pcall(EEex_Utility_IterateCPtrList, list, function(w)
			count = count + 1
			local flags = gnum(w, "m_itemFlags", 0)
			local mask = gnum(w, "m_itemFlagMask", 0)
			local attr = gnum(w, "m_attributes", 0)
			if flags == 0 and mask == 0x40 then
				protectNormal = true
			elseif flags == 0 and mask == 0 then
				if bestEnh == nil or attr > bestEnh then bestEnh = attr end
			else
				otherRules = otherRules + 1
			end
		end)
	end
	local reqEnh = 0
	if protectNormal then reqEnh = 1 end
	if bestEnh ~= nil and bestEnh + 1 > reqEnh then reqEnh = bestEnh + 1 end
	return reqEnh, otherRules, count
end

local function maxImmuneSpellLevel(ds)
	local lvlObj = gfield(ds, "m_cImmunitiesSpellLevel")
	if lvlObj == nil then return 0 end
	local levels = gfield(lvlObj, "m_levels")
	if levels == nil then return 0 end
	for i = 9, 1, -1 do
		local ok, val = pcall(function() return levels:get(i) end)
		if ok and type(val) == "number" and val > 0 then return i end
	end
	return 0
end

local function labelValue(label, value)
	return tostring(label) .. " " .. tostring(value)
end

-- ---------------------------------------------------------------------------
-- E1: 防护补充项（PFMW 类型、物理 AC 修正、命中触发效果、武器熟练）
-- ---------------------------------------------------------------------------

local function collectWeaponTypeImmunities(sprite)
	local seen, order = {}, {}
	local function scan(field)
		iterateSpriteList(sprite, field, function(effect)
			if gnum(effect, "m_effectId", 0) ~= 120 then return end
			local t = gnum(effect, "m_dWFlags", 0)
			if t ~= 0 and not seen[t] then
				seen[t] = true
				order[#order + 1] = t
			end
		end)
	end
	scan("m_timedEffectList")
	scan("m_equipedEffectList")
	table.sort(order)
	local labels = {}
	for i = 1, #order do
		local t = order[i]
		local lbl = lookupStr("pw." .. tostring(t))
		if lbl == nil or lbl == "" then lbl = TF("pw.other", t) end
		labels[#labels + 1] = lbl
	end
	return labels
end

local AC_MOD_FIELDS = {
	{ "m_nACCrushingMod", "ac.crush" },
	{ "m_nACSlashingMod", "ac.slash" },
	{ "m_nACPiercingMod", "ac.pierce" },
	{ "m_nACMissileMod", "ac.missile" },
}

local function collectACMods(ds)
	local out = {}
	for i = 1, #AC_MOD_FIELDS do
		local v = gnum(ds, AC_MOD_FIELDS[i][1], 0)
		if v ~= 0 then
			local sign = (v > 0) and "+" or ""
			out[#out + 1] = T(AC_MOD_FIELDS[i][2]) .. " " .. sign .. tostring(v)
		end
	end
	return out
end

local function effOpcodeId(resref)
	local cache = M.effOpCache
	if cache[resref] ~= nil then return cache[resref] end
	local id = 0
	if type(EEex_Resource_Demand) == "function" then
		local ok, eff = pcall(EEex_Resource_Demand, resref, "EFF")
		if ok and eff ~= nil then id = gnum(eff, "m_effectId", 0) end
	end
	cache[resref] = id
	return id
end

local function collectOnHitList(list)
	local labels = {}
	if list == nil or type(EEex_Utility_IterateCPtrList) ~= "function" then return labels end
	local n = tonumber(gnum(list, "m_nCount", 0)) or 0
	if n > 900 then return labels end
	local ids, seen = {}, {}
	pcall(EEex_Utility_IterateCPtrList, list, function(item)
		local r = cleanText(resStr(gfield(item, "m_res")))
		if r ~= "" then
			r = r:upper()
			local id = effOpcodeId(r)
			if id > 0 and not SKIP_OPCODES[id] and not seen[id] then
				seen[id] = true
				ids[#ids + 1] = id
			end
		end
	end)
	table.sort(ids)
	local seenLabel = {}
	for i = 1, #ids do
		local lbl = opcodeLabel(ids[i])
		if not seenLabel[lbl] then
			seenLabel[lbl] = true
			labels[#labels + 1] = lbl
		end
	end
	return labels
end

local PROF_FIELDS = {
	{ "m_nProficiencyBastardSword", "prof.bastard" },
	{ "m_nProficiencyLongSword", "prof.longsword" },
	{ "m_nProficiencyShortSword", "prof.shortsword" },
	{ "m_nProficiencyAxe", "prof.axe" },
	{ "m_nProficiencyTwoHandedSword", "prof.twohandedsword" },
	{ "m_nProficiencyKatana", "prof.katana" },
	{ "m_nProficiencyScimitarWakisashiNinjaTo", "prof.scimitar" },
	{ "m_nProficiencyDagger", "prof.dagger" },
	{ "m_nProficiencyWarhammer", "prof.warhammer" },
	{ "m_nProficiencySpear", "prof.spear" },
	{ "m_nProficiencyHalberd", "prof.halberd" },
	{ "m_nProficiencyFlailMorningStar", "prof.flail" },
	{ "m_nProficiencyMace", "prof.mace" },
	{ "m_nProficiencyQuarterStaff", "prof.staff" },
	{ "m_nProficiencyCrossbow", "prof.crossbow" },
	{ "m_nProficiencyLongBow", "prof.longbow" },
	{ "m_nProficiencyShortBow", "prof.shortbow" },
	{ "m_nProficiencyDart", "prof.dart" },
	{ "m_nProficiencySling", "prof.sling" },
	{ "m_nProficiencyBlackjack", "prof.blackjack" },
	{ "m_nProficiencyGun", "prof.gun" },
	{ "m_nProficiencyMartialArts", "prof.martialarts" },
	{ "m_nProficiency2Handed", "prof.twohanded" },
	{ "m_nProficiencySwordAndShield", "prof.swordshield" },
	{ "m_nProficiencySingleWeapon", "prof.singleweapon" },
	{ "m_nProficiency2Weapon", "prof.twoweapon" },
	{ "m_nProficiencyClub", "prof.club" },
}

local function collectProficiencies(ds)
	local out = {}
	for i = 1, #PROF_FIELDS do
		local v = gnum(ds, PROF_FIELDS[i][1], 0)
		if v ~= 0 then
			out[#out + 1] = T(PROF_FIELDS[i][2]) .. " " .. tostring(v)
		end
	end
	for i = 2, 20 do
		local v = gnum(ds, "m_nExtraProficiency" .. tostring(i), 0)
		if v ~= 0 then
			out[#out + 1] = TF("prof.extra", i) .. " " .. tostring(v)
		end
	end
	return out
end

-- CLASS.IDS 多职业编号 -> 内部职业槽顺序（与 CDerivedStats level1/2/3 对应）
local CLASS_COMPONENTS = {
	[7] = { 2, 1 },       -- FIGHTER_MAGE
	[8] = { 2, 3 },       -- FIGHTER_CLERIC
	[9] = { 2, 4 },       -- FIGHTER_THIEF
	[10] = { 2, 1, 4 },   -- FIGHTER_MAGE_THIEF
	[13] = { 1, 4 },      -- MAGE_THIEF
	[14] = { 3, 1 },      -- CLERIC_MAGE
	[15] = { 3, 4 },      -- CLERIC_THIEF
	[16] = { 2, 11 },     -- FIGHTER_DRUID
	[17] = { 2, 1, 3 },   -- FIGHTER_MAGE_CLERIC
	[18] = { 3, 12 },     -- CLERIC_RANGER
}

local function twoDARowLabel(arr, rowIndex)
	if type(EEex_Resource_Get2DARowLabel) == "function" then
		local ok, s = pcall(EEex_Resource_Get2DARowLabel, arr, rowIndex)
		if ok and type(s) == "string" then return s end
	end
	local ok, s = pcall(function() return arr:getRowLabel(rowIndex) end)
	if ok and type(s) == "string" then return s end
	return ""
end

local function twoDAGet(arr, col, rowLabel)
	if type(EEex_Resource_GetAt2DALabels) == "function" then
		local ok, s = pcall(EEex_Resource_GetAt2DALabels, arr, col, rowLabel)
		if ok and type(s) == "string" then return s end
	end
	local ok, s = pcall(function() return arr:getAtLabels(col, rowLabel) end)
	if ok and type(s) == "string" then return s end
	return ""
end

-- ---------------------------------------------------------------------------
-- B: 当前 Buff + 剩余时间
-- ---------------------------------------------------------------------------

-- 实测语义（EEex v1.3.1 / BG2EE 2.7.3.0）：已施加的限时效果 m_durationType 为 4096，
-- m_duration 是绝对到期 tick（15 tick = 1 秒）；1/2/4/9 为永久；6/7 是尚未生效的延迟。
local PERMANENT_TIMING = { [1] = true, [2] = true, [4] = true, [9] = true }
local PENDING_TIMING = { [6] = true, [7] = true }
local TICKS_PER_SECOND = 15

local function loadStatDesc()
	if M.statDescLoaded then return M.statDesc end
	M.statDescLoaded = true
	M.statDesc = {}
	if type(EEex_Resource_Load2DA) ~= "function" then return M.statDesc end
	local ok, arr = pcall(EEex_Resource_Load2DA, "STATDESC")
	if not ok or arr == nil then return M.statDesc end
	local sizeY = gnum(arr, "m_nSizeY", 0)
	for r = 0, sizeY - 1 do
		local rowLabel = twoDARowLabel(arr, r)
		local id = tonumber(rowLabel)
		if id then
			local name = fetchStrRef(tonumber(twoDAGet(arr, "DESCRIPTION", rowLabel)) or 0)
			local bam = cleanText(twoDAGet(arr, "BAM_FILE", rowLabel))
			M.statDesc[id] = { name = name, bam = bam }
		end
	end
	return M.statDesc
end

local function spellIconFor(resref, casterLevel)
	local key = resref .. ":" .. tostring(casterLevel)
	local cache = M.spellIconCache
	if cache[key] ~= nil then return cache[key] end
	local icon = ""
	if type(EEex_Resource_Demand) == "function" then
		local ok, header = pcall(EEex_Resource_Demand, resref, "SPL")
		if ok and header ~= nil then
			local ability
			if type(casterLevel) == "number" and casterLevel > 0 then
				local ok1, a = pcall(function() return header:getAbilityForLevel(casterLevel) end)
				if ok1 then ability = a end
			end
			if ability == nil then
				local ok2, a = pcall(function() return header:getAbility(0) end)
				if ok2 then ability = a end
			end
			if ability ~= nil then
				local ok3, v = pcall(function() return ability.quickSlotIcon:get() end)
				if ok3 and type(v) == "string" then icon = v end
			end
		end
	end
	cache[key] = icon
	return icon
end

local function itemInfo(resref)
	local cache = M.itemInfoCache
	if cache[resref] ~= nil then return cache[resref] end
	local info = { name = resref, bam = "", potion = false, found = false }
	if type(EEex_Resource_Demand) == "function" then
		local ok, h = pcall(EEex_Resource_Demand, resref, "ITM")
		if ok and h ~= nil then
			info.found = true
			local name = fetchStrRef(gnum(h, "identifiedName", 0))
			if name == "" then name = fetchStrRef(gnum(h, "genericName", 0)) end
			if name ~= "" then info.name = name end
			info.potion = (gnum(h, "itemType", -1) == 9)
			local okI, ic = pcall(function() return h.itemIcon:get() end)
			if not okI or type(ic) ~= "string" then
				okI, ic = pcall(function() return tostring(h.itemIcon) end)
			end
			if okI and type(ic) == "string" then
				ic = cleanText(ic)
				if ic ~= "" and ic ~= "nil" then info.bam = ic end
			end
		end
	end
	cache[resref] = info
	return info
end

local function fmtRemaining(sec)
	if sec == nil or sec == math.huge then return T("time.forever") end
	sec = tonumber(sec) or 0
	if sec < 0 then sec = 0 end
	local h = math.floor(sec / 3600)
	local m = math.floor((sec % 3600) / 60)
	local s = math.floor(sec % 60)
	if h > 0 then
		if m > 0 then return tostring(h) .. T("unit.hour") .. tostring(m) .. T("unit.min") end
		return tostring(h) .. T("unit.hour")
	end
	if m > 0 then
		if s <= 0 then return tostring(m) .. T("unit.min") end
		return tostring(m) .. T("unit.min") .. tostring(s) .. T("unit.sec")
	end
	return tostring(math.ceil(sec)) .. T("unit.sec")
end

local function collectBuffs(sprite, nowTicks)
	local entries, byName = {}, {}
	local function add(name, bam, seq, rem)
		if type(name) ~= "string" or name == "" then return end
		local e = byName[name]
		if e then
			if e.rem ~= math.huge and (rem == math.huge or rem > e.rem) then e.rem = rem end
			if e.bam == "" and bam ~= "" then e.bam = bam; e.seq = seq end
		else
			e = { name = name, bam = bam or "", seq = seq or 0, rem = rem }
			byName[name] = e
			entries[#entries + 1] = e
		end
	end

	iterateSpriteList(sprite, "m_timedEffectList", function(effect)
		if effect == nil then return end
		local timing = gnum(effect, "m_durationType", 0)
		if PENDING_TIMING[timing] or timing == 9 then return end
		local op = gnum(effect, "m_effectId", 0)
		local sourceType = gnum(effect, "m_sourceType", 0)
		local resref = cleanText(resStr(gfield(effect, "m_sourceRes")))
		if resref ~= "" then resref = resref:upper() end

		local rem
		if PERMANENT_TIMING[timing] then
			rem = math.huge
		else
			local deadline = gnum(effect, "m_duration", 0)
			if deadline == 0 or nowTicks == nil then
				rem = math.huge
			else
				rem = (deadline - nowTicks) / TICKS_PER_SECOND
				if rem < 0 then return end -- 已过期的残留，等引擎清
			end
		end

		if sourceType == 2 then
			if resref == "" then return end
			local info = itemInfo(resref)
			if not info.potion then return end
			add(resAndName(resref, info.name), info.bam, 0, rem)
			return
		end

		if resref ~= "" and resref ~= "CDHLYSY2" then
			local icon = spellIconFor(resref, math.max(1, gnum(effect, "m_casterLevel", 1)))
			if icon == "" then return end -- 无图标的幕后法术不显示
			add(resAndName(resref, spellTlkName(resref)), icon, 0, rem)
			return
		end

		if op == 142 then
			local iconId = gnum(effect, "m_dWFlags", 0)
			local sd = loadStatDesc()[iconId]
			local name = (sd and sd.name ~= "" and sd.name) or ("OP#142:" .. tostring(iconId))
			local bam, seq = "STATES", 65 + iconId
			if sd and sd.bam ~= "" and sd.bam ~= "****" then
				bam, seq = sd.bam, 0
			end
			add(name, bam, seq, rem)
		end
	end)

	table.sort(entries, function(a, b)
		local ap = (a.rem == math.huge)
		local bp = (b.rem == math.huge)
		if ap ~= bp then return bp end
		if not ap and a.rem ~= b.rem then return a.rem < b.rem end
		return a.name < b.name
	end)

	local rows = {}
	for i = 1, #entries do
		local e = entries[i]
		rows[i] = { bam = e.bam or "", seq = e.seq or 0, text = e.name .. " " .. fmtRemaining(e.rem) }
	end
	return rows
end

local function buildBuffRows(actorId, nowTicks)
	if type(EEex_GameObject_Get) ~= "function" then return {} end
	local okGet, sprite = pcall(EEex_GameObject_Get, actorId)
	if not okGet or sprite == nil then return {} end
	if nowTicks == nil then nowTicks = gameTimeNow() end
	local ok, rows = pcall(collectBuffs, sprite, nowTicks)
	if ok and type(rows) == "table" then return rows end
	return {}
end

M.buildBuffs = buildBuffRows

local function loadKitTable()
	if M.kitLoaded then return M.kitById end
	M.kitLoaded = true
	M.kitById = {}
	if type(EEex_Resource_Load2DA) ~= "function" then return M.kitById end
	local ok, arr = pcall(EEex_Resource_Load2DA, "KITLIST")
	if not ok or arr == nil then return M.kitById end
	local sizeY = gnum(arr, "m_nSizeY", 0)
	for r = 0, sizeY - 1 do
		local rowLabel = twoDARowLabel(arr, r)
		if rowLabel ~= "" then
			local kitId = tonumber(twoDAGet(arr, "KITIDS", rowLabel))
			if kitId and kitId ~= 0 and kitId ~= 0x4000 and M.kitById[kitId] == nil then
				local nameRef = tonumber(twoDAGet(arr, "MIXED", rowLabel)) or 0
				if nameRef <= 0 or nameRef == 0xFFFFFFFF then
					nameRef = tonumber(twoDAGet(arr, "LOWER", rowLabel)) or 0
				end
				local name = fetchStrRef(nameRef)
				if name == "" then name = rowLabel end
				M.kitById[kitId] = {
					name = name,
					baseClass = tonumber(twoDAGet(arr, "CLASS", rowLabel)) or 0,
				}
			end
		end
	end
	return M.kitById
end

local function loadRaceNameMap()
	if M.raceLoaded then return M.raceNameById end
	M.raceLoaded = true
	M.raceNameById = {}
	if type(EEex_Resource_Load2DA) ~= "function" then return M.raceNameById end
	local ok, arr = pcall(EEex_Resource_Load2DA, "racetext")
	if not ok or arr == nil then return M.raceNameById end
	local sizeY = gnum(arr, "m_nSizeY", 0)
	for r = 0, sizeY - 1 do
		local rowLabel = twoDARowLabel(arr, r)
		if rowLabel ~= "" then
			local id = tonumber(twoDAGet(arr, "ID", rowLabel))
			local nameRef = tonumber(twoDAGet(arr, "NAME", rowLabel)) or 0
			local name = fetchStrRef(nameRef)
			if id and id > 0 and name ~= "" and M.raceNameById[id] == nil then
				M.raceNameById[id] = name
			end
		end
	end
	return M.raceNameById
end

local function idsSymbol(resref, id, cacheKey)
	if id <= 0 then return "" end
	local cache = M.idsCache and M.idsCache[cacheKey]
	if not cache then
		cache = {}
		M.idsCache = M.idsCache or {}
		M.idsCache[cacheKey] = cache
	end
	if cache[id] ~= nil then return cache[id] end
	local line = ""
	if type(EEex_Resource_LoadIDS) == "function" and type(EEex_Resource_GetIDSLine) == "function" then
		M.idsLists = M.idsLists or {}
		local ids = M.idsLists[resref]
		if ids == nil then
			local ok, v = pcall(EEex_Resource_LoadIDS, resref, false)
			if ok and v ~= nil then
				M.idsLists[resref] = v
				ids = v
			end
		end
		if ids ~= nil then
			local ok, s = pcall(EEex_Resource_GetIDSLine, ids, id)
			if ok and type(s) == "string" then line = cleanText(s) end
		end
	end
	cache[id] = line
	return line
end

local function baseClassName(cid)
	if cid <= 0 then return T("cls.unknown") end
	local s = lookupStr("cls." .. tostring(cid))
	if s and s ~= "" then return s end
	local sym = idsSymbol("CLASS", cid, "CLASS")
	if sym ~= "" then return sym end
	return "Class#" .. tostring(cid)
end

local function kitForSprite(ds)
	local kitVal = gnum(ds, "m_nKit", 0)
	if kitVal == 0 or kitVal == 0x4000 then return nil end
	return loadKitTable()[kitVal]
end

local function singleClassDisplayName(classId, ds)
	local overrideRef = gnum(ds, "m_sClassStringOverrideLower", 0)
	if overrideRef <= 0 or overrideRef == 0xFFFFFFFF then
		overrideRef = gnum(ds, "m_sClassStringOverrideMixed", 0)
	end
	local override = fetchStrRef(overrideRef)
	if override ~= "" then return override end
	return baseClassName(classId)
end

local function classAndLevelText(sprite, ds)
	local typeAI = gfield(sprite, "m_typeAI")
	local classId = gnum(typeAI, "m_Class", 0)
	local levels = { gnum(ds, "m_nLevel1", 0), gnum(ds, "m_nLevel2", 0), gnum(ds, "m_nLevel3", 0) }
	local kit = kitForSprite(ds)
	local comps = CLASS_COMPONENTS[classId]
	local names, lvls = {}, {}
	if comps then
		for i = 1, #comps do
			local lv = levels[i]
			if lv > 0 then
				local cid = comps[i]
				local nm
				if kit and kit.baseClass == cid then
					nm = kit.name
				else
					nm = baseClassName(cid)
				end
				names[#names + 1] = nm
				lvls[#lvls + 1] = tostring(math.floor(lv))
			end
		end
	end
	if #names == 0 then
		local nm = (kit and kit.name) or singleClassDisplayName(classId, ds)
		names[1] = nm
		local lv1 = levels[1]
		if lv1 <= 0 then lv1 = levels[2] end
		lvls[1] = tostring(math.floor(lv1))
	end
	return table.concat(names, "/"), table.concat(lvls, "/")
end

local function raceDisplayName(sprite)
	local typeAI = gfield(sprite, "m_typeAI")
	local raceId = gnum(typeAI, "m_Race", 0)
	local name = loadRaceNameMap()[raceId]
	if name and name ~= "" then return name end
	local sym = idsSymbol("RACE", raceId, "RACE")
	if sym ~= "" then return sym end
	return "#" .. tostring(raceId)
end

local function alignmentDisplayName(sprite)
	local typeAI = gfield(sprite, "m_typeAI")
	local al = gnum(typeAI, "m_Alignment", 0)
	local s = lookupStr("al." .. tostring(al))
	if s and s ~= "" then return s end
	return "#" .. tostring(al)
end

local function hasAprType3(sprite)
	local list = gfield(sprite, "m_equipedEffectList")
	if list == nil or type(EEex_Utility_IterateCPtrList) ~= "function" then return false end
	local found = false
	pcall(EEex_Utility_IterateCPtrList, list, function(e)
		if gnum(e, "m_effectId", 0) == 1 and gnum(e, "m_dWFlags", 0) == 3 then
			found = true
			return true
		end
		return false
	end)
	return found
end

-- IESDP opcode 1 Key 表：0..5 为整轮攻击数，6/7/8... 对应 0.5/1.5/2.5...
local function formatAPR(ds, sprite)
	local key = math.floor(gnum(ds, "m_nNumberOfAttacks", 0))
	if key < 0 then key = 0 end
	local genState = gnum(ds, "m_generalState", 0)
	local hasteState = math.floor(genState / 32768) % 2 == 1 -- STATE_HASTED = 0x8000
	if hasteState and gnum(ds, "m_bImprovedHaste", 0) == 0 and not hasAprType3(sprite) then
		if key < 6 then return tostring(key * 2) end
		return tostring(key * 2 - 11)
	end
	if key < 6 then return tostring(key) end
	return string.format("%d/2", key * 2 - 11)
end

local function formatTHAC0(ds)
	return tostring(gnum(ds, "m_nTHAC0", 0) - gnum(ds, "m_nHitBonus", 0) - gnum(ds, "m_THAC0BonusRight", 0))
end

local function pct(v)
	return tostring(math.floor(tonumber(v) or 0)) .. "%"
end

local function buildBody(actorId)
	if type(EEex_GameObject_Get) ~= "function" then return nil end
	local okGet, sprite = pcall(EEex_GameObject_Get, actorId)
	if not okGet or sprite == nil then return nil end
	local okDs, ds = pcall(EEex_Sprite_GetActiveStats, sprite)
	if not okDs or ds == nil then return nil end

	local lines = {}
	local base = gfield(sprite, "m_baseStats")
	local hpNow = gnum(base, "m_hitPoints", 0)
	local hpMax = gnum(ds, "m_nMaxHitPoints", 0)
	local classText, lvText = classAndLevelText(sprite, ds)
	local xpValue = gnum(base, "m_xpValue", gnum(ds, "m_nXPValue", 0))

	lines[#lines + 1] = T("sec.basic")
	lines[#lines + 1] = T("lbl.level") .. " " .. lvText
		.. "    " .. T("lbl.xp") .. " " .. tostring(xpValue)
	lines[#lines + 1] = labelValue(T("lbl.class"), classText)
	lines[#lines + 1] = labelValue(T("lbl.race"), raceDisplayName(sprite)) .. "    "
		.. labelValue(T("lbl.align"), alignmentDisplayName(sprite))
	lines[#lines + 1] = labelValue(T("lbl.hp"), tostring(hpNow) .. "/" .. tostring(hpMax)) .. "    "
		.. T("lbl.ac") .. " " .. tostring(gnum(ds, "m_nArmorClass", 0))
	lines[#lines + 1] = labelValue(T("lbl.thac0"), formatTHAC0(ds)) .. "    "
		.. labelValue(T("lbl.apr"), formatAPR(ds, sprite))

	local strText = tostring(gnum(ds, "m_nSTR", 0))
	local strEx = gnum(ds, "m_nSTRExtra", 0)
	if strEx > 0 then strText = strText .. "/" .. tostring(strEx) end
	lines[#lines + 1] = labelValue(T("lbl.str"), strText) .. "   " .. labelValue(T("lbl.dex"), gnum(ds, "m_nDEX", 0))
		.. "   " .. labelValue(T("lbl.con"), gnum(ds, "m_nCON", 0))
	lines[#lines + 1] = labelValue(T("lbl.int"), gnum(ds, "m_nINT", 0)) .. "   " .. labelValue(T("lbl.wis"), gnum(ds, "m_nWIS", 0))
		.. "   " .. labelValue(T("lbl.cha"), gnum(ds, "m_nCHR", 0))
	local savesText = string.format(T("save.abbr"),
		gnum(ds, "m_nSaveVSDeath", 0), gnum(ds, "m_nSaveVSWands", 0), gnum(ds, "m_nSaveVSPoly", 0),
		gnum(ds, "m_nSaveVSBreath", 0), gnum(ds, "m_nSaveVSSpell", 0))
	lines[#lines + 1] = labelValue(T("lbl.saves_compact"), savesText)

	local traits = {}
	local skins = gnum(ds, "m_nStoneSkins", 0)
	if skins > 0 then traits[#traits + 1] = TF("trait.stoneskin", skins) end
	if gnum(ds, "m_bSeeInvisible", 0) ~= 0 then traits[#traits + 1] = T("trait.see_invis") end
	if gnum(ds, "m_bImmunityToBackStab", 0) ~= 0 then traits[#traits + 1] = T("trait.backstab_imm") end
	if gnum(ds, "m_bImprovedHaste", 0) ~= 0 then traits[#traits + 1] = T("trait.imp_haste") end
	if #traits > 0 then
		lines[#lines + 1] = ""
		lines[#lines + 1] = T("sec.traits")
		lines[#lines + 1] = table.concat(traits, ", ")
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = T("sec.resist")
	lines[#lines + 1] = pct(gnum(ds, "m_nResistFire", 0)) .. " " .. T("res.fire")
		.. "   " .. pct(gnum(ds, "m_nResistCold", 0)) .. " " .. T("res.cold")
		.. "   " .. pct(gnum(ds, "m_nResistElectricity", 0)) .. " " .. T("res.elec")
	lines[#lines + 1] = pct(gnum(ds, "m_nResistAcid", 0)) .. " " .. T("res.acid")
		.. "   " .. pct(gnum(ds, "m_nResistMagic", 0)) .. " " .. T("res.magic")
		.. "   " .. pct(gnum(ds, "m_nMagicDamageResistance", 0)) .. " " .. T("res.magicdmg")
	lines[#lines + 1] = pct(gnum(ds, "m_nResistPoison", 0)) .. " " .. T("res.poison")
		.. "   " .. pct(gnum(ds, "m_nResistSlashing", 0)) .. " " .. T("res.slash")
		.. "   " .. pct(gnum(ds, "m_nResistCrushing", 0)) .. " " .. T("res.crush")
	lines[#lines + 1] = pct(gnum(ds, "m_nResistPiercing", 0)) .. " " .. T("res.pierce")
		.. "   " .. pct(gnum(ds, "m_nResistMissile", 0)) .. " " .. T("res.missile")

	local acMods = collectACMods(ds)
	if #acMods > 0 then
		lines[#lines + 1] = ""
		lines[#lines + 1] = T("sec.acmod")
		lines[#lines + 1] = table.concat(acMods, "    ")
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = T("sec.protect")
	local reqEnh, otherRules = collectWeaponProtections(ds)
	local protLines = {}
	if reqEnh > 0 then protLines[#protLines + 1] = TF("fmt.enhance_need", reqEnh) end
	if otherRules > 0 then protLines[#protLines + 1] = TF("fmt.spec_weapon_imm", otherRules) end
	local wtypeLabels = collectWeaponTypeImmunities(sprite)
	for i = 1, #wtypeLabels do protLines[#protLines + 1] = wtypeLabels[i] end
	local maxLvl = maxImmuneSpellLevel(ds)
	if maxLvl > 0 then protLines[#protLines + 1] = TF("fmt.spell_level_imm", maxLvl) end
	if #protLines > 0 then
		for i = 1, #protLines do lines[#lines + 1] = protLines[i] end
	else
		lines[#lines + 1] = T("imm.none")
	end

	local meleeOnHit = collectOnHitList(gfield(ds, "m_cExtraMeleeEffects"))
	local rangedOnHit = collectOnHitList(gfield(ds, "m_cExtraRangedEffects"))
	if #meleeOnHit > 0 or #rangedOnHit > 0 then
		lines[#lines + 1] = ""
		lines[#lines + 1] = T("sec.onhit")
		if #meleeOnHit > 0 then
			lines[#lines + 1] = labelValue(T("onhit.melee"), table.concat(meleeOnHit, ", "))
		end
		if #rangedOnHit > 0 then
			lines[#lines + 1] = labelValue(T("onhit.ranged"), table.concat(rangedOnHit, ", "))
		end
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = T("sec.op_imm")
	local opLabels = collectOpcodeImmunities(ds)
	lines[#lines + 1] = #opLabels > 0 and table.concat(opLabels, ", ") or T("imm.none")

	lines[#lines + 1] = ""
	lines[#lines + 1] = T("sec.spl_imm")
	local spLabels = collectSpellImmunities(ds)
	lines[#lines + 1] = #spLabels > 0 and table.concat(spLabels, ", ") or T("imm.none")

	lines[#lines + 1] = ""
	lines[#lines + 1] = T("sec.prof")
	local profs = collectProficiencies(ds)
	lines[#lines + 1] = #profs > 0 and table.concat(profs, "   ") or T("imm.none")

	return table.concat(lines, "\n")
end

local function screenSize()
	if type(Infinity_GetScreenSize) == "function" then
		local ok, w, h = pcall(Infinity_GetScreenSize)
		if ok and type(w) == "number" and type(h) == "number" and w > 0 and h > 0 then
			return w, h
		end
	end
	return 1920, 1080
end

local function clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

local function applyOffset(i)
	local s = M.slots[i]
	if s and type(Infinity_SetOffset) == "function" then
		pcall(Infinity_SetOffset, menuName(i), s.x, s.y)
	end
end

local function refreshSlot(i, now)
	local s = M.slots[i]
	if not s or not s.active then return end
	local okGet, sprite = pcall(EEex_GameObject_Get, s.actorId)
	if not okGet or sprite == nil then return end
	local name = creatureName(sprite, s.actorId)
	local okBody, body = pcall(buildBody, s.actorId)
	if okBody and type(body) == "string" then
		s.title = name
		s.body = body
	end
	local okBuffs, rows = pcall(buildBuffRows, s.actorId, gameTimeNow())
	if not okBuffs or type(rows) ~= "table" then rows = {} end
	s.buffRows = rows
	rawset(_G, "GSINSP_BUFF_ROWS_" .. tostring(i), rows)
	if #rows > 0 then
		s.buffHeader = TF("fmt.buff_count", #rows)
	else
		s.buffHeader = T("fmt.buff_none")
	end
	s.lastRefresh = now or M.now()
end

local function clearSlotBuffs(i, s)
	if s then
		s.buffRows = {}
		s.buffHeader = ""
	end
	rawset(_G, "GSINSP_BUFF_ROWS_" .. tostring(i), {})
end

function M.now()
	if type(Infinity_GetClockTicks) == "function" then
		local ok, t = pcall(Infinity_GetClockTicks)
		if ok and type(t) == "number" then return t end
	end
	return 0
end

local function closeSlot(i)
	local s = M.slots[i]
	local name = menuName(i)
	if s then
		if s.actorId then M.slotByActor[s.actorId] = nil end
		s.active = false
		s.actorId = nil
		s.areaRes = nil
		s.title = ""
		s.body = ""
	end
	clearSlotBuffs(i, s)
	M.orphanedMenus[i] = nil
	if type(Infinity_PopMenu) == "function" then
		pcall(Infinity_PopMenu, name)
	end
	return false
end

M.closeSlot = closeSlot

local function getKeyCode()
	if type(EEex_Key_GetFromName) ~= "function" then return 118 end
	local keyName = "v"
	if type(Infinity_GetINIString) == "function" then
		local ok, v = pcall(Infinity_GetINIString, "gsInspector", "InspectKey", "v")
		if ok and type(v) == "string" and v ~= "" then keyName = v end
	end
	local ok, code = pcall(EEex_Key_GetFromName, keyName)
	if ok and type(code) == "number" then return code end
	return 118
end

local function isEnabled()
	if type(Infinity_GetINIValue) == "function" then
		local ok, v = pcall(Infinity_GetINIValue, "gsInspector", "Enable", 1)
		if ok and v ~= nil then
			local n = tonumber(v)
			if n ~= nil then return n ~= 0 end
		end
	end
	if type(Infinity_GetINIString) == "function" then
		local ok, v = pcall(Infinity_GetINIString, "gsInspector", "Enable", "1")
		if ok and type(v) == "string" and v ~= "" then
			local n = tonumber(v)
			if n ~= nil then return n ~= 0 end
		end
	end
	return true
end

local function inWorldScreen()
	local ok, res = pcall(function()
		return worldScreen ~= nil and e ~= nil and worldScreen == e:GetActiveEngine()
	end)
	return ok and res == true
end

local function openForObject(obj)
	if obj == nil then return false end
	local actorId = gnum(obj, "m_id", 0)
	if actorId <= 0 then return false end

	local existing = M.slotByActor[actorId]
	if existing and M.slots[existing] and M.slots[existing].active then
		local mname = menuName(existing)
		if type(Infinity_PopMenu) == "function" and type(Infinity_PushMenu) == "function" then
			pcall(Infinity_PopMenu, mname)
			pcall(Infinity_PushMenu, mname)
			applyOffset(existing)
		end
		return true
	end

	local limit = maxSlots()
	local free
	for i = 1, limit do
		local s = M.slots[i]
		if not s or not s.active then free = i break end
	end
	if not free then
		local now = M.now()
		if now - (M._lastLimitMsg or -10000) >= 1500 then
			M._lastLimitMsg = now
			local msg = TF("sys.max_slots", limit)
			if type(Infinity_DisplayString) == "function" then pcall(Infinity_DisplayString, msg) end
		end
		return false
	end

	M.slots[free] = M.slots[free] or {}
	local s = M.slots[free]
	s.active = true
	s.actorId = actorId
	s.areaRes = currentAreaResref()
	s.lastRefresh = -M.REFRESH_MS
	s.title = ""
	s.body = ""
	clearSlotBuffs(free, s)
	rawset(_G, "GSINSP_BUFF_SEL_" .. tostring(free), 0)
	M.slotByActor[actorId] = free

	local sw, sh = screenSize()
	local sx, sy
	if type(EEex_Menu_TranslateXYFromGame) == "function" and obj.m_pos ~= nil then
		local ok, x, y = pcall(EEex_Menu_TranslateXYFromGame, obj.m_pos.x, obj.m_pos.y)
		if ok and type(x) == "number" and type(y) == "number" then sx, sy = x, y end
	end
	local w, h = winW(), winH()
	local bx = sx and (sx + 28) or math.floor((sw - w) / 2)
	local by = sy and (sy - math.floor(h / 2)) or math.floor((sh - h) / 2)
	local cascade = ((free - 1) % 5) * 24
	s.x = clamp(bx + cascade, 0, math.max(0, sw - w))
	s.y = clamp(by + cascade, 0, math.max(0, sh - h))

	refreshSlot(free, M.now())
	if type(Infinity_PushMenu) == "function" then pcall(Infinity_PushMenu, menuName(free)) end
	applyOffset(free)
	return true
end

M.openForObject = openForObject
M.buildBody = buildBody

function M.onKeyPressed(key, bRepeat)
	if bRepeat then return false end
	if not isEnabled() then return false end
	if key ~= getKeyCode() then return false end
	if not inWorldScreen() then return false end
	if type(EEex_GameObject_GetUnderCursor) ~= "function" then return false end
	local ok, obj = pcall(EEex_GameObject_GetUnderCursor)
	if not ok or obj == nil then return false end

	local isSprite
	if type(EEex_GameObject_IsSprite) == "function" then
		local ok2, v = pcall(EEex_GameObject_IsSprite, obj)
		isSprite = ok2 and (v == true or v == 1)
	else
		isSprite = true
	end
	if not isSprite then return false end

	return openForObject(obj)
end

function M.tickSlot(i)
	local s = M.slots[i]
	if not s or not s.active then
		-- 会话销毁后残留在主菜单上的窗口：这里（界面正常渲染中）才安全地收掉
		if M.orphanedMenus[i] and not inWorldScreen() then
			M.orphanedMenus[i] = nil
			local name = menuName(i)
			if type(Infinity_IsMenuOnStack) == "function" then
				local ok, on = pcall(Infinity_IsMenuOnStack, name)
				if ok and (on == true or on == 1) and type(Infinity_PopMenu) == "function" then
					pcall(Infinity_PopMenu, name)
				end
			end
		end
		return false
	end

	local now = M.now()
	if now - (s.lastRefresh or -M.REFRESH_MS) >= M.REFRESH_MS then
		s.lastRefresh = now
		if not isAliveSpriteId(s.actorId) then
			closeSlot(i)
			return false
		end
		local curArea = currentAreaResref()
		if curArea ~= "" and s.areaRes ~= nil and s.areaRes ~= "" and curArea ~= s.areaRes then
			closeSlot(i)
			return false
		end
		refreshSlot(i, now)
	end
	return false
end

M.tickSlot = M.tickSlot

-- 供 .menu 表达式调用的全局函数（返回缓存字符串，避免每帧重组文本）
function gsInspTitle(i)
	local s = M.slots[i]
	return (s and s.title) or ""
end

function gsInspId(i)
	local s = M.slots[i]
	if not s or not s.active or not s.actorId then return "" end
	return T("lbl.id") .. " " .. tostring(s.actorId)
end

function gsInspBody(i)
	local s = M.slots[i]
	return (s and s.body) or ""
end

function gsInspBuffHeader(i)
	local s = M.slots[i]
	return (s and s.buffHeader) or ""
end

function gsInspBuffEnabled(i)
	return true
end

local function buffRowAt(i, rowNumber)
	local s = M.slots[i]
	local rows = s and s.buffRows
	if type(rows) ~= "table" then return nil end
	return rows[rowNumber]
end

function gsInspBuffText(i, rowNumber)
	local row = buffRowAt(i, rowNumber)
	if row and type(row.text) == "string" then return row.text end
	return ""
end

-- bam lua 表达式绝不能返回 nil（传入 CResRef 会崩），空值一律返回 ""
function gsInspBuffBam(i, rowNumber)
	local row = buffRowAt(i, rowNumber)
	if row and type(row.bam) == "string" then return row.bam end
	return ""
end

function gsInspBuffSeq(i, rowNumber)
	local row = buffRowAt(i, rowNumber)
	if row and type(row.seq) == "number" then return row.seq end
	return 0
end

function gsInspCloseLabel()
	return T("win.close")
end

function gsInspClose(i)
	return closeSlot(i)
end

function gsInspDrag(i)
	local s = M.slots[i]
	if not s or not s.active then return false end
	local dx = tonumber(rawget(_G, "motionX")) or 0
	local dy = tonumber(rawget(_G, "motionY")) or 0
	if dx == 0 and dy == 0 then return false end
	local sw, sh = screenSize()
	local w, h = winW(), winH()
	s.x = clamp((s.x or 0) + dx, 0, math.max(0, sw - w))
	s.y = clamp((s.y or 0) + dy, 0, math.max(0, sh - h))
	applyOffset(i)
	return false
end

function gsInspTick(i)
	return M.tickSlot(i)
end

local function resetSlotsAndSweepMenus()
	local limit = maxSlots()
	for i = 1, math.max(limit, #M.slots) do
		local name = menuName(i)
		if type(Infinity_IsMenuOnStack) == "function" then
			local ok, on = pcall(Infinity_IsMenuOnStack, name)
			if ok and (on == true or on == 1) and type(Infinity_PopMenu) == "function" then
				pcall(Infinity_PopMenu, name)
			end
		elseif type(Infinity_PopMenu) == "function" then
			pcall(Infinity_PopMenu, name)
		end
		local s = M.slots[i]
		if s then
			s.active = false
			s.actorId = nil
			s.areaRes = nil
			s.title = ""
			s.body = ""
		end
		clearSlotBuffs(i, s)
		M.orphanedMenus[i] = nil
		rawset(_G, "GSINSP_BUFF_SEL_" .. tostring(i), 0)
	end
	M.slotByActor = {}
end

function M.install()
	if M._installed then return false end
	M._installed = true

	for i = 1, maxSlots() do
		if not M.slots[i] then M.slots[i] = { active = false } end
	end

	if type(EEex_Key_AddPressedListener) == "function" then
		EEex_Key_AddPressedListener(function(key, bRepeat)
			local ok, err = pcall(M.onKeyPressed, key, bRepeat)
			if not ok and type(print) == "function" then print("[GSINSP] key handler error: " .. tostring(err)) end
			return false
		end)
	end

	if type(EEex_Menu_AddMainFileLoadedListener) == "function" then
		EEex_Menu_AddMainFileLoadedListener(function()
			if type(EEex_Menu_LoadFile) == "function" then pcall(EEex_Menu_LoadFile, M.MENU_FILE) end
		end)
	end
	if type(EEex_Menu_AddAfterMainFileReloadedListener) == "function" then
		EEex_Menu_AddAfterMainFileReloadedListener(function()
			if type(EEex_Menu_LoadFile) == "function" then pcall(EEex_Menu_LoadFile, M.MENU_FILE) end
			for i = 1, maxSlots() do
				local s = M.slots[i]
				if s and s.active and type(Infinity_PushMenu) == "function" then
					pcall(Infinity_PushMenu, menuName(i))
					applyOffset(i)
				end
			end
		end)
	end

	if type(EEex_GameState_AddDestroyedListener) == "function" then
		-- 与 M_GSQC 一致：销毁回调里不动界面栈，只清 Lua 状态
		EEex_GameState_AddDestroyedListener(function()
			for i = 1, maxSlots() do
				local s = M.slots[i]
				if s then
					if s.active then M.orphanedMenus[i] = true end
					s.active = false
					s.actorId = nil
					s.areaRes = nil
					s.title = ""
					s.body = ""
				end
				clearSlotBuffs(i, s)
				rawset(_G, "GSINSP_BUFF_SEL_" .. tostring(i), 0)
			end
			M.slotByActor = {}
		end)
	end
	if type(EEex_GameState_AddInitializedListener) == "function" then
		EEex_GameState_AddInitializedListener(function()
			resetSlotsAndSweepMenus()
			M.spellNameCache = {}
			M.spellIconCache = {}
			M.itemInfoCache = {}
			M.effOpCache = {}
			M.statDescLoaded = false
			M.statDesc = nil
			M.kitLoaded = false
			M.kitById = nil
			M.raceLoaded = false
			M.raceNameById = nil
			M.idsCache = {}
			opNameIds = nil
		end)
	end

	return true
end

if type(EEex_Key_AddPressedListener) == "function" or type(EEex_Menu_AddMainFileLoadedListener) == "function" then
	M.install()
end
