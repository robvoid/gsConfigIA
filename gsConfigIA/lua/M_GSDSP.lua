-- gsConfigIA u010: 驱散 / 破魔移除播报
--
-- 需求：移除魔法 / 解除魔法（opcode 58）、破魔类法术（secondary type = 4
-- MagicAttack 的 opcode 221 / 230）与移除学派（opcode 220 / 229）实际移除
-- 效果时，在消息记录里播报「目标失去了哪些法术」。只播报与玩家队伍相关的事件
-- （施法者或目标是队员），过滤纯显示类 opcode；什么都没移除时不播报。
--
-- 做法：
--   1) 在五个引擎移除函数入口装轻量汇编钩子（CGameEffectDispelEffects /
--      CGameEffectDispelSecondaryType / CGameEffectDispelSecondaryTypeOne /
--      CGameEffectDispelSchool / CGameEffectDispelSchoolOne 的
--      ApplyEffect），入口处调用 Lua 快照目标 m_timedEffectList +
--      m_equipedEffectList（按 sourceRes 聚合法术效果数量，忽略纯显示 opcode
--      与触发效果自身来源）。
--   2) 在 EEex_Opcode_AddListsResolvedListener(sprite) 回调里对比快照与当前列表，
--      差额即本次移除的法术；然后通过 CMessageDisplayText 写入消息栏
--      （m_overHead = 0，与 M_GSQ6.lua 同款）。
--
-- 顶层只放纯 Lua；引擎钩子推迟到 EEex_Menu_AddAfterMainFileLoadedListener 回调里。

if EEex_Active == false then return end

gsConfigIA_DispelReport = gsConfigIA_DispelReport or {}
local gsdr = gsConfigIA_DispelReport

gsdr.VERSION = "0.1.0"

local GSDR_TEXT_COLOR = 0xBED7D7

-- 纯显示 / 反馈类 opcode：不参与「被移除法术」统计与播报
local GSDR_COSMETIC_OPS = {
	[7] = true,   -- Colour: Set Character colours by Palette
	[8] = true,   -- Colour: Change by RGB
	[9] = true,   -- Colour: Glow Pulse
	[41] = true,  -- Graphics: Sparkle
	[50] = true,  -- Colour: Glow by RGB (Brief)
	[51] = true,  -- Colour: Strong/Dark by RGB
	[52] = true,  -- Colour: Very Bright by RGB
	[61] = true,  -- Creature RGB color fade
	[66] = true,  -- Graphics: Transparency Fade
	[114] = true, -- Graphics: Dither
	[139] = true, -- Text: Display String
	[140] = true, -- Graphics: Casting Glow
	[141] = true, -- Graphics: Lighting Effects
	[142] = true, -- Graphics: Display Special Effect Icon
	[174] = true, -- Spell Effect: Play Sound Effect
	[215] = true, -- Graphics: Play 3D Effect
	[240] = true, -- Graphics: Remove Special Effect Icon
}

