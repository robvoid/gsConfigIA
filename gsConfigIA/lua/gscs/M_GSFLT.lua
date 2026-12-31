--[[
M_GSFLT.lua —— gsCombatStats 伤害飘字（gsConfigIA 本地追加；数据来自 M_GSCS.lua 的伤害钩子）

我方（队员 / 队员召唤物）打到敌方目标时，在目标头顶飘出本次伤害数字：
  * 颜色按伤害类型，与引擎信息记录里的伤害颜色一致（IESDP opcode 12 注记）；
  * 字号与飘距随伤害绝对值变化（对数 / 平方根，参数在 Baldur.lua [gsCombatStats] 可调）；
  * 数字逐帧上飘，生命周期末用文字颜色高字节 alpha 淡出；
  * 暴击在数字后加 "!"（EEex_Sprite_AddAlterBaseWeaponDamageListener 给基础武器伤害
    effect 的 m_effectAmount5 打标记，M_GSCS 在入口记录、出口随事件传回）。

加载：引擎自动加载 override 里的 M_*.lua；菜单 gsflt.menu 在 UI 载入回调里交给
EEex_Menu_LoadFile。本文件顶层只放纯 Lua / 表与函数定义，引擎调用都在回调或菜单求值时。
]]

if EEex_Active == false then return end

GSFLT = GSFLT or {}
local M = GSFLT

M.POOL = M.POOL or 24
M.CRIT_MARK = 0x474D4743
M.RADAR_CRIT_MARK = 0x52435254

-- 默认配置（Baldur.lua 的 [gsCombatStats] 同名键可覆盖；改完重启游戏或控制台 GSFLT.Reload()）
local DEFAULTS = {
	FloatDamage = 1,
	FloatHeal = 1,
	FloatMinPoint = 12,
	FloatBasePoint = 12,
	FloatPointPerDoubling = 1,
	FloatMaxPoint = 19,
	FloatLifetimeMs = 900,
	FloatBaseRise = 36,
	FloatRisePerSqrt = 4,
	FloatMaxRise = 130,
	FloatLaneOffset = 14,
	FloatRandomOffset = 24,
	FloatHeadExtra = 25,
}

local function iniNum(key, def)
	local v = nil
	if type(Infinity_GetINIValue) == "function" then
		local ok, r = pcall(Infinity_GetINIValue, "gsCombatStats", key, def)
		if ok and type(r) == "number" then v = r end
	end
	if v == nil and type(Infinity_GetINIString) == "function" then
		local ok, r = pcall(Infinity_GetINIString, "gsCombatStats", key, "")
		if ok then
			local n = tonumber(r)
			if n then v = n end
		end
	end
	if v == nil then v = def end
	return v
end

function M.LoadConfig()
	local c = {}
	c.damage = iniNum("FloatDamage", DEFAULTS.FloatDamage) ~= 0
	c.heal = iniNum("FloatHeal", DEFAULTS.FloatHeal) ~= 0
	c.minPoint = math.max(6, iniNum("FloatMinPoint", DEFAULTS.FloatMinPoint))
	c.basePoint = iniNum("FloatBasePoint", DEFAULTS.FloatBasePoint)
	c.perDouble = iniNum("FloatPointPerDoubling", DEFAULTS.FloatPointPerDoubling)
	c.maxPoint = math.max(c.minPoint, iniNum("FloatMaxPoint", DEFAULTS.FloatMaxPoint))
	c.lifeMs = math.max(100, iniNum("FloatLifetimeMs", DEFAULTS.FloatLifetimeMs))
	c.baseRise = iniNum("FloatBaseRise", DEFAULTS.FloatBaseRise)
	c.risePerSqrt = iniNum("FloatRisePerSqrt", DEFAULTS.FloatRisePerSqrt)
	c.maxRise = math.max(0, iniNum("FloatMaxRise", DEFAULTS.FloatMaxRise))
	c.laneOffset = math.max(0, iniNum("FloatLaneOffset", DEFAULTS.FloatLaneOffset))
	c.randOffset = math.max(0, iniNum("FloatRandomOffset", DEFAULTS.FloatRandomOffset))
	c.headExtra = iniNum("FloatHeadExtra", DEFAULTS.FloatHeadExtra)
	M.cfg = c
	return c
end

function M.Reload()
	M.LoadConfig()
	return M.cfg
end

M.cfg = M.cfg or M.LoadConfig()

-- ---------------------------------------------------------------------------
-- 数值口径：字号 / 飘距 / 颜色
-- ---------------------------------------------------------------------------

