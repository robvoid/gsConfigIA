-- gsConfigIA u013: 降低抗性类法术/技能生效后播报目标剩余抗性（额外信息）
--
-- 统一 Lua 监听，不改任何 SPL 资源：用 EEex 效果列表结算回调，按精灵缓存
-- 11 项抗性（EEex_Sprite_GetActiveStats），发现某项下降时再扫一次该精灵的
-- 效果列表，确认来源属于约定的 51 个法术/技能（含 13 个减抗 opcode：
-- 27~31、86~89、166、173），然后经 CMessageDisplayText 播报到消息栏。
-- 仅播报与玩家队伍相关的事件（施法者或目标至少一方是队员），只列出本次
-- 下降的抗性项，多项合并为一条。
-- Baldur.lua 开关（[Game Options] 节，改完重启游戏生效）：
--   SetPrivateProfileString('Game Options','GsResistReport','0')  关闭本播报（默认 1）
--
-- 顶层只放纯 Lua；监听注册推迟到 EEex_Menu_AddAfterMainFileLoadedListener。

if EEex_Active == false then return end

gsConfigIA_ResistReport = gsConfigIA_ResistReport or {}
local gsrr = gsConfigIA_ResistReport

gsrr.VERSION = "0.1.0"

local GS_GSRR_TEXT_COLOR = 0xBED7D7

-- 抗性字段与显示名（按播报顺序）
local RESIST_FIELDS = {
	{ field = "m_nResistFire", name = "火焰抗性" },
	{ field = "m_nResistCold", name = "寒冷抗性" },
	{ field = "m_nResistElectricity", name = "电击抗性" },
	{ field = "m_nResistAcid", name = "酸液抗性" },
	{ field = "m_nResistMagic", name = "魔法抗性" },
	{ field = "m_nMagicDamageResistance", name = "魔法伤害抗性" },
	{ field = "m_nResistPoison", name = "毒素抗性" },
	{ field = "m_nResistSlashing", name = "挥砍抗性" },
	{ field = "m_nResistCrushing", name = "粉碎抗性" },
	{ field = "m_nResistPiercing", name = "穿刺抗性" },
	{ field = "m_nResistMissile", name = "飞弹抗性" },
}

-- 减抗 opcode -> RESIST_FIELDS 序号
local OPCODE_TO_STAT = {
	[30] = 1,  -- Fire
	[28] = 2,  -- Cold
	[29] = 3,  -- Electricity
	[27] = 4,  -- Acid
	[166] = 5, -- Magic
	[31] = 6,  -- Magic Damage
	[173] = 7, -- Poison
	[86] = 8,  -- Slashing
	[87] = 9,  -- Crushing
	[88] = 10, -- Piercing
	[89] = 11, -- Missile
}

-- 约定的 51 个法术/技能（外加 EFF/父法术名兜底），大小写统一为大写
local WHITELIST = {}
for _, res in ipairs({
	"SPWI514", "SPWI608", "SPWI805",
	"SPWII12", "SPWII13", "SPWII29",
	"SPWII46", "SPWII47", "SPWII48", "SPWII49",
	"S!DRU10", "S!DRU11", "S!DRU12", "S!DRU13",
	"SPIN532", "SPIN682",
	"SPINI01", "SPINI03", "SPINI07", "SPINI100", "SPINI94C",
	"SPINI19", "SPINI95", "SPINI97D", "SPPRI24", "SPWSL06A",
	"SUPERSPL", "SPIN553", "SPINI72", "SPINI74", "SPINI76",
	"Q6MCA3", "Q6MCB4", "Q6MCB6", "Q6MCC1", "Q6MCD70", "Q6MCD4",
	"Q6MCF1", "Q6MCF10", "Q6MCG3", "Q6MCG60", "Q6MCG7", "Q6MCG9",
	"Q6MCJ4", "Q6MCJ5", "Q6MCK3", "Q6MCK5D", "Q6MCK70", "Q6MCL1A",
	"Q6ZSS2B2",
	"C4MKF2A1", "C4MKF2B1", "C4MKF2C1", "C4MKF2D1", "C4MKF2E1",
	-- EFF / 父法术来源兜底
	"C4MKF2A", "C4MKF2B", "C4MKF2C", "C4MKF2D", "C4MKF2E",
	"Q6MCK5", "Q6MCK71", "Q6MCJ11", "Q6MCL1B", "Q6MCL2", "Q6ZSS2B1",
}) do
	WHITELIST[res] = true
end

local function iniEnabled(iniKey, def)
	if type(Infinity_GetINIValue) == "function" then
		local ok, v = pcall(Infinity_GetINIValue, "Game Options", iniKey, def)
		if ok and v ~= nil then
			local n = tonumber(v)
			if n ~= nil then return n ~= 0 end
		end
	end
	if type(Infinity_GetINIString) == "function" then
		local ok, v = pcall(Infinity_GetINIString, "Game Options", iniKey, tostring(def))
		if ok and type(v) == "string" and v ~= "" then
			local n = tonumber(v)
			if n ~= nil then return n ~= 0 end
		end
	end
	return def ~= 0
end