-- 目标函数地址与 prologue 签名（BG2EE 2.7.3.0 / 2.6.6.0，来自 function_names.db）
-- 版本判定复用 M_GSLEG.lua 的 Unmarshal 入口签名（两个版本的钩子函数 prologue
-- 恰好相同，无法只靠它们区分版本）。
local GSDR_TARGETS = {
	["2.7"] = {
		name = "BG2EE 2.7.3.0",
		probeAddr = 0x14037AD4A,
		probeSig = {
			0x48, 0x8B, 0x05, 0xF7, 0xC7, 0x2E, 0x00,
			0x48, 0x8B, 0x88, 0x90, 0x10, 0x00, 0x00,
			0x8B, 0x81, 0xC8, 0x7E, 0x00, 0x00,
		},
		hooks = {
			{ addr = 0x1401B1DE0, kind = 58, origLabel = "GSDSP-Orig-DispelEffects",
				sig = { 0x48, 0x89, 0x4C, 0x24, 0x08 } },
			{ addr = 0x1401B2980, kind = 221, origLabel = "GSDSP-Orig-DispelSecondaryType",
				sig = { 0x40, 0x53, 0x55, 0x41, 0x56 } },
			{ addr = 0x1401B2B80, kind = 230, origLabel = "GSDSP-Orig-DispelSecondaryTypeOne",
				sig = { 0x40, 0x53, 0x55, 0x41, 0x56 } },
			{ addr = 0x1401B25A0, kind = 220, origLabel = "GSDSP-Orig-DispelSchool",
				sig = { 0x40, 0x53, 0x55, 0x41, 0x56 } },
			{ addr = 0x1401B2790, kind = 229, origLabel = "GSDSP-Orig-DispelSchoolOne",
				sig = { 0x40, 0x53, 0x55, 0x41, 0x56 } },
		},
	},
	["2.6"] = {
		name = "BG2EE 2.6.6.0",
		probeAddr = 0x14037A70A,
		probeSig = {
			0x48, 0x8B, 0x05, 0x8F, 0xA9, 0x2E, 0x00,
			0x48, 0x8B, 0x88, 0x90, 0x10, 0x00, 0x00,
			0x8B, 0x81, 0xC8, 0x7E, 0x00, 0x00,
		},
		hooks = {
			{ addr = 0x1401B1BD0, kind = 58, origLabel = "GSDSP-Orig-DispelEffects",
				sig = { 0x48, 0x89, 0x4C, 0x24, 0x08 } },
			{ addr = 0x1401B2770, kind = 221, origLabel = "GSDSP-Orig-DispelSecondaryType",
				sig = { 0x40, 0x53, 0x55, 0x41, 0x56 } },
			{ addr = 0x1401B2970, kind = 230, origLabel = "GSDSP-Orig-DispelSecondaryTypeOne",
				sig = { 0x40, 0x53, 0x55, 0x41, 0x56 } },
			{ addr = 0x1401B2390, kind = 220, origLabel = "GSDSP-Orig-DispelSchool",
				sig = { 0x40, 0x53, 0x55, 0x41, 0x56 } },
			{ addr = 0x1401B2580, kind = 229, origLabel = "GSDSP-Orig-DispelSchoolOne",
				sig = { 0x40, 0x53, 0x55, 0x41, 0x56 } },
		},
	},
}

local function note(msg)
	print("[gsdsp] " .. tostring(msg))
end

local errorCount = 0
local function reportError(where, err)
	errorCount = errorCount + 1
	if errorCount <= 5 then
		note(where .. " 出错：" .. tostring(err))
	end
end

local function isParty(sprite)
	if not sprite then return false end
	local ok, idx = pcall(EEex_Sprite_GetPortraitIndex, sprite)
	return ok and type(idx) == "number" and idx >= 0
end

local function spriteName(sprite)
	if not sprite then return "?" end
	local ok, n = pcall(EEex_Sprite_GetName, sprite)
	if ok and type(n) == "string" and n ~= "" then
		return n
	end
	local ok2, n2 = pcall(function() return sprite.m_sName.m_pchData:get() end)
	if ok2 and type(n2) == "string" and n2 ~= "" then
		return n2
	end
	return "?"
end

local sourceNameCache = {}

local function fetchStr(ref)
	if type(ref) == "number" and ref < 0 then return "" end
	local ok, s = pcall(Infinity_FetchString, ref)
	if ok and type(s) == "string" and not s:match("^[Ii][Nn][Vv][Aa][Ll][Ii][Dd]:") then
		return s
	end
	return ""
end

local function headerName(res, kind)
	local ok, header = pcall(EEex_Resource_Demand, res, kind)
	if not ok or not header then return "" end
	local name = ""
	if kind == "ITM" then
		-- 物品优先已鉴定名：药水的 genericName 常是泛称「药水」（如 POTN02 的
		-- genericName=药水 / identifiedName=抗火药水），只看 genericName 认不出具体药水
		pcall(function() name = fetchStr(header.identifiedName) end)
		if name == "" then
			pcall(function() name = fetchStr(header.genericName) end)
		end
	else
		pcall(function() name = fetchStr(header.genericName) end)
		if name == "" then
			pcall(function() name = fetchStr(header.identifiedName) end)
		end
	end
	return name
end

local function resolveSourceName(res, sourceType)
	if type(res) ~= "string" or res == "" then return "未知来源" end
	local key = res .. "|" .. tostring(sourceType or 0)
	local cached = sourceNameCache[key]
	if cached ~= nil then return cached end

	local name = ""
	if sourceType == 2 then
		name = headerName(res, "ITM")
		if name == "" then name = headerName(res, "SPL") end
	else
		name = headerName(res, "SPL")
		if name == "" then name = headerName(res, "ITM") end
	end
	if name == "" then name = res end
	sourceNameCache[key] = name
	return name
