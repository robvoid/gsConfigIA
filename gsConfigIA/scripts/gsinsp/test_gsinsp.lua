-- Offline tests for gsInspectorProto. Runs on both Lua 5.2 and LuaJIT (5.1).
-- Console output is ASCII-only so both hosts print cleanly.

local source = debug.getinfo(1, "S").source or ""
local scriptPath = source:sub(1, 1) == "@" and source:sub(2) or source
scriptPath = scriptPath:gsub("\\", "/")
local dir = scriptPath:match("^(.*)/[^/]+$")
assert(dir, "cannot resolve script directory")

local luaDir = dir .. "/../../lua/"
local menuPath = dir .. "/../../menu/GSINSP.menu"

local function loadFile(path)
	local fn, err = loadfile(path)
	assert(fn, "loadfile failed: " .. path .. " : " .. tostring(err))
	return fn()
end

-- Load once in bare Lua (no EEex globals) to verify safe top-level behavior.
loadFile(luaDir .. "M_GSINSP.lua")
assert(type(GSINSP) == "table" and GSINSP._installed == false, "module must not install without EEex")

local function resRef(s)
	return { get = function(self) return s end }
end

local function freshEnv()
	for k in pairs(_G) do
		if k == "GSINSP" or k == "GSINSP_L10N_TABLES" or k == "GSINSP_OPCODE_IDS" or k == "GSINSP_LAYOUT"
			or k:match("^GSINSP_BUFF") or k:match("^gsInsp") or k == "worldScreen" or k == "e"
			or k == "motionX" or k == "motionY" or k == "EngineGlobals" or k == "EEex_Active" then
			_G[k] = nil
		end
	end

	local env = {
		clock = 10000,
		gameTime = 1000,
		lang = "zh_CN",
		stack = {},
		pushes = {},
		pops = {},
		offsets = {},
		displayed = {},
		keyListeners = {},
		mainLoaded = {},
		afterReload = {},
		gsDestroyed = {},
		gsInitialized = {},
		loadedMenus = {},
		objects = {},
		alive = {},
		splDb = {},
		itemDb = {},
		effDb = {},
		demandCalls = {},
		strrefs = {
			[9001] = "  Alpha Demon  ", [9002] = "Beta Mage", [7001] = "Fire Shield", [7002] = "Magic Shield",
			[8001] = "BerserkerKit", [8002] = "OtyrClericKit", [9003] = "HumanRace", [9004] = "DwarfRace",
			[7101] = "Poisoned", [7102] = "Custom State",
			[7103] = "HasteSpell", [7104] = "StoneskinSpell", [7105] = "HiddenSpell", [7106] = "RadarInternal",
			[7107] = "BlessSpell", [7201] = "PotionOfHeal", [7202] = "SwordOfSkip",
		},
		hover = nil,
		areaRes = "AR0300",
		inWorld = true,
		inspectorEnable = "1",
		lastAllowDead = nil,
	}

	local world = {}
	env.world = world
	_G.worldScreen = world
	_G.e = { GetActiveEngine = function() return env.inWorld and world or {} end }

	_G.EEex_Active = true
	_G.Infinity_GetINIString = function(sec, key, def)
		if sec == "Language" and key == "Text" then return env.lang end
		if sec == "gsInspector" and key == "InspectKey" then return "v" end
		if sec == "gsInspector" and key == "Enable" then return env.inspectorEnable end
		return def
	end
	_G.Infinity_FetchString = function(sr) return env.strrefs[sr] or "" end
	_G.Infinity_GetClockTicks = function() return env.clock end
	_G.EngineGlobals = { g_pBaldurChitin = { m_pObjectGame = { m_worldTime = { m_gameTime = env.gameTime } } } }
	function env.setGameTime(t)
		env.gameTime = t
		_G.EngineGlobals.g_pBaldurChitin.m_pObjectGame.m_worldTime.m_gameTime = t
	end
	_G.Infinity_GetScreenSize = function() return 1280, 800 end
	_G.Infinity_SetOffset = function(name, x, y) env.offsets[name] = { x = x, y = y } end
	_G.Infinity_PushMenu = function(name)
		env.pushes[#env.pushes + 1] = name
		for i = #env.stack, 1, -1 do
			if env.stack[i] == name then table.remove(env.stack, i) end
		end
		env.stack[#env.stack + 1] = name
	end
	_G.Infinity_PopMenu = function(name)
		env.pops[#env.pops + 1] = name
		for i = #env.stack, 1, -1 do
			if env.stack[i] == name then table.remove(env.stack, i) end
		end
	end
	_G.Infinity_IsMenuOnStack = function(name)
		for i = 1, #env.stack do if env.stack[i] == name then return true end end
		return false
	end
	_G.Infinity_DisplayString = function(msg) env.displayed[#env.displayed + 1] = msg end
	_G.EEex_Menu_LoadFile = function(name) env.loadedMenus[name] = (env.loadedMenus[name] or 0) + 1 end

	_G.EEex_Key_AddPressedListener = function(fn) env.keyListeners[#env.keyListeners + 1] = fn end
	_G.EEex_Menu_AddMainFileLoadedListener = function(fn) env.mainLoaded[#env.mainLoaded + 1] = fn end
	_G.EEex_Menu_AddAfterMainFileReloadedListener = function(fn) env.afterReload[#env.afterReload + 1] = fn end
	_G.EEex_GameState_AddDestroyedListener = function(fn) env.gsDestroyed[#env.gsDestroyed + 1] = fn end
	_G.EEex_GameState_AddInitializedListener = function(fn) env.gsInitialized[#env.gsInitialized + 1] = fn end

	_G.EEex_Key_GetFromName = function(name)
		if name == "v" or name == "V" then return 118 end
		if name == "x" then return 120 end
		return 0
	end

	_G.EEex_Menu_TranslateXYFromGame = function(x, y) return x - 400, y - 300 end
	_G.EEex_Area_GetVisible = function() return { m_resref = resRef(env.areaRes) } end
	_G.EEex_GameObject_GetUnderCursor = function() return env.hover end
	_G.EEex_GameObject_Get = function(id) return env.objects[id] end
	_G.EEex_GameObject_IsSprite = function(obj, allowDead)
		if not obj or obj._isSprite ~= true then return false end
		if allowDead then return true end
		return env.alive[obj.m_id] ~= false
	end
	_G.EEex_GameObject_IsSpriteID = function(id, allowDead)
		env.lastAllowDead = allowDead
		local obj = env.objects[id]
		if not obj then return false end
		if allowDead then return true end
		return env.alive[id] ~= false
	end
	_G.EEex_Sprite_GetActiveStats = function(sprite) return sprite._stats end
	_G.EEex_Sprite_GetName = function(sprite) return sprite._fallbackName or "" end
	_G.EEex_Utility_IterateCPtrList = function(list, fn)
		for i = 1, #list do
			if fn(list[i]) then break end
		end
	end
	_G.EEex_Resource_Demand = function(resref, ext)
		env.demandCalls[resref] = (env.demandCalls[resref] or 0) + 1
		ext = tostring(ext):upper()
		if ext == "ITM" then return env.itemDb[resref] end
		if ext == "EFF" then return env.effDb[resref] end
		return env.splDb[resref]
	end

	local twoDAMocks = {
		KITLIST = {
			{ label = "BERSERKER", KITIDS = "0x00004001", CLASS = "2", MIXED = "8001", LOWER = "8001" },
			{ label = "OHTYR", KITIDS = "16424", CLASS = "3", MIXED = "8002", LOWER = "8002" },
		},
		racetext = {
			{ label = "HUMAN", ID = "1", NAME = "9003" },
			{ label = "DWARF", ID = "4", NAME = "9004" },
		},
		STATDESC = {
			{ label = "6", DESCRIPTION = "7101", BAM_FILE = "****" },
			{ label = "10", DESCRIPTION = "7102", BAM_FILE = "CUSTICON" },
		},
	}
	_G.EEex_Resource_Load2DA = function(resref)
		local rows = twoDAMocks[resref] or twoDAMocks[resref:upper()] or {}
		return { m_nSizeY = #rows, _rows = rows }
	end
	_G.EEex_Resource_Get2DARowLabel = function(arr, i) return arr._rows[i + 1].label end
	_G.EEex_Resource_GetAt2DALabels = function(arr, col, rowLabel)
		for i = 1, arr.m_nSizeY do
			local row = arr._rows[i]
			if row.label == rowLabel then return row[col] or "*" end
		end
		return "*"
	end

	local idsSymbols = { ["CLASS:101"] = "BEHOLDER", ["RACE:105"] = "SPIDER" }
	_G.EEex_Resource_LoadIDS = function(resref, asArray) return { _res = resref } end
	_G.EEex_Resource_GetIDSLine = function(ids, id) return idsSymbols[ids._res .. ":" .. id] end

	local function makeSpell(nameSr, icon)
		local ability = { quickSlotIcon = resRef(icon) }
		return {
			genericName = nameSr,
			getAbilityForLevel = function(self, lvl) return ability end,
			getAbility = function(self, i) return ability end,
		}
	end

	env.splDb["SPFIREG"] = makeSpell(7001, "SPFIREG")
	env.splDb["SPMAG02"] = makeSpell(7002, "SPMAG02")
	env.splDb["SPHASTE"] = makeSpell(7103, "SPHASTI")
	env.splDb["SPSTONE"] = makeSpell(7104, "SPSTONI")
	env.splDb["SPHIDE"] = makeSpell(7105, "SPHIDI")
	env.splDb["CDHLYSY2"] = makeSpell(7106, "SPRADI")
	env.splDb["SPBLESS"] = makeSpell(7107, "SPBLESI")
	env.itemDb["POTION01"] = { identifiedName = 7201, itemType = 9, itemIcon = resRef("IPOTI") }
	env.itemDb["SWORD01"] = { identifiedName = 7202, itemType = 3, itemIcon = resRef("ISWO") }
	env.effDb["GSEFF_POIS"] = { m_effectId = 25 }
	env.effDb["GSEFF_SIL"] = { m_effectId = 38 }

	function env.makeStats()
		local levels = {}
		for i = 0, 9 do levels[i] = 0 end
		levels[3] = 1
		levels[4] = 2
		return {
			m_nMaxHitPoints = 130,
			m_nArmorClass = -4,
			m_nTHAC0 = 3,
			m_nHitBonus = 0, m_THAC0BonusRight = 0,
			m_nNumberOfAttacks = 2, m_generalState = 0,
			m_nKit = 0,
			m_nLevel1 = 15, m_nLevel2 = 0, m_nLevel3 = 0,
			m_nSTR = 18, m_nSTRExtra = 50, m_nDEX = 17, m_nCON = 16,
			m_nINT = 14, m_nWIS = 12, m_nCHR = 10,
			m_nSaveVSDeath = 8, m_nSaveVSWands = 6, m_nSaveVSPoly = 7,
			m_nSaveVSBreath = 9, m_nSaveVSSpell = 5,
			m_nStoneSkins = 4, m_bSeeInvisible = 1, m_bImmunityToBackStab = 1, m_bImprovedHaste = 1,
			m_nResistFire = 50, m_nResistCold = 100, m_nResistElectricity = 0, m_nResistAcid = 25,
			m_nResistMagic = 80, m_nMagicDamageResistance = 0, m_nResistPoison = 100,
			m_nResistSlashing = 10, m_nResistCrushing = 20, m_nResistPiercing = 30, m_nResistMissile = 40,
			m_cImmunitiesEffect = {
				{ m_effectId = 175 }, { m_effectId = 185 },
				{ m_effectId = 263 }, { m_effectId = 292 },
				{ m_effectId = 8 },
				{ m_effectId = 9999 },
			},
			m_cImmunitiesSpell = {
				{ m_res = resRef("SPMAG02") }, { m_res = resRef("SPFIREG") }, { m_res = resRef("SPFIREG") },
			},
			m_cImmunitiesWeapon = {
				{ m_itemFlags = 0, m_itemFlagMask = 0x40, m_attributes = 0 },
				{ m_itemFlags = 0, m_itemFlagMask = 0, m_attributes = 2 },
			},
			m_cImmunitiesSpellLevel = { m_levels = { get = function(self, i) return levels[i] or 0 end } },
		}
	end

	function env.makeActor(id, nameSr)
		local obj = {
			_isSprite = true,
			m_id = id,
			m_baseStats = { m_hitPoints = 120, m_name = nameSr, m_apparentName = 0, m_xpValue = 45000 },
			m_typeAI = { m_Race = 1, m_Class = 2, m_Alignment = 34, m_EnemyAlly = 255 },
			m_equipedEffectList = {},
			m_timedEffectList = {},
			m_pos = { x = 600, y = 400 },
			_stats = env.makeStats(),
		}
		env.objects[id] = obj
		env.alive[id] = true
		return obj
	end

	function env.pressV()
		for i = 1, #env.keyListeners do
			env.keyListeners[i](118, false)
		end
	end

	function env.countActive()
		local n = 0
		for i = 1, 8 do if GSINSP.slots[i] and GSINSP.slots[i].active then n = n + 1 end end
		return n
	end

	loadFile(luaDir .. "M_GSINZH.lua")
	loadFile(luaDir .. "M_GSINEN.lua")
	loadFile(luaDir .. "M_GSINSP.lua")
	return env
end

local failures = 0
local passed = 0
local function check(cond, msg)
	if cond then
		passed = passed + 1
	else
		failures = failures + 1
		print("FAIL: " .. tostring(msg))
	end
end

local env = freshEnv()
check(GSINSP._installed == true, "module installs itself when EEex key API exists")
check(#env.keyListeners == 1, "exactly one key listener registered")
env.mainLoaded[1]()
check(env.loadedMenus["GSINSP"] == 1, "menu file loaded on MainFileLoaded callback")

-- i18n
check(GSINSP.T("win.close") == "关闭", "zh_CN close label")
env.lang = "en_US"
check(GSINSP.T("win.close") == "Close", "en_US close label")
env.lang = "fr_FR"
check(GSINSP.T("win.close") == "Close", "unknown language falls back to English")
env.lang = "zh_CN"
check(GSINSP_LAYOUT and GSINSP_LAYOUT.w == 360 and GSINSP_LAYOUT.h == 440 and GSINSP_LAYOUT.slots == 8, "layout globals injected")

-- Generated .menu structure checks
local mf = assert(io.open(menuPath, "rb"))
local menuText = mf:read("*a")
mf:close()
for i = 1, 8 do
	check(menuText:find('name "GSINSP' .. i .. '"', 1, true) ~= nil, "menu slot " .. i .. " exists")
	check(menuText:find('actionDrag "gsInspDrag(' .. i .. ')"', 1, true) ~= nil, "drag handle slot " .. i)
	check(menuText:find('action "gsInspClose(' .. i .. ')"', 1, true) ~= nil, "close action slot " .. i)
	check(menuText:find('enabled "gsInspTick(' .. i .. ')"', 1, true) ~= nil, "tick binding slot " .. i)
	check(menuText:find('table "GSINSP_BUFF_ROWS_' .. i .. '"', 1, true) ~= nil, "buff list table slot " .. i)
	check(menuText:find('bam lua "gsInspBuffBam(' .. i .. ', rowNumber)"', 1, true) ~= nil, "buff icon binding slot " .. i)
	check(menuText:find('text lua "gsInspBuffText(' .. i .. ', rowNumber)"', 1, true) ~= nil, "buff text binding slot " .. i)
	check(menuText:find('text lua "gsInspId(' .. i .. ')"', 1, true) ~= nil, "title id binding slot " .. i)
end
check(menuText:find("size 360 440", 1, true) ~= nil, "fixed size in menu")
check(menuText:find("scrollbar 'GUISCRP'", 1, true) ~= nil, "scrollbar uses vanilla GUISCRP BAM")
check(menuText:find("rowheight 28", 1, true) ~= nil, "buff list row height")
check(menuText:find("area 10 142 320 288", 1, true) ~= nil, "body text area shrunk below buff list")

-- V key gating
local actorA = env.makeActor(101, 9001)
env.hover = actorA
env.inWorld = false
env.pressV()
check(env.countActive() == 0, "V ignored outside world screen")
env.inWorld = true
env.hover = nil
env.pressV()
check(env.countActive() == 0, "V ignored when nothing hovered")
env.hover = { _isSprite = false, m_id = 555 }
env.pressV()
check(env.countActive() == 0, "V ignored when hovered object is not a sprite")
env.hover = actorA
env.inspectorEnable = "0"
env.pressV()
check(env.countActive() == 0, "V ignored when gsInspector Enable=0")
env.inspectorEnable = "1"

-- Open window A
env.hover = actorA
env.pressV()
check(env.countActive() == 1 and env.stack[1] == "GSINSP1", "V opens GSINSP1 for hovered creature")
check(gsInspTitle(1) == "Alpha Demon", "name trimmed from strref text")
check(gsInspId(1) == "编号 101", "actor id shown on title row")
local bodyA = gsInspBody(1)
check(bodyA:find("编号", 1, true) == nil, "actor id removed from body basic line")
check(bodyA:find("120/130", 1, true) ~= nil and bodyA:find("18/50", 1, true) ~= nil, "HP and exceptional STR formatted")
check(bodyA:find("8/6/7/9/5", 1, true) ~= nil, "five saves formatted")
local _, holdCount = bodyA:gsub("定身", "")
check(holdCount == 1, "Hold 175/185 deduplicated by localized label")
local _, bsCount = bodyA:gsub("背刺", "")
check(bsCount >= 1 and not bodyA:find("OP#263", 1, true), "Backstab mapped (label count checked below)")
-- 背刺 also appears in 特性 trait.backstab_imm, so expect exactly 2 occurrences (trait + immunity entry)
check(bsCount == 2, "Backstab appears once in traits and once in effect immunities, deduped from 263/292")
check(bodyA:find("颜色", 1, true) == nil and bodyA:find("Colour", 1, true) == nil, "cosmetic opcode 8 skipped")
check(bodyA:find("OP#9999", 1, true) ~= nil, "unmapped opcode falls back to OP#id")
check(bodyA:find("+3", 1, true) ~= nil, "weapon enhancement requirement computed (attr 2 + 1)")
check(bodyA:find("4", 1, true) ~= nil and bodyA:find("Fire Shield", 1, true) and bodyA:find("Magic Shield", 1, true), "spell level and spell names in body")
local spellsLine = bodyA:match("【法术免疫】\n([^\n]+)")
check(spellsLine == "Fire Shield, Magic Shield", "spell immunities deduplicated and sorted")

-- D: class/kit/race/alignment/XP, APR and THAC0 formulas
check(bodyA:find("职业 战士", 1, true) ~= nil, "default single fighter class label in zh_CN")
check(bodyA:find("种族 HumanRace", 1, true) ~= nil and bodyA:find("阵营 绝对中立", 1, true) ~= nil, "race from racetext 2DA and alignment 34 localized")
check(bodyA:find("经验 45000", 1, true) ~= nil, "kill XP m_xpValue shown")

actorA._stats.m_nTHAC0 = 10
actorA._stats.m_nHitBonus = 2
actorA._stats.m_THAC0BonusRight = 1
check(GSINSP.buildBody(actorA.m_id):find("THAC0 7", 1, true) ~= nil, "THAC0 subtracts HitBonus and THAC0BonusRight")

actorA._stats.m_nNumberOfAttacks = 8
check(GSINSP.buildBody(actorA.m_id):find("攻击次数 5/2", 1, true) ~= nil, "APR key 8 formats as 5/2")

actorA._stats.m_nNumberOfAttacks = 7
actorA._stats.m_generalState = 32768
actorA._stats.m_bImprovedHaste = 0
actorA.m_equipedEffectList = {}
check(GSINSP.buildBody(actorA.m_id):match("攻击次数 ([^\n]+)") == "3", "normal haste doubles 3/2 to integer 3")

actorA._stats.m_nNumberOfAttacks = 2
check(GSINSP.buildBody(actorA.m_id):match("攻击次数 ([^\n]+)") == "4", "normal haste doubles integer key 2 to 4")

actorA._stats.m_nNumberOfAttacks = 7
actorA.m_equipedEffectList = { { m_effectId = 1, m_dWFlags = 3 } }
check(GSINSP.buildBody(actorA.m_id):match("攻击次数 ([^\n]+)") == "3/2", "opcode 1 type 3 in equipped list suppresses haste doubling")

actorA.m_equipedEffectList = {}
actorA._stats.m_bImprovedHaste = 1
check(GSINSP.buildBody(actorA.m_id):match("攻击次数 ([^\n]+)") == "3/2", "improved haste stat suppresses haste doubling")

actorA._stats.m_bImprovedHaste = 1
actorA._stats.m_generalState = 0
actorA._stats.m_nNumberOfAttacks = 2
actorA._stats.m_nTHAC0 = 3
actorA._stats.m_nHitBonus = 0
actorA._stats.m_THAC0BonusRight = 0

actorA._stats.m_nKit = 16385
check(GSINSP.buildBody(actorA.m_id):find("职业 BerserkerKit", 1, true) ~= nil, "kit name resolved from KITLIST KITIDS hex string and MIXED strref")

actorA.m_typeAI.m_Class = 8
actorA._stats.m_nKit = 16424
actorA._stats.m_nLevel1 = 7
actorA._stats.m_nLevel2 = 12
actorA._stats.m_nLevel3 = 1
local dualBody = GSINSP.buildBody(actorA.m_id)
check(dualBody:find("职业 战士/OtyrClericKit", 1, true) ~= nil, "multiclass replaces kit component class with kit name (baseClass from KITLIST CLASS column)")
check(dualBody:find("等级 7/12", 1, true) ~= nil and dualBody:find("7/12/1", 1, true) == nil, "dual-class ignores filler level3 slot")

actorA.m_typeAI.m_Class = 101
actorA.m_typeAI.m_Race = 105
actorA.m_typeAI.m_Alignment = 17
actorA._stats.m_nKit = 0
actorA._stats.m_nLevel1 = 20
actorA._stats.m_nLevel2 = 0
local monBody = GSINSP.buildBody(actorA.m_id)
check(monBody:find("职业 BEHOLDER", 1, true) ~= nil and monBody:find("种族 SPIDER", 1, true) ~= nil, "non-player class/race fall back to IDS symbols")

env.lang = "en_US"
local enBody = GSINSP.buildBody(actorA.m_id)
check(enBody:find("Class BEHOLDER", 1, true) ~= nil and enBody:find("Alignment Lawful Good", 1, true) ~= nil, "en_US class/alignment labels")

actorA.m_typeAI.m_Class = 2
actorA._stats.m_sClassStringOverrideLower = 9002
check(GSINSP.buildBody(actorA.m_id):find("Class Beta Mage", 1, true) ~= nil, "class string override strref respected")
actorA._stats.m_sClassStringOverrideLower = 0
env.lang = "zh_CN"

-- Restore actor A class/race defaults for subsequent slot tests
actorA.m_typeAI.m_Class = 2
actorA.m_typeAI.m_Race = 1
actorA.m_typeAI.m_Alignment = 34
actorA._stats.m_nLevel1 = 15
actorA._stats.m_nLevel2 = 0

-- Spell name cache: after 500 ms refresh Demand is not called again
check(env.demandCalls["SPFIREG"] == 1, "SPL demanded once on open")
env.clock = env.clock + 600
gsInspTick(1)
check(env.demandCalls["SPFIREG"] == 1, "SPL name cache hit on refresh")

-- Duplicate press brings existing window to front without opening a second one
env.pressV()
check(env.countActive() == 1 and env.stack[1] == "GSINSP1" and #env.stack == 1, "re-press V does not duplicate window")

-- Throttled refresh
actorA._stats.m_nArmorClass = -7
env.clock = env.clock + 100
gsInspTick(1)
check(gsInspBody(1) == bodyA, "body not rebuilt before 0.5s interval")
env.clock = env.clock + 450
gsInspTick(1)
check(gsInspBody(1):find("-7", 1, true) ~= nil, "body refreshed after 0.5s interval")

-- Open second window for actor B and drag slot 1
local actorB = env.makeActor(102, 9002)
env.hover = actorB
env.pressV()
check(env.countActive() == 2 and #env.stack == 2, "second creature opens second window GSINSP2")
GSINSP.slots[1].x, GSINSP.slots[1].y = 100, 100
local x1, y1 = GSINSP.slots[1].x, GSINSP.slots[1].y
motionX, motionY = 30, -20
gsInspDrag(1)
check(GSINSP.slots[1].x == x1 + 30 and GSINSP.slots[1].y == y1 - 20, "handle drag moves slot 1 by motionX/motionY")
check(env.offsets["GSINSP1"].x == GSINSP.slots[1].x and env.offsets["GSINSP1"].y == GSINSP.slots[1].y, "Infinity_SetOffset applied on drag")
motionX, motionY = -99999, 99999
gsInspDrag(1)
check(GSINSP.slots[1].x == 0 and GSINSP.slots[1].y == 800 - 440, "drag clamped to screen bounds")
motionX, motionY = 0, 0

-- Auto-close on target death (passes allowDead = false to engine helper)
GSINSP.slots[1].lastRefresh = -1000
env.alive[101] = false
gsInspTick(1)
check(GSINSP.slots[1].active == false and env.lastAllowDead == false, "dead target auto-closes with alive-only check")
check(env.slots == nil and env.stack[1] == "GSINSP2" and #env.stack == 1, "only target window popped; other window stays")

-- Auto-close on target leaving area
env.areaRes = "AR0400"
GSINSP.slots[2].lastRefresh = -1000
gsInspTick(2)
check(GSINSP.slots[2].active == false and #env.stack == 0, "leaving area auto-closes window")
env.areaRes = "AR0300"
env.alive[101] = true

-- Slot pool limit = 8 and message on overflow
for id = 201, 207 do
	env.hover = env.makeActor(id, 9002)
	env.pressV()
end
check(env.countActive() == 7, "7 windows currently open")
env.hover = env.makeActor(208, 9002)
env.pressV()
check(env.countActive() == 8, "8th window fills pool without limit message")
env.hover = env.makeActor(209, 9002)
env.pressV()
env.pressV() -- second press within 1.5s cooldown should not spam display string
check(env.countActive() == 8, "window pool capped at 8")
check(#env.displayed == 1, "limit message emitted once per cooldown window")

-- Load game / exit to main menu: Destroyed clears Lua state, tick on main menu pops orphaned menus, Initialized sweeps stale menus
for i = 1, #env.gsDestroyed do env.gsDestroyed[i]() end
check(env.countActive() == 0 and next(GSINSP.slotByActor) == nil, "Destroyed listener clears all slot state")
env.inWorld = false
for i = 1, 8 do gsInspTick(i) end
check(#env.stack == 0 and next(GSINSP.orphanedMenus) == nil, "orphaned inspector menus popped on main-menu tick")
env.inWorld = true
-- Simulate engine leaving menus on the stack (stale leftovers)
for i = 1, 8 do env.stack[#env.stack + 1] = "GSINSP" .. i end
for i = 1, #env.gsInitialized do env.gsInitialized[i]() end
check(#env.stack == 0, "Initialized listener pops all leftover inspector menus from engine stack")

-- UI reload (F5) keeps active windows open and re-loads menu file
env.hover = actorA
env.pressV()
local beforeLoad = env.loadedMenus["GSINSP"] or 0
for i = 1, #env.afterReload do env.afterReload[i]() end
check(env.loadedMenus["GSINSP"] == beforeLoad + 1 and #env.stack == 1 and env.stack[1] == "GSINSP1", "F5 reload re-loads menu and re-pushes active windows")

-- B2: buff list rows + remaining time
do
	-- Fresh world for buff / E1 tests.
	for i = 1, #env.gsDestroyed do env.gsDestroyed[i]() end
	env.setGameTime(1000)
	local now = 1000
	local actorC = env.makeActor(301, 9001)
	actorC.m_timedEffectList = {
		{ m_effectId = 1, m_sourceType = 1, m_sourceRes = resRef("SPHASTE"), m_durationType = 4096, m_duration = now + 45 * 15, m_casterLevel = 10 },
		{ m_effectId = 1, m_sourceType = 1, m_sourceRes = resRef("SPHASTE"), m_durationType = 4096, m_duration = now + 90 * 15, m_casterLevel = 10 },
		{ m_effectId = 1, m_sourceType = 1, m_sourceRes = resRef("SPSTONE"), m_durationType = 1, m_duration = 0, m_casterLevel = 10 },
		{ m_effectId = 1, m_sourceType = 1, m_sourceRes = resRef("SPHIDE"), m_durationType = 9, m_duration = 0, m_casterLevel = 10 },
		{ m_effectId = 1, m_sourceType = 1, m_sourceRes = resRef("CDHLYSY2"), m_durationType = 4096, m_duration = now + 120 * 15, m_casterLevel = 1 },
		{ m_effectId = 1, m_sourceType = 1, m_sourceRes = resRef("SPBLESS"), m_durationType = 4096, m_duration = now + 30 * 15, m_casterLevel = 5 },
		{ m_effectId = 1, m_sourceType = 2, m_sourceRes = resRef("POTION01"), m_durationType = 4096, m_duration = now + 30 * 15 },
		{ m_effectId = 1, m_sourceType = 2, m_sourceRes = resRef("SWORD01"), m_durationType = 4096, m_duration = now + 30 * 15 },
		{ m_effectId = 142, m_sourceType = 0, m_sourceRes = resRef(""), m_durationType = 4096, m_duration = now + 60 * 15, m_dWFlags = 6 },
	}
	env.hover = actorC
	env.pressV()
	check(env.countActive() == 1 and env.stack[#env.stack] == "GSINSP1", "fresh V opens slot 1 again")
	local rows = rawget(_G, "GSINSP_BUFF_ROWS_1")
	check(type(rows) == "table" and #rows == 5, "buff rows: dup merged, hidden/radar/item-skip filtered (got " .. tostring(rows and #rows) .. ")")
	if type(rows) == "table" then
		check(rows[1].text == "POTION01 PotionOfHeal 30秒" and rows[1].bam == "IPOTI", "potion source shows resref + item name and icon")
		check(rows[2].text == "SPBLESS BlessSpell 30秒", "timed buff sorted ascending: SPBLESS BlessSpell 30秒 (got " .. tostring(rows[2] and rows[2].text) .. ")")
		check(rows[3].text == "Poisoned 1分" and rows[3].bam == "STATES" and rows[3].seq == 71, "status opcode 142 uses STATDESC name + STATES sequence 65+icon")
		check(rows[4].text == "SPHASTE HasteSpell 1分30秒" and rows[4].bam == "SPHASTI", "duplicate buff keeps longest remaining time")
		check(rows[5].text == "SPSTONE StoneskinSpell ∞" and rows[5].bam == "SPSTONI", "permanent buff sorted last with infinity")
	end
	check(gsInspBuffHeader(1) == "当前状态 (5)", "buff header shows count (got " .. tostring(gsInspBuffHeader(1)) .. ")")
	check(gsInspBuffBam(1, 1) == "IPOTI", "gsInspBuffBam returns row bam")
	check(gsInspBuffBam(1, 99) == "" and gsInspBuffText(1, 99) == "" and gsInspBuffSeq(1, 99) == 0, "out-of-range buff accessors return safe defaults")
	check(gsInspBuffEnabled(1) == true, "buff list stays enabled")

	-- remaining time counts down after the next 0.5s refresh; expired entries drop out
	env.setGameTime(now + 45 * 15)
	env.clock = env.clock + 600
	gsInspTick(1)
	rows = rawget(_G, "GSINSP_BUFF_ROWS_1")
	check(rows and #rows == 3 and rows[1].text == "Poisoned 15秒" and rows[2].text == "SPHASTE HasteSpell 45秒"
		and rows[3].text == "SPSTONE StoneskinSpell ∞", "remaining time recalculated and expired buffs dropped (got "
		.. tostring(rows and rows[2] and rows[2].text) .. ")")
	-- all timed buffs expired: only the permanent one remains
	env.setGameTime(now + 100 * 15)
	env.clock = env.clock + 600
	gsInspTick(1)
	rows = rawget(_G, "GSINSP_BUFF_ROWS_1")
	check(rows and #rows == 1 and rows[1].text == "SPSTONE StoneskinSpell ∞", "permanent buff survives after timed buffs expire (got "
		.. tostring(rows and #rows) .. ")")

	-- invalid tlk name is ignored: resref only
	local badAbility = { quickSlotIcon = resRef("SPBADI") }
	env.splDb["SPBAD"] = { genericName = 9010,
		getAbilityForLevel = function() return badAbility end,
		getAbility = function() return badAbility end }
	env.strrefs[9010] = "Invalid: 9010"
	local actorBad = env.makeActor(303, 9002)
	actorBad.m_timedEffectList = {
		{ m_effectId = 1, m_sourceType = 1, m_sourceRes = resRef("SPBAD"), m_durationType = 4096, m_duration = now + 30 * 15, m_casterLevel = 10 },
	}
	local badRows = GSINSP.buildBuffs(actorBad.m_id, now)
	check(type(badRows) == "table" and #badRows == 1 and badRows[1].text == "SPBAD 30秒",
		"invalid tlk name ignored, resref only (got " .. tostring(badRows and badRows[1] and badRows[1].text) .. ")")

	-- closing clears the global table used by the list widget
	gsInspClose(1)
	check(type(rawget(_G, "GSINSP_BUFF_ROWS_1")) == "table" and #rawget(_G, "GSINSP_BUFF_ROWS_1") == 0, "closing slot clears buff rows table")
	check(gsInspBuffHeader(1) == "" or gsInspBuffHeader(1) == "当前状态：无", "closing slot clears buff header")
end

-- E1: AC modifiers, PFMW type, on-hit effects, proficiencies, opcode catalog
do
	local actorE = env.makeActor(302, 9002)
	actorE._stats.m_nACCrushingMod = -2
	actorE._stats.m_nACPiercingMod = 1
	actorE._stats.m_nProficiencyLongSword = 2
	actorE._stats.m_nProficiencyKatana = 2
	actorE._stats.m_nExtraProficiency2 = 1
	actorE._stats.m_cExtraMeleeEffects = { { m_res = resRef("GSEFF_POIS") } }
	actorE._stats.m_cExtraRangedEffects = { { m_res = resRef("GSEFF_SIL") } }
	env.setGameTime(5000)
	actorE.m_timedEffectList = {
		{ m_effectId = 120, m_sourceType = 1, m_sourceRes = resRef(""), m_durationType = 4096, m_duration = 5000 + 60 * 15, m_dWFlags = 1 },
	}
	local body = GSINSP.buildBody(actorE.m_id)
	check(body:find("【物理 AC 修正（负值更难被命中）】", 1, true) ~= nil, "AC modifier section shown when nonzero")
	check(body:find("粉碎 -2", 1, true) ~= nil and body:find("穿刺 +1", 1, true) ~= nil, "AC modifier signed values")
	check(body:find("防魔法武器", 1, true) ~= nil, "opcode 120 param2=1 shown as magic weapon immunity")
	check(body:find("近战命中 中毒", 1, true) ~= nil, "melee on-hit EFF opcode mapped to localized opcode name")
	check(body:find("远程命中 沉默", 1, true) ~= nil, "ranged on-hit EFF opcode mapped to localized opcode name")
	check(body:find("【武器熟练】", 1, true) ~= nil and body:find("长剑 2", 1, true) ~= nil
		and body:find("武士刀 2", 1, true) ~= nil and body:find("额外熟练 2 1", 1, true) ~= nil, "proficiency section lists nonzero fields")
	-- zero-value AC modifiers hide the whole section
	actorE._stats.m_nACCrushingMod = 0
	actorE._stats.m_nACPiercingMod = 0
	local body2 = GSINSP.buildBody(actorE.m_id)
	check(body2:find("【物理 AC 修正", 1, true) == nil, "AC modifier section hidden when all zero")

	-- opcode catalog coverage
	check(GSINSP.T("op.54") == "THAC0调整", "zh opcode name comes from opcodes.tsv")
	check(GSINSP.T("op.2") == "Cure Sleep", "zh '-' falls back to English name")
	env.lang = "en_US"
	check(GSINSP.T("op.2") == "Cure Sleep" and GSINSP.T("op.54") == "THAC0", "en_US uses English opcode names")
	env.lang = "zh_CN"
end

print(string.format("gsinsp offline tests: %d passed, %d failed", passed, failures))
if failures > 0 then os.exit(1) end