local function loadConfig()
	gsrr.enabled = iniEnabled("GsResistReport", 1)
end

gsrr.enabled = true

local function note(msg)
	print("[gsres] " .. tostring(msg))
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
	if ok and type(n) == "string" and n ~= "" then return n end
	local ok2, n2 = pcall(function() return sprite.m_sName.m_pchData:get() end)
	if ok2 and type(n2) == "string" and n2 ~= "" then return n2 end
	return "?"
end

local function fetchStr(ref)
	if type(ref) == "number" and ref < 0 then return "" end
	local ok, s = pcall(Infinity_FetchString, ref)
	if ok and type(s) == "string" and not s:match("^[Ii][Nn][Vv][Aa][Ll][Ii][Dd]:") then
		return s
	end
	return ""
end

local sourceNameCache = gsrr.sourceNameCache or {}
gsrr.sourceNameCache = sourceNameCache

local function resolveSpellName(res)
	if type(res) ~= "string" or res == "" then return "" end
	local cached = sourceNameCache[res]
	if cached ~= nil then return cached end
	local name = ""
	local ok, header = pcall(EEex_Resource_Demand, res, "SPL")
	if ok and header then
		local n1, n2 = nil, nil
		pcall(function() n1 = fetchStr(header.genericName) end)
		if n1 == "" then pcall(function() n2 = fetchStr(header.identifiedName) end) end
		name = n1 ~= "" and n1 or (n2 or "")
	end
	if name == "" then name = res end
	sourceNameCache[res] = name
	return name
end

local function signedAmount(eff)
	local a = tonumber(eff.m_effectAmount) or 0
	if a > 2147483647 then a = a - 4294967296 end
	return a
end

local function isLoweringEffect(op, a, ty)
	if OPCODE_TO_STAT[op] == nil then return false end
	if ty == 0 then return a < 0 end
	if ty == 1 then return a <= 0 end
	if ty == 2 then return a < 100 end
	return false
end

-- 返回归一化后的来源 resref（空来源的 q6mcd4.eff：粉碎抗 -2）或 nil
local function normalizeWhitelistRes(res, op, a)
	if WHITELIST[res] then return res end
	if res == "" and op == 87 and a == -2 then return "Q6MCD4" end
	return nil
end

local function sendMessage(sprite, text)
	local sent = false
	if type(EEex_NewUD) == "function"
		and type(EEex_RunWithStackManager) == "function"
		and EngineGlobals and EngineGlobals.g_pBaldurChitin then
		sent = pcall(function()
			local handler = EngineGlobals.g_pBaldurChitin.m_cMessageHandler
			if not handler then error("m_cMessageHandler missing") end
			local id = sprite.m_id
			local nameColor = GS_GSRR_TEXT_COLOR
			pcall(function()
				nameColor = CVidPalette.RANGE_COLORS:get(sprite.m_baseStats.m_colors:get(2))
			end)
			local msg = EEex_NewUD("CMessageDisplayText")
			EEex_RunWithStackManager({
				{ name = "text", struct = "CString", constructor = { args = { text } } },
			}, function(manager)
				msg:Construct(sprite.m_sName, manager:getUD("text"),
					nameColor, GS_GSRR_TEXT_COLOR, -1, id, id)
			end)
			msg.m_overHead = 0 -- 0 = 进消息栏
			handler:AddMessage(msg, false)
		end)
	end
	if sent then return true end

	local nm = spriteName(sprite)
	if type(Infinity_DisplayString) == "function" then
		pcall(Infinity_DisplayString, nm .. "：" .. text)
	end
	return false
end

local function readResistStats(sprite)
	local ok, ds = pcall(EEex_Sprite_GetActiveStats, sprite)
	if not ok or not ds then return nil end
	local vals = {}
	for i = 1, #RESIST_FIELDS do
		local v = ds[RESIST_FIELDS[i].field]
		if type(v) ~= "number" then return nil end
		vals[i] = v
	end
	return vals
end