function M.PointForDamage(dmg, cfg)
	cfg = cfg or M.cfg
	local a = math.abs(tonumber(dmg) or 0)
	if a < 1 then a = 1 end
	local p = cfg.basePoint + cfg.perDouble * math.log(a) / math.log(2)
	if p < cfg.minPoint then p = cfg.minPoint end
	if p > cfg.maxPoint then p = cfg.maxPoint end
	return p
end

function M.RiseForDamage(dmg, cfg)
	cfg = cfg or M.cfg
	local a = math.abs(tonumber(dmg) or 0)
	local r = cfg.baseRise + cfg.risePerSqrt * math.sqrt(a)
	if r > cfg.maxRise then r = cfg.maxRise end
	if r < 0 then r = 0 end
	return r
end

-- 引擎 ui.menu `text color lua` 的取色格式：0xAABBGGRR（低 3 字节同 IESDP）。
-- 实测（2026-12-31 调试菜单截图）：高字节置 0x80 以上文字会不可见，必须保持 0x00（不透明）；
-- 淡出改用标签的 `opacity lua`（0..255）。
local COLORS = {
	PHYS = 0x00bed7d7,
	POISON = 0x0076e4c7,
	FIRE = 0x00002a9c,
	COLD = 0x00ffbf00,
	ELEC = 0x00fff97d,
	ACID = 0x0019bba8,
	MAGIC = 0x0000d7ff,
	HEAL = 0x001acc1a, -- #1ACC1A（RGB 26,204,26）：oUF_FloatingCombatFeedback 的 HEAL 色
}

-- 与引擎信息记录一致：typeBits 是 m_dWFlags 的高 16 位（火=8、魔法火=512 …）
function M.ColorForType(tb)
	tb = tonumber(tb) or 0
	if tb == 0 then return COLORS.PHYS end
	local function has(b) return tb % (b * 2) >= b end
	if has(8) or has(512) then return COLORS.FIRE end
	if has(2) or has(1024) then return COLORS.COLD end
	if has(4) then return COLORS.ELEC end
	if has(1) then return COLORS.ACID end
	if has(64) then return COLORS.MAGIC end
	if has(32) then return COLORS.POISON end
	return COLORS.PHYS -- crushing(0) / piercing(16) / missile(128) / slashing(256) / stunning(2048) / 未知
end

-- ---------------------------------------------------------------------------
-- 状态：文字池 + 队列
-- ---------------------------------------------------------------------------

local N = M.POOL
M.slots = M.slots or {}
for i = 1, N do
	local s = M.slots[i]
	if not s then
		s = {}
		M.slots[i] = s
	end
	if s.active == nil then s.active = false end
	if s.visible == nil then s.visible = false end
end
M.queue = M.queue or {}
M.nextLane = M.nextLane or 1

function M.ClearState()
	M.queue = {}
	for i = 1, N do
		local s = M.slots[i]
		if s then
			s.active = false
			s.visible = false
			s.text = ""
			s.renderText = ""
			s.renderOpacity = 0
		end
	end
end

-- 菜单表达式入口（由 gsflt.menu 每帧调用）
function gsFlt_Visible(i)
	local s = M.slots[i]
	return s ~= nil and s.visible == true
end

function gsFlt_Text(i)
	local s = M.slots[i]
	return (s and s.renderText) or ""
end

function gsFlt_Color(i)
	local s = M.slots[i]
	return (s and s.renderColor) or 0
end

function gsFlt_Opacity(i)
	local s = M.slots[i]
	return (s and s.renderOpacity) or 0
end

function gsFlt_Point(i)
	local s = M.slots[i]
	local p = s and s.renderPoint or (M.cfg and M.cfg.basePoint) or 12
	return math.floor(p + 0.5)
end

function gsFlt_Tick()
	local ok, r = pcall(M.Tick)
	if not ok then M.lastError = tostring(r) end
	return false
end

-- ---------------------------------------------------------------------------
-- 暴击标记：AlterBaseWeaponDamageListener
-- ---------------------------------------------------------------------------

function M.InstallCritListener()
	if M.critInstalled then return true end
	if type(EEex_Sprite_AddAlterBaseWeaponDamageListener) ~= "function" then return false end
	M.critInstalled = true
	EEex_Sprite_AddAlterBaseWeaponDamageListener(function(hit)
		if not hit or not hit.isCritical then return end
		local e = hit.effect
		if not e then return end
		local okId, id = pcall(function() return e.m_effectId end)
		if not okId or id ~= 12 then return end
		local ok5, v5 = pcall(function() return e.m_effectAmount5 end)
		if not ok5 or type(v5) ~= "number" or v5 == 0 then
			pcall(function() e.m_effectAmount5 = M.CRIT_MARK end)
		end
	end)
	return true
end