end

local function snapshotEffects(sprite, excludeRes)
	local snap = {}
	local function addList(list)
		if not list then return end
		pcall(EEex_Utility_IterateCPtrList, list, function(eff)
			if not eff then return end
			local opcode = -1
			pcall(function() opcode = tonumber(eff.m_effectId) or -1 end)
			if GSDR_COSMETIC_OPS[opcode] then return end

			local res = ""
			pcall(function() res = eff.m_sourceRes:get() or "" end)
			if type(res) ~= "string" or res == "" then return end
			res = string.upper(res)
			if excludeRes and excludeRes[res] then return end

			local sourceType = 0
			pcall(function() sourceType = tonumber(eff.m_sourceType) or 0 end)
			local rec = snap[res]
			if rec then
				rec.count = rec.count + 1
			else
				snap[res] = { count = 1, sourceType = sourceType }
			end
		end)
	end
	pcall(function() addList(sprite.m_timedEffectList) end)
	pcall(function() addList(sprite.m_equipedEffectList) end)
	return snap
end

local function diffSnapshots(before, after)
	local removed = {}
	for res, rec in pairs(before) do
		local recAfter = after[res]
		local afterCount = recAfter and recAfter.count or 0
		if afterCount < rec.count then
			removed[#removed + 1] = {
				res = res,
				before = rec.count,
				after = afterCount,
				count = rec.count - afterCount,
				sourceType = rec.sourceType,
			}
		end
	end
	table.sort(removed, function(a, b) return a.res < b.res end)
	return removed
end

local function spriteKey(sprite)
	if not sprite then return nil end
	local ok, id = pcall(function() return sprite.m_id end)
	if ok and type(id) == "number" then return id end
	local ok2, uuid = pcall(function() return sprite:getUUID() end)
	if ok2 and type(uuid) == "number" then return uuid end
	return nil
end

local function makeCause(effect, kind, casterSprite, casterParty, targetParty)
	local causeRes = ""
	local causeType = 0
	local sourceId = -1
	local secondaryType = 0
	pcall(function()
		causeRes = effect.m_sourceRes:get() or ""
		causeType = tonumber(effect.m_sourceType) or 0
		sourceId = tonumber(effect.m_sourceId) or -1
		secondaryType = tonumber(effect.m_secondaryType) or 0
	end)
	if type(causeRes) ~= "string" then causeRes = "" end
	return {
		kind = kind,
		res = string.upper(causeRes),
		sourceType = causeType,
		sourceId = sourceId,
		secondaryType = secondaryType,
		casterSprite = casterSprite,
		casterParty = casterParty,
		targetParty = targetParty,
	}
end

local pending = {}