-- 扫描目标当前效果列表：确认有白名单来源、opcode 对应本次下降项、且与队伍相关
local function scanActiveDebuffs(sprite, decreasedSet, targetParty)
	local matched = false
	local casterPartySprite = nil
	local names = {}
	local seenName = {}

	local function consider(eff)
		if not eff then return end
		local op = tonumber(eff.m_effectId) or -1
		local statIdx = OPCODE_TO_STAT[op]
		if not statIdx or not decreasedSet[statIdx] then return end
		local a = signedAmount(eff)
		local ty = tonumber(eff.m_dWFlags) or 0
		if not isLoweringEffect(op, a, ty) then return end

		local rawRes = ""
		pcall(function() rawRes = eff.m_sourceRes:get() or "" end)
		if type(rawRes) ~= "string" then rawRes = "" end
		rawRes = string.upper(rawRes)

		local normRes = normalizeWhitelistRes(rawRes, op, a)
		if not normRes then return end

		local srcId = -1
		pcall(function() srcId = tonumber(eff.m_sourceId) or -1 end)
		local caster = nil
		if srcId ~= nil and srcId >= 0 and type(EEex_GameObject_Get) == "function" then
			local ok, obj = pcall(EEex_GameObject_Get, srcId)
			if ok and obj then caster = obj end
		end
		local casterParty = caster ~= nil and isParty(caster) or false
		if not (targetParty or casterParty) then return end

		matched = true
		if casterParty and not casterPartySprite then casterPartySprite = caster end
		local nm = resolveSpellName(normRes)
		if nm ~= "" and not seenName[nm] then
			seenName[nm] = true
			names[#names + 1] = nm
		end
	end

	local function addList(list)
		if not list or type(EEex_Utility_IterateCPtrList) ~= "function" then return end
		pcall(EEex_Utility_IterateCPtrList, list, function(eff)
			local ok, err = pcall(consider, eff)
			if not ok then reportError("效果扫描", err) end
			return nil
		end)
	end
	pcall(function() addList(sprite.m_timedEffectList) end)
	pcall(function() addList(sprite.m_equipedEffectList) end)

	return {
		matched = matched,
		casterPartySprite = casterPartySprite,
		names = names,
	}
end

local track = gsrr.track or {}
gsrr.track = track

local function clearTrack()
	for k in pairs(track) do track[k] = nil end
end

local function spriteKey(sprite)
	if not sprite then return nil end
	local ok, id = pcall(function() return sprite.m_id end)
	if ok and type(id) == "number" then return id end
	return nil
end

local function processSprite(sprite)
	if gsrr.enabled == false then return end
	if not sprite then return end
	local key = spriteKey(sprite)
	if not key then return end
	local vals = readResistStats(sprite)
	if not vals then return end

	local st = track[key]
	if not st then
		track[key] = { vals = vals }
		return
	end

	local decreased = {}
	local decreasedSet = {}
	for i = 1, #RESIST_FIELDS do
		local prev = st.vals[i]
		if prev ~= nil and vals[i] < prev then
			decreased[#decreased + 1] = i
			decreasedSet[i] = true
		end
	end
	st.vals = vals
	if #decreased == 0 then return end

	local targetParty = isParty(sprite)
	local info = scanActiveDebuffs(sprite, decreasedSet, targetParty)
	if not info.matched then return end

	local parts = {}
	for _, idx in ipairs(decreased) do
		parts[#parts + 1] = RESIST_FIELDS[idx].name .. " " .. string.format("%d%%", math.floor(vals[idx]))
	end
	local partsText = table.concat(parts, "、")
	local spellText = #info.names > 0 and table.concat(info.names, " / ") or "减抗效果"

	if info.casterPartySprite then
		local targetName = spriteName(sprite)
		sendMessage(info.casterPartySprite, spellText .. " → " .. targetName .. "：剩余 " .. partsText)
	else
		sendMessage(sprite, "受到 " .. spellText .. "：剩余 " .. partsText)
	end
end

function gsConfigIA_ResistReport_OnListsResolved(sprite)
	local ok, err = pcall(processSprite, sprite)
	if not ok then reportError("列表结算回调", err) end
end

local function registerListeners()
	if gsrr.registered then return end
	local fn = gsConfigIA_ResistReport_OnListsResolved
	if type(EEex_Opcode_AddDeferredListsResolvedListener) == "function" then
		local ok, err = pcall(EEex_Opcode_AddDeferredListsResolvedListener, fn)
		if ok then
			gsrr.registered = "deferred"
			return
		end
		reportError("注册延迟列表回调", err)
	end
	if type(EEex_Opcode_AddListsResolvedListener) == "function" then
		local ok, err = pcall(EEex_Opcode_AddListsResolvedListener, fn)
		if ok then
			gsrr.registered = "immediate"
			return
		end
		reportError("注册列表回调", err)
	end
	note("缺少 EEex 效果列表结算监听 API，未注册")
end

local function installStateHooks()
	if gsrr.stateHooksInstalled then return end
	if type(EEex_GameState_AddDestroyedListener) == "function" then
		pcall(EEex_GameState_AddDestroyedListener, clearTrack)
	end
	if type(EEex_GameState_AddInitializedListener) == "function" then
		pcall(EEex_GameState_AddInitializedListener, clearTrack)
	end
	gsrr.stateHooksInstalled = true
end

local function onMainFileLoaded()
	loadConfig()
	installStateHooks()
	registerListeners()
end

if type(EEex_Menu_AddAfterMainFileLoadedListener) == "function" then
	EEex_Menu_AddAfterMainFileLoadedListener(onMainFileLoaded)
else
	print("[gsres] 缺少 EEex_Menu_AddAfterMainFileLoadedListener，未初始化")
end

-- 供离线单测使用（不影响正常逻辑）
gsrr._test = {
	processSprite = function(sprite)
		local ok, err = pcall(processSprite, sprite)
		if not ok then reportError("测试回调", err) end
	end,
	clearTrack = clearTrack,
	registerListeners = registerListeners,
	isEnabled = function() return gsrr.enabled ~= false end,
	isLoweringEffect = isLoweringEffect,
	trackCount = function()
		local c = 0
		for _ in pairs(track) do c = c + 1 end
		return c
	end,
	whitelistHas = function(res)
		return WHITELIST[res] == true
	end,
}
