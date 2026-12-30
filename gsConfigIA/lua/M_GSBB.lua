-- gsConfigIA u011: 毁灭魔剑（SPWI915 / BLAKBLAD.ITM）升级 / 转职按钮锁定
--
-- 毁灭魔剑原来把「长剑 5 星」写在物品的装备效果（op233）上，角色自带的永久
-- op233 会把它覆盖回去（有点数时保持自己的点数）。u011 改由 op272 每秒触发
-- GSBBOSPL，在普通法术效果列表里施加 2 秒的 op233，并用 op142 显示自定义状态
-- 图标 GSBBOICO 标记「临时武器熟练度修改」有效。
--
-- 角色记录页的「升级 / 转职」按钮在 GSBBOICO 存在时禁用，防止把装备期间的
-- 临时 5 星带进升级或转职；做法与 EE Fixpack 的 m_cdprof.lua / UI.MENU 补丁
-- 一致，只是换成本 mod 自己的图标名与函数名。若已安装 EE Fixpack 的修复，
-- UI.MENU 会改用它已有的 AreWeaponProficienciesModified()。
--
-- 本文件不依赖 EEex；由游戏自带的 includes.lua 在启动时自动加载 M_ 前缀 Lua。
-- 顶层只定义函数，不执行任何引擎调用。

function gsBBoDClassUIAllowed()
	local chars = characters
	local id = currentID
	if type(chars) ~= "table" or id == nil then return true end
	local ch = chars[id]
	if type(ch) ~= "table" then return true end
	-- 死亡时原本就不允许升级；返回 false 与界面原判定一致
	if type(ch.HP) == "table" and type(ch.HP.current) == "number" and ch.HP.current <= 0 then
		return false
	end
	local effects = ch.statusEffects
	if type(effects) ~= "table" then return true end
	for _, v in pairs(effects) do
		if type(v) == "table" then
			local bam = v.bam
			if type(bam) == "string" then
				bam = string.upper(bam)
				-- GSBBOICO：本 mod 的武器熟练度修改图标；SPPR750D：灵体之门（震荡迷宫）图标
				if bam == "GSBBOICO" or bam == "SPPR750D" then
					return false
				end
			end
			-- 143：STATES.BAM 的迷宫术图标（默认 BAM 用索引而非文件名判断）
			if v.current == 143 then
				return false
			end
		end
	end
	return true
end