-- ---------------------------------------------------------------------------
-- 数据入口：M_GSCS.onDamageDone → gsCombatStats_AddDamageDisplayListener
-- ---------------------------------------------------------------------------

local function headAnchor(sprite, cfg)
	local okP, px, py = pcall(function() return sprite.m_pos.x, sprite.m_pos.y end)
	if not okP or type(px) ~= "number" or type(py) ~= "number" then return nil end
	local height = 0
	local okH, h = pcall(function() return sprite.m_animation.m_animation.m_nHeightOffset end)
	if okH and type(h) == "number" and h > 0 then height = h end
	return px, py - height - (cfg.headExtra or 0)
end

local function enqueue(sprite, amount, suffix, color, cfg)
	local wx, wy = headAnchor(sprite, cfg)
	if not wx then return end
	local tid = 0
	local okId, id = pcall(function() return sprite.m_id end)
	if okId and type(id) == "number" then tid = id end
	if #M.queue >= 64 then table.remove(M.queue, 1) end
	M.nextLane = -M.nextLane
	M.queue[#M.queue + 1] = {
		targetId = tid,
		wx = wx,
		wy = wy,
		text = string.format("%d", amount) .. suffix,
		color = color,
		point = M.PointForDamage(amount, cfg),
		rise = M.RiseForDamage(amount, cfg),
		lifeMs = cfg.lifeMs,
		lane = M.nextLane * (cfg.laneOffset or 0),
		jitter = (math.random() * 2 - 1) * (cfg.randOffset or 0),
	}
end

function M.OnDamage(ev)
	local cfg = M.cfg
	if not cfg or not cfg.damage then return end
	if not ev or not ev.fromParty or ev.toParty then return end
	local amount = tonumber(ev.amount) or 0
	if amount == 0 then return end
	if not ev.target then return end
	enqueue(ev.target, amount, ev.crit and "!" or "", M.ColorForType(ev.typeBits), cfg)
end

-- 治疗飘字：绿色；opcode 98（再生类每秒回复）先忽略
function M.OnHeal(ev)
	local cfg = M.cfg
	if not cfg or not cfg.heal then return end
	if not ev or not ev.target then return end
	if ev.effectId == 98 then return end
	local amount = tonumber(ev.amount) or 0
	if amount <= 0 then return end
	enqueue(ev.target, amount, "", COLORS.HEAL, cfg)
end

local function registerAsListener()
	if M.listenerRegistered then return end
	if type(gsCombatStats_AddDamageDisplayListener) ~= "function" then return end
	M.listenerRegistered = true
	gsCombatStats_AddDamageDisplayListener(M.OnDamage)
	if type(gsCombatStats_AddHealDisplayListener) == "function" then
		gsCombatStats_AddHealDisplayListener(M.OnHeal)
	end
end
registerAsListener()

-- ---------------------------------------------------------------------------
-- 每帧：取队列 → 分池 → 算位置 → Infinity_SetArea → 颜色淡出
-- ---------------------------------------------------------------------------

local function screenSize()
	if type(Infinity_GetScreenSize) == "function" then
		local ok, w, h = pcall(Infinity_GetScreenSize)
		if ok and type(w) == "number" and type(h) == "number" then return w, h end
	end
	return 1920, 1080
end

local function inWorldScreen()
	if worldScreen ~= nil and e ~= nil then
		local ok, r = pcall(function() return e:GetActiveEngine() == worldScreen end)
		if ok then return r == true end
	end
	return true
end

local function markAllHidden()
	for i = 1, N do
		local s = M.slots[i]
		if s then s.visible = false end
	end
end

