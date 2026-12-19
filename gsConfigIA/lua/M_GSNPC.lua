-- gsConfigIA c_npcs: 入队一次性 XP 精确同步（有 EEex 时使用）
--
-- 由 NPC override 脚本的一次性块调用：
--   EEex_LuaAction("GS_NPC_JOIN()")
-- 此时 EEex_LuaAction_Object 是刚入队的 NPC。
-- 目标：把 NPC 的 XP 设为主角当前 XP（"尽量同步"），随后由玩家手动升级。
-- 无 EEex、或读取/排队失败时：把 BD_JOINXP 置回 0，让原版档位块下一 tick 接管。
-- 顶层保持纯 Lua（不调用引擎函数）。

local function GS_NPC_JoinFallback(sp)
	if not sp then return end
	pcall(EEex_Action_QueueResponseStringOnAIBase,
		'SetGlobal("BD_JOINXP","Locals",0)', sp)
end

-- xp_deduct：转职 NPC 的第一职业升级门槛 XP（安装期从 xplevel.2da 读出后写进入队块）。
-- 转职只有一份 XP，第二职业要按「主角 XP - 第一职业已占用的 XP」对齐，不能直接拿主角 XP，
-- 否则第一职业等级等于白嫖。普通 NPC 传 0 或不传。
function GS_NPC_JOIN(xp_deduct)
	local sp = EEex_LuaAction_Object
	if not sp then return end
	local deduct = tonumber(xp_deduct) or 0
	if deduct < 0 then deduct = 0 end

	local okAll, err = pcall(function()
		local pc = EEex_Sprite_GetInPortrait(0)
		if not pc then
			GS_NPC_JoinFallback(sp)
			return
		end

		-- 主角 XP：优先 STATS.IDS 44（XP）；再兜底 CDerivedStats.m_nXP
		local xp
		local ok1, v1 = pcall(EEex_Sprite_GetStat, pc, 44)
		if ok1 and type(v1) == 'number' and v1 >= 0 then
			xp = v1
		end
		if not xp then
			local ok2, v2 = pcall(function() return pc:getActiveStats().m_nXP end)
			if ok2 and type(v2) == 'number' and v2 >= 0 then
				xp = v2
			end
		end

		if not xp then
			GS_NPC_JoinFallback(sp)
			return
		end

		xp = xp - deduct
		if xp < 0 then xp = 0 end

		-- ChangeStat 按原版 BD_JOINXP 的方式排队执行；SetInterrupt 防止被当前动作打断
		local cmd = string.format(
			'SetInterrupt(FALSE)\nChangeStat(Myself,XP,%d,SET)\nSetInterrupt(TRUE)', xp)
		EEex_Action_QueueResponseStringOnAIBase(cmd, sp)
	end)

	if not okAll then
		-- pcall 内部出错（没有向上抛），但若 pcall 本身/桥接失败则兜底
		GS_NPC_JoinFallback(sp)
	end
end
