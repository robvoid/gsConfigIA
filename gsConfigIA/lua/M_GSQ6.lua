-- gsConfigIA u007: qin06xd / qin06qs 扣属性技能使用后播报当前剩余属性
--
-- 安装期由 u007_20261225_q6_stat_cost_message 给 12 个「最后一个扣属性子法术」
-- 末尾追加 EEex opcode 402（Invoke Lua），resource = Q6COST；参数：
--   parameter1（op402.m_effectAmount） = 属性码：1=智力 2=魅力 3=敏捷 4=体质
--   parameter2（op402.m_effectAmount2） = 该技能总消耗（本版只读属性，先留着备用）
-- 回调直接读当前生效属性（EEex_Sprite_GetActiveStats，效果列表处理中返回
-- m_tempStats），把「当前剩余 <属性> <数值>」播报到消息栏。先按「末尾 402 读到
-- 的是扣完之后的值」实现，等进游戏实测再决定是否改成预扣算法。
--
-- 顶层只放纯 Lua（不调用引擎函数）。

local GS_Q6_TEXT_COLOR = 0xBED7D7

local GS_Q6_ATTRS = {
	[1] = { field = "m_nINT", name = "智力" },
	[2] = { field = "m_nCHR", name = "魅力" },
	[3] = { field = "m_nDEX", name = "敏捷" },
	[4] = { field = "m_nCON", name = "体质" },
}

-- 走原版消息通道 CMessageDisplayText（m_name / m_text 是 CString，能放动态数字）。
-- 写法同 EternalForce M_C4EF.lua（抄自 bg-eeex-buffbot BfBotCor.lua）。
local function gsQ6SayNamed(sp, text)
	if not (EEex_NewUD and EEex_RunWithStackManager) then return false end
	if not (EngineGlobals and EngineGlobals.g_pBaldurChitin) then return false end
	local handler = EngineGlobals.g_pBaldurChitin.m_cMessageHandler
	if not handler then return false end
	local ok = pcall(function()
		local id = sp.m_id
		local nameColor = CVidPalette.RANGE_COLORS:get(sp.m_baseStats.m_colors:get(2))
		local msg = EEex_NewUD("CMessageDisplayText")
		EEex_RunWithStackManager({
			{ name = "text", struct = "CString", constructor = { args = { text } } },
		}, function(manager)
			msg:Construct(sp.m_sName, manager:getUD("text"),
				nameColor, GS_Q6_TEXT_COLOR, -1, id, id)
		end)
		msg.m_overHead = 0   -- 0 = 进消息栏
		handler:AddMessage(msg, false)
	end)
	return ok
end

local function gsQ6Display(sp, text)
	if gsQ6SayNamed(sp, text) then return end
	local name = "?"
	if EEex_Sprite_GetName then
		local ok, n = pcall(EEex_Sprite_GetName, sp)
		if ok and type(n) == "string" and n ~= "" then name = n end
	end
	if Infinity_DisplayString then
		pcall(Infinity_DisplayString, name .. "：" .. text)
	end
end

local function gsQ6DoCostMessage(op402, sprite)
	if not sprite then return end
	local attrCode = 0
	if op402 and op402.m_effectAmount ~= nil then
		attrCode = tonumber(op402.m_effectAmount) or 0
	end
	local def = GS_Q6_ATTRS[attrCode]
	if not def then return end
	local stats = EEex_Sprite_GetActiveStats(sprite)
	if not stats then return end
	local value = tonumber(stats[def.field])
	if value == nil then return end
	gsQ6Display(sprite, "当前剩余" .. def.name .. " " .. string.format("%d", value))
end

-- 全局函数名必须 ≤8 字符且全大写（EEex opcode 402 限制）
function Q6COST(op402, sprite)
	pcall(gsQ6DoCostMessage, op402, sprite)
end
