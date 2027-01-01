-- Offline tests for M_GSRES.lua (resist-lowering report). Runs on Lua 5.2 and LuaJIT (5.1).
-- Console output is ASCII-only so both hosts print cleanly.

local source = debug.getinfo(1, "S").source or ""
local scriptPath = source:sub(1, 1) == "@" and source:sub(2) or source
scriptPath = scriptPath:gsub("\\", "/")
local dir = scriptPath:match("^(.*)/[^/]+$")
assert(dir, "cannot resolve script directory")
local luaDir = dir .. "/../../lua/"

local function loadFile(path)
	local fn, err = loadfile(path)
	assert(fn, "loadfile failed: " .. path .. " : " .. tostring(err))
	return fn()
end

-- 1) bare Lua (no EEex): safe top-level
loadFile(luaDir .. "M_GSRES.lua")
assert(type(gsConfigIA_ResistReport) == "table", "module table missing")
assert(gsConfigIA_ResistReport.registered == nil, "must not register without EEex")

gsConfigIA_ResistReport = nil

local env = {
	messages = {},
	mainLoaded = {},
	opListeners = {},
	destroyed = {},
	initialized = {},
	objects = {},
	strrefs = { [100] = "降低抗性", [101] = "虚弱目标", [102] = "末日迫近" },
}

local function resref(s)
	return { get = function() return s end }
end