function M.Tick()
	local cfg = M.cfg
	if not cfg or (not cfg.damage and not cfg.heal) then
		M.ClearState()
		return false
	end
	if type(Infinity_GetClockTicks) ~= "function" then return false end
	local okNow, now = pcall(Infinity_GetClockTicks)
	if not okNow or type(now) ~= "number" then return false end
	if not inWorldScreen() then
		markAllHidden()
		return false
	end

	-- 取出伤害事件队列
	if M.queue[1] then
		local q = M.queue
		M.queue = {}
		for qi = 1, #q do
			local spawn = q[qi]
			local pick, oldest, oldestStart
			for i = 1, N do
				local s = M.slots[i]
				if not s.active then
					pick = i
					break
				end
				if not oldestStart or s.start < oldestStart then
					oldest, oldestStart = i, s.start
				end
			end
			if not pick then pick = oldest or 1 end
			local s = M.slots[pick]
			s.active = true
			s.visible = false
			s.start = now
			s.lifeMs = spawn.lifeMs
			s.text = spawn.text
			s.color = spawn.color
			s.point = spawn.point
			s.rise = spawn.rise
			s.lane = spawn.lane
			s.jitter = spawn.jitter
			s.targetId = spawn.targetId
			s.wx = spawn.wx
			s.wy = spawn.wy
			s.renderText = spawn.text
			s.renderColor = spawn.color
			s.renderPoint = spawn.point
			s.renderOpacity = 255
		end
	end

	local sw, sh = screenSize()
	for i = 1, N do
		local s = M.slots[i]
		if s.active then
			local age = now - s.start
			if age < 0 then age = 0 end
			if age >= s.lifeMs then
				s.active = false
				s.visible = false
				s.text = ""
				s.renderText = ""
				s.renderOpacity = 0
			else
				local t = age / s.lifeMs
				if s.targetId and s.targetId > 0 and type(EEex_GameObject_Get) == "function" then
					local okS, sp = pcall(EEex_GameObject_Get, s.targetId)
					if okS and sp then
						local wx, wy = headAnchor(sp, cfg)
						if wx then s.wx, s.wy = wx, wy end
					end
				end
				local sx, sy
				if type(EEex_Menu_TranslateXYFromGame) == "function" then
					local okT, tx, ty = pcall(EEex_Menu_TranslateXYFromGame, s.wx, s.wy)
					if okT and type(tx) == "number" and type(ty) == "number" then sx, sy = tx, ty end
				end
				if sx then
					local ease = 1 - (1 - t) * (1 - t) -- easeOutQuad
					local x = sx + (s.lane or 0) + (s.jitter or 0)
					local y = sy - s.rise * ease
					local opacity = 255
					if t > 0.65 then
						local f = (t - 0.65) / 0.35
						if f > 1 then f = 1 end
						opacity = math.floor(255 * (1 - f) + 0.5)
						if opacity < 0 then opacity = 0 end
					end
					s.renderColor = s.color
					s.renderText = s.text
					s.renderPoint = s.point
					s.renderOpacity = opacity
					if sx < -220 or sx > sw + 220 or sy < -220 or sy > sh + 220 then
						s.visible = false
					else
						s.visible = true
						if type(Infinity_SetArea) == "function" then
							local W, H = 220, 80
							pcall(Infinity_SetArea, "GSFLT_L" .. tostring(i),
								math.floor(x - W / 2), math.floor(y - H / 2), W, H)
						end
					end
				else
					s.visible = false
				end
			end
		end
	end
	return false
end

-- ---------------------------------------------------------------------------
-- 菜单加载 / 字号监听 / 生命周期
-- ---------------------------------------------------------------------------

local function pushTick()
	if type(Infinity_IsMenuOnStack) ~= "function" or type(Infinity_PushMenu) ~= "function" then return end
	local ok, on = pcall(Infinity_IsMenuOnStack, "GSFLT_TICK")
	if not (ok and (on == true or on == 1)) then pcall(Infinity_PushMenu, "GSFLT_TICK") end
end

local function loadMenu()
	if type(EEex_Menu_LoadFile) == "function" then pcall(EEex_Menu_LoadFile, "GSFLT") end
end

local function registerItemListeners()
	if type(EEex_Menu_AddBeforeUIItemRenderListener) ~= "function" then return end
	for i = 1, N do
		local idx = i
		EEex_Menu_AddBeforeUIItemRenderListener("GSFLT_L" .. tostring(idx), function(item)
			if item and item.text then
				item.text.point = gsFlt_Point(idx)
			end
		end)
	end
end

function M.Install()
	if M.installed then return end
	M.installed = true
	registerAsListener()
	if type(EEex_Menu_AddAfterMainFileLoadedListener) == "function" then
		EEex_Menu_AddAfterMainFileLoadedListener(function()
			registerAsListener()
			M.LoadConfig()
			loadMenu()
			M.InstallCritListener()
			registerItemListeners()
		end)
	end
	if type(EEex_Menu_AddAfterMainFileReloadedListener) == "function" then
		EEex_Menu_AddAfterMainFileReloadedListener(function()
			loadMenu()
			registerItemListeners()
			pushTick()
		end)
	end
	if type(EEex_GameState_AddInitializedListener) == "function" then
		EEex_GameState_AddInitializedListener(function()
			M.LoadConfig()
			M.ClearState()
			registerItemListeners()
			pushTick()
		end)
	end
	if type(EEex_GameState_AddDestroyedListener) == "function" then
		-- 会话销毁回调里不碰 UI，只清内存
		EEex_GameState_AddDestroyedListener(function()
			M.ClearState()
		end)
	end
	if type(EEex_Sprite_AddLoadedListener) == "function" then
		EEex_Sprite_AddLoadedListener(function()
			pcall(pushTick)
		end)
	end
end

M.Install()