local function onRemoveBeginImpl(effect, sprite, kind)
	if not effect or not sprite then return end
	local k = tonumber(kind) or 0
	if k ~= 58 and k ~= 221 and k ~= 230 and k ~= 220 and k ~= 229 then return end

	-- 严格 MagicAttack：仅播报 secondary type = 4 的破魔类法术
	if k == 221 or k == 230 then
		local sec = 0
		pcall(function() sec = tonumber(effect.m_secondaryType) or 0 end)
		if sec ~= 4 then return end
	end

	local targetParty = isParty(sprite)
	local sourceId = -1
	pcall(function() sourceId = tonumber(effect.m_sourceId) or -1 end)
	local casterSprite = nil
	if sourceId ~= nil and sourceId >= 0 and type(EEex_GameObject_Get) == "function" then
		local ok, obj = pcall(EEex_GameObject_Get, sourceId)
		if ok and obj then casterSprite = obj end
	end
	local casterParty = casterSprite ~= nil and isParty(casterSprite) or false
	if not (targetParty or casterParty) then return end

	local cause = makeCause(effect, k, casterSprite, casterParty, targetParty)
	local key = spriteKey(sprite)
	if not key then return end

	local entry = pending[key]
	if entry then
		-- 同一轮列表结算里多次触发：保留最早快照，追加来源；并排除新来源自身
		if cause.res ~= "" then entry.snapshot[cause.res] = nil end
		entry.causes[#entry.causes + 1] = cause
	else
		local exclude = {}
		if cause.res ~= "" then exclude[cause.res] = true end
		pending[key] = {
			snapshot = snapshotEffects(sprite, exclude),
			causes = { cause },
		}
	end
end

function gsConfigIA_DispelReport_OnRemoveBegin(effect, sprite, kind)
	local ok, err = pcall(onRemoveBeginImpl, effect, sprite, kind)
	if not ok then reportError("移除入口钩子", err) end
end

local function formatRemovedList(removed)
	local parts = {}
	for _, item in ipairs(removed) do
		local name = resolveSourceName(item.res, item.sourceType)
		if item.after > 0 then
			name = name .. "（部分 " .. tostring(item.count) .. "/" .. tostring(item.before) .. "）"
		end
		parts[#parts + 1] = name
	end
	return table.concat(parts, "、")
end

local function sendMessage(sprite, nameFallback, text)
	local sent = false
	if type(EEex_NewUD) == "function"
		and type(EEex_RunWithStackManager) == "function"
		and EngineGlobals and EngineGlobals.g_pBaldurChitin then
		sent = pcall(function()
			local handler = EngineGlobals.g_pBaldurChitin.m_cMessageHandler
			if not handler then error("m_cMessageHandler missing") end
			local id = sprite.m_id
			local nameColor = GSDR_TEXT_COLOR
			pcall(function()
				nameColor = CVidPalette.RANGE_COLORS:get(sprite.m_baseStats.m_colors:get(2))
			end)
			local msg = EEex_NewUD("CMessageDisplayText")
			EEex_RunWithStackManager({
				{ name = "text", struct = "CString", constructor = { args = { text } } },
			}, function(manager)
				msg:Construct(sprite.m_sName, manager:getUD("text"),
					nameColor, GSDR_TEXT_COLOR, -1, id, id)
			end)
			msg.m_overHead = 0 -- 0 = 进消息栏
			handler:AddMessage(msg, false)
		end)
	end
	if sent then return true end

	local nm = nameFallback
	if type(nm) ~= "string" or nm == "" then nm = spriteName(sprite) end
	if type(Infinity_DisplayString) == "function" then
		pcall(Infinity_DisplayString, nm .. "：" .. text)
	end
	return false
end

local function finishPending(sprite, entry)
	local after = snapshotEffects(sprite, nil)
	local removed = diffSnapshots(entry.snapshot, after)
	if #removed == 0 then return end

	local listText = formatRemovedList(removed)
	local targetName = spriteName(sprite)

	local causeParts = {}
	local seenCause = {}
	for _, c in ipairs(entry.causes) do
		local nm = resolveSourceName(c.res, c.sourceType)
		if not seenCause[nm] then
			seenCause[nm] = true
			causeParts[#causeParts + 1] = nm
		end
	end
	if #causeParts == 0 then causeParts[1] = "驱散" end
	local causeText = table.concat(causeParts, " / ")

	local casterPartySprite = nil
	for _, c in ipairs(entry.causes) do
		if c.casterParty and c.casterSprite then
			casterPartySprite = c.casterSprite
			break
		end
	end

	local speakerSprite, speakerName, text
	if casterPartySprite then
		speakerSprite = casterPartySprite
		speakerName = spriteName(casterPartySprite)
		text = causeText .. " → " .. targetName .. "：失去 " .. listText
	elseif entry.causes[1] and entry.causes[1].targetParty then
		speakerSprite = sprite
		speakerName = targetName
		text = "被 " .. causeText .. " 移除了 " .. listText
	else
		speakerSprite = sprite
		speakerName = targetName
		text = causeText .. " 移除了 " .. listText
	end
	sendMessage(speakerSprite, speakerName, text)
end

function gsConfigIA_DispelReport_OnListsResolved(sprite)
	if next(pending) == nil then return end
	if not sprite then return end
	local key = spriteKey(sprite)
	if not key then return end
	local entry = pending[key]
	if not entry then return end
	pending[key] = nil
	local ok, err = pcall(finishPending, sprite, entry)
	if not ok then reportError("列表结算回调", err) end
end

-- ---------------------------------------------------------------------------
-- 钩子安装
-- ---------------------------------------------------------------------------
local function sigMatch(addr, sig)
	for i = 1, #sig do
		local ok, b = pcall(EEex_ReadU8, addr + i - 1)
		if not ok or b ~= sig[i] then return false end
	end
	return true
end

local function detectTarget()
	for _, key in ipairs({ "2.7", "2.6" }) do
		local t = GSDR_TARGETS[key]
		if sigMatch(t.probeAddr, t.probeSig) then
			return key, t
		end
	end
	return nil, nil
end

local function withCodeProtection(what, fn)
	if type(EEex_DisableCodeProtection) == "function" then
		local ok, err = pcall(EEex_DisableCodeProtection)
		if not ok then note(what .. "：关代码保护失败：" .. tostring(err)) end
	end
	local ok, err = pcall(fn)
	if type(EEex_EnableCodeProtection) == "function" then
		pcall(EEex_EnableCodeProtection)
	end
	if not ok then error(err, 0) end
end

local function installOneHook(h)
	local asm = EEex_FlattenTable({
		{ [[
#STACK_MOD(8)
#MAKE_SHADOW_SPACE(80)
mov qword ptr ss:[rsp+#SHADOW_SPACE_BOTTOM(-8)], rcx
mov qword ptr ss:[rsp+#SHADOW_SPACE_BOTTOM(-16)], rdx
]] },
		EEex_GenLuaCall("gsConfigIA_DispelReport_OnRemoveBegin", {
			["args"] = {
				function(off) return { "mov qword ptr ss:[rsp+#$(1)], rcx #ENDL", { off } }, "CGameEffect" end,
				function(off) return { "mov qword ptr ss:[rsp+#$(1)], rdx #ENDL", { off } }, "CGameSprite" end,
				function(off) return { "mov qword ptr ss:[rsp+#$(1)], " .. tostring(h.kind) .. " #ENDL", { off } } end,
			},
		}),
		{ [[
call_error:
mov rdx, qword ptr ss:[rsp+#SHADOW_SPACE_BOTTOM(-16)]
mov rcx, qword ptr ss:[rsp+#SHADOW_SPACE_BOTTOM(-8)]
#DESTROY_SHADOW_SPACE
jmp #L(]] .. h.origLabel .. [[)
]] },
	})
	EEex_HookShimFunctionMaintainOriginal(h.addr, #h.sig, h.origLabel, asm)
end

local function installHooks()
	if gsdr.hooksInstalled then return end
	if type(EEex_HookShimFunctionMaintainOriginal) ~= "function"
		or type(EEex_GenLuaCall) ~= "function"
		or type(EEex_ReadU8) ~= "function"
		or type(EEex_FlattenTable) ~= "function"
		or type(EEex_Opcode_AddListsResolvedListener) ~= "function" then
		note("缺少钩子/内存/监听 API，未安装")
		return
	end

	local key, t = detectTarget()
	if not t then
		note("未找到已知版本签名（BG2EE 2.7.3.0 / 2.6.6.0 都不匹配），未安装")
		return
	end
	for _, h in ipairs(t.hooks) do
		if not sigMatch(h.addr, h.sig) then
			note("目标函数 prologue 不匹配（" .. t.name .. "），未安装")
			return
		end
	end

	local ok, err = pcall(function()
		withCodeProtection("驱散移除钩子", function()
			for _, h in ipairs(t.hooks) do
				installOneHook(h)
			end
		end)
	end)
	if not ok then
		note("钩子安装失败：" .. tostring(err))
		return
	end

	local okL, errL = pcall(EEex_Opcode_AddListsResolvedListener, gsConfigIA_DispelReport_OnListsResolved)
	if not okL then
		note("注册效果列表回调失败：" .. tostring(errL))
		return
	end

	gsdr.hooksInstalled = true
	gsdr.versionKey = key
	note("钩子安装完成（" .. t.name .. "）")
end

local function onMainFileLoaded()
	installHooks()
end

if type(EEex_Menu_AddAfterMainFileLoadedListener) == "function" then
	EEex_Menu_AddAfterMainFileLoadedListener(onMainFileLoaded)
else
	print("[gsdsp] 缺少 EEex_Menu_AddAfterMainFileLoadedListener，未初始化")
end

-- 供离线单测使用（不影响正常逻辑）
gsdr._test = {
	isCosmetic = function(op) return GSDR_COSMETIC_OPS[op] == true end,
	isParty = isParty,
	snapshot = snapshotEffects,
	diff = diffSnapshots,
	resolveName = resolveSourceName,
	clearCache = function() sourceNameCache = {} end,
	resetPending = function() pending = {} end,
	pendingCount = function()
		local n = 0
		for _ in pairs(pending) do n = n + 1 end
		return n
	end,
}