_G.EEex_Active = true
_G.EEex_Menu_AddAfterMainFileLoadedListener = function(fn) env.mainLoaded[#env.mainLoaded + 1] = fn end
_G.EEex_Opcode_AddDeferredListsResolvedListener = function(fn) env.opListeners[#env.opListeners + 1] = fn end
_G.EEex_Opcode_AddListsResolvedListener = function(fn) error("should prefer deferred") end
_G.EEex_GameState_AddDestroyedListener = function(fn) env.destroyed[#env.destroyed + 1] = fn end
_G.EEex_GameState_AddInitializedListener = function(fn) env.initialized[#env.initialized + 1] = fn end
_G.EEex_Sprite_GetActiveStats = function(sprite) return sprite.ds end
_G.EEex_Sprite_GetPortraitIndex = function(sprite) return sprite.portrait or -1 end
_G.EEex_Sprite_GetName = function(sprite) return sprite.name or "?" end
_G.EEex_GameObject_Get = function(id) return env.objects[id] end
_G.EEex_Utility_IterateCPtrList = function(list, fn)
	if type(list) ~= "table" then return end
	for i = 1, #list do
		if fn(list[i]) == true then return end
	end
end
_G.EEex_Resource_Demand = function(res, kind)
	if kind == "SPL" and res == "SPWI514" then return { genericName = 100 } end
	if kind == "SPL" and res == "SPINI19" then return { genericName = 101 } end
	if kind == "SPL" and res == "Q6MCA3" then return { genericName = 102 } end
	return nil
end
_G.Infinity_FetchString = function(ref) return env.strrefs[ref] or "" end
_G.EEex_NewUD = function(kind)
	local o = {}
	function o:Construct(name, text)
		self.name = name
		self.text = text
	end
	return o
end
_G.EEex_RunWithStackManager = function(desc, fn)
	local text = desc[1].constructor.args[1]
	fn({ getUD = function() return text end })
end
_G.EngineGlobals = {
	g_pBaldurChitin = {
		m_cMessageHandler = {
			AddMessage = function(self, msg)
				env.messages[#env.messages + 1] = { name = msg.name, text = msg.text }
			end,
		},
	},
}
_G.CVidPalette = { RANGE_COLORS = { get = function() return 0 end } }

loadFile(luaDir .. "M_GSRES.lua")
local gsrr = gsConfigIA_ResistReport
assert(type(gsrr) == "table" and gsrr.registered == nil, "must not register at top-level")
assert(#env.mainLoaded == 1, "main file loaded listener not registered")
env.mainLoaded[1]()
assert(gsrr.registered == "deferred", "deferred lists-resolved listener not registered")
assert(#env.opListeners == 1, "opcode listener count")
assert(#env.destroyed == 1 and #env.initialized == 1, "state listeners not registered")

local function baseStats(magic, crushing)
	return {
		m_nResistFire = 50, m_nResistCold = 50, m_nResistElectricity = 50, m_nResistAcid = 50,
		m_nResistMagic = magic or 50, m_nMagicDamageResistance = 50, m_nResistPoison = 50,
		m_nResistSlashing = 50, m_nResistCrushing = crushing or 50, m_nResistPiercing = 50,
		m_nResistMissile = 50,
	}
end

local function mkSprite(id, name, portrait, stats)
	local sp = {
		m_id = id, m_sName = name, name = name, portrait = portrait,
		m_baseStats = { m_colors = { get = function() return 0 end } },
		ds = stats or baseStats(),
		m_timedEffectList = {},
		m_equipedEffectList = {},
	}
	env.objects[id] = sp
	return sp
end

local function mkEffect(op, p1, p2, res, srcId)
	return {
		m_effectId = op, m_effectAmount = p1, m_dWFlags = p2 or 0,
		m_sourceRes = resref(res or ""), m_sourceId = srcId or -1,
	}
end

local listener = env.opListeners[1]
local function fire(sprite)
	listener(sprite)
end
local function msgCount() return #env.messages end
local function lastMsg() return env.messages[#env.messages] end
local function hasText(text, needle)
	return type(text) == "string" and text:find(needle, 1, true) ~= nil
end

-- initial snapshot: no message
local caster = mkSprite(1, "Edwin", 0)
local enemy = mkSprite(2, "Enemy", -1)
fire(enemy)
assert(msgCount() == 0, "initial snapshot must not broadcast")
assert(gsrr._test.trackCount() == 1, "track count after initial snapshot")

-- whitelisted debuff by party caster on enemy
enemy.ds = baseStats(20, 50)
enemy.m_timedEffectList = { mkEffect(166, -30, 0, "SPWI514", 1) }
fire(enemy)
assert(msgCount() == 1, "expected one message for party caster debuff")
assert(lastMsg().name == "Edwin", "speaker should be party caster")
assert(hasText(lastMsg().text, "降低抗性"), "message should contain spell name")
assert(hasText(lastMsg().text, "Enemy"), "message should contain target name")
assert(hasText(lastMsg().text, "魔法抗性 20%"), "message should contain remaining magic resistance")
assert(not hasText(lastMsg().text, "火焰抗性"), "must only list decreased stat")

-- same stats again: no duplicate
fire(enemy)
assert(msgCount() == 1, "no duplicate broadcast when nothing changed")

-- non-whitelisted source: no broadcast
local enemy2 = mkSprite(3, "Enemy2", -1)
fire(enemy2)
enemy2.ds = baseStats(10, 50)
enemy2.m_timedEffectList = { mkEffect(166, -40, 0, "SPWIXYZ", 1) }
fire(enemy2)
assert(msgCount() == 1, "non-whitelisted source must not broadcast")

-- enemy caster debuffs party target: broadcast with target as speaker
local target = mkSprite(4, "Minsc", 1)
fire(target)
target.ds = baseStats(25, 50)
target.m_timedEffectList = { mkEffect(166, -25, 0, "SPWI514", 3) }
fire(target)
assert(msgCount() == 2, "party target debuffed by enemy should broadcast")
assert(lastMsg().name == "Minsc", "target party speaker")
assert(hasText(lastMsg().text, "受到 降低抗性"), "target message prefix")
assert(hasText(lastMsg().text, "魔法抗性 25%"), "target remaining resistance")

-- neither side in party: no broadcast
local npc = mkSprite(5, "NPC", -1)
fire(npc)
npc.ds = baseStats(30, 50)
npc.m_timedEffectList = { mkEffect(166, -20, 0, "SPWI514", 3) }
fire(npc)
assert(msgCount() == 2, "unrelated npc debuff must not broadcast")

-- multiple decreased stats in one spell -> one message listing all
local target2 = mkSprite(6, "Jaheira", 2)
fire(target2)
target2.ds = baseStats(50, 50)
target2.ds.m_nResistFire = 40
target2.ds.m_nResistCold = 41
target2.ds.m_nResistElectricity = 42
target2.ds.m_nResistAcid = 43
target2.ds.m_nResistMagic = 44
target2.ds.m_nMagicDamageResistance = 45
target2.ds.m_nResistSlashing = 46
target2.ds.m_nResistCrushing = 47
target2.ds.m_nResistPiercing = 48
target2.m_timedEffectList = {
	mkEffect(30, -10, 0, "SPINI19", 1), mkEffect(28, -10, 0, "SPINI19", 1),
	mkEffect(29, -10, 0, "SPINI19", 1), mkEffect(27, -10, 0, "SPINI19", 1),
	mkEffect(166, -10, 0, "SPINI19", 1), mkEffect(31, -10, 0, "SPINI19", 1),
	mkEffect(86, -10, 0, "SPINI19", 1), mkEffect(87, -10, 0, "SPINI19", 1),
	mkEffect(88, -10, 0, "SPINI19", 1),
}
fire(target2)
assert(msgCount() == 3, "multi-stat debuff should be one message")
assert(hasText(lastMsg().text, "虚弱目标"), "multi-stat spell name")
for _, nm in ipairs({ "火焰抗性 40%", "寒冷抗性 41%", "电击抗性 42%", "酸液抗性 43%", "魔法抗性 44%",
	"魔法伤害抗性 45%", "挥砍抗性 46%", "粉碎抗性 47%", "穿刺抗性 48%" }) do
	assert(hasText(lastMsg().text, nm), "missing part: " .. nm)
end

-- resistance increase: no broadcast
target2.ds = baseStats(50, 50)
target2.m_timedEffectList = {}
fire(target2)
assert(msgCount() == 3, "resistance increase must not broadcast")

-- q6mcd4.eff: empty sourceRes + crushing -2 special-case
local enemy3 = mkSprite(7, "Enemy3", -1)
fire(enemy3)
enemy3.ds = baseStats(50, 48)
enemy3.m_timedEffectList = { mkEffect(87, -2, 0, "", 1) }
fire(enemy3)
assert(msgCount() == 4, "empty-source q6mcd4.eff should broadcast")
assert(hasText(lastMsg().text, "粉碎抗性 48%"), "q6mcd4 crushing value")

-- destroyed clears cache; next callback is treated as first snapshot
env.destroyed[1]()
assert(gsrr._test.trackCount() == 0, "destroyed listener must clear track")
enemy3.ds = baseStats(50, 40)
fire(enemy3)
assert(msgCount() == 4, "first snapshot after clear must not broadcast")
assert(gsrr._test.trackCount() == 1, "track recreated after clear")

-- modifiers: set-to-0 / percent semantics
assert(gsrr._test.isLoweringEffect(166, -5, 0) == true, "negative incremental lowers")
assert(gsrr._test.isLoweringEffect(166, 5, 0) == false, "positive incremental does not lower")
assert(gsrr._test.isLoweringEffect(166, 0, 1) == true, "set to 0 lowers")
assert(gsrr._test.isLoweringEffect(166, 50, 1) == false, "set to 50 is not a decrease we count")
assert(gsrr._test.isLoweringEffect(166, 80, 2) == true, "percent below 100 lowers")
assert(gsrr._test.isLoweringEffect(27, -5, 0) == true, "acid opcode recognized")
assert(gsrr._test.isLoweringEffect(999, -5, 0) == false, "unknown opcode ignored")
assert(gsrr._test.whitelistHas("SPWI514") == true and gsrr._test.whitelistHas("Q6ZSS2B2") == true,
	"whitelist entries")
assert(gsrr._test.whitelistHas("C4MKF2A1") == true and gsrr._test.whitelistHas("C4MKF2E1") == true,
	"monk whitelist entries")

-- GsResistReport switch from Baldur.lua ([Game Options])
assert(gsrr._test.isEnabled() == true, "report enabled by default")
_G.Infinity_GetINIValue = function(sec, key, def)
	if sec == "Game Options" and key == "GsResistReport" then return 0 end
	return def
end
env.mainLoaded[1]()
assert(gsrr._test.isEnabled() == false, "GsResistReport=0 disables report")
local enemy4 = mkSprite(8, "Enemy4", -1)
enemy4.ds = baseStats(20, 50)
enemy4.m_timedEffectList = { mkEffect(166, -30, 0, "SPWI514", 1) }
fire(enemy4)
assert(msgCount() == 4, "disabled report must not broadcast")
_G.Infinity_GetINIValue = nil
env.mainLoaded[1]()
assert(gsrr._test.isEnabled() == true, "report re-enabled when key removed")

print("gsres offline tests: all passed")
