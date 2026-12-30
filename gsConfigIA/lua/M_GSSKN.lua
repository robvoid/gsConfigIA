-- gsConfigIA u010: 石肤层数播报兜底（配合 cdtweaks #3430 More Stoneskin Feedback）
--
-- cdtweaks 的 GTSTNSKN 由 opcode 232 HitBy 触发，只在 m_lHitter 可解析且
-- m_lHitter.m_targetId == 自身 m_id 时才发播报，且层数取最大 218 效果量；
-- 远程/箭矢命中、最后一层耗尽时效果已被移除等情况会漏掉播报，日志最后一行的
-- 石肤层数就会停在旧值（例如实际 0 层还显示 2）。
--
-- 本文件只做兜底，不改 cdtweaks 原逻辑：
--   1) 在延迟初始化时包一层 GTSTNSKN 与 GT_Sprite_DisplayMessage，记录每次
--      cdtweaks 实际播报的石肤层数与该安装的播报文本模板（如「（石肤） : 2 石肤脱落」）。
--   2) 用 EEex_Opcode_AddListsResolvedListener 跟踪每个精灵的 m_nStoneSkins：
--      从 >0 变为 0 时，若上一次 cdtweaks 实际播报的层数不是 0（包含从未播报/
--      中途漏报），就用同一文本模板把数字换成 0 补发一条；已经报过 0 则跳过。
--   3) 游戏会话销毁（读档/回主菜单）时清空跟踪状态。
--
-- 未安装 cdtweaks #3430（找不到 GTSTNSKN / GT_Sprite_DisplayMessage）时自动不工作。
-- 顶层只放纯 Lua；引擎调用都在监听回调里。

if EEex_Active == false then return end

gsConfigIA_StoneSkin = gsConfigIA_StoneSkin or {}
local gssk = gsConfigIA_StoneSkin

local GS_SKN_TEXT_COLOR = 0x808080

local sknTrack = gssk.track or {}
gssk.track = sknTrack

local sknCurrentSprite = nil
local sknOrigGTSTNSKN = nil
local sknOrigDisplay = nil

local sknErrorCount = 0
local function reportError(where, err)
	sknErrorCount = sknErrorCount + 1
	if sknErrorCount <= 3 then
		print("[gsskn] " .. tostring(where) .. " 出错：" .. tostring(err))
	end
end

local function note(msg)
	print("[gsskn] " .. tostring(msg))
end

local function sknSpriteId(sprite)
	if not sprite then return nil end
	local ok, id = pcall(function() return sprite.m_id end)
	if ok and type(id) == "number" then return id end
	return nil
end

local function sknRecordReport(sprite, msg)
	if type(msg) ~= "string" then return end
	local pre, num, suf = string.match(msg, "^(.- : )(%d+)( .*)$")
	if not pre or not suf then return end
	local n = tonumber(num)
	if not n then return end
	local id = sknSpriteId(sprite)
	if not id then return end
	local st = sknTrack[id]
	if not st then
		st = {}
		sknTrack[id] = st
	end
	st.had = true
	st.lastReported = n
	st.pre = pre
	st.suf = suf
end

local function sknHookedDisplay(sprite, msg, color)
	if sknCurrentSprite ~= nil and sprite ~= nil and type(msg) == "string" then
		local same = false
		pcall(function()
			same = (sprite.m_id == sknCurrentSprite.m_id)
		end)
		if same then
			pcall(sknRecordReport, sprite, msg)
		end
	end
	return sknOrigDisplay(sprite, msg, color)
end

local function sknHookedGTSTNSKN(effect, sprite)
	local prev = sknCurrentSprite
	sknCurrentSprite = sprite
	local ok, err = pcall(sknOrigGTSTNSKN, effect, sprite)
	sknCurrentSprite = prev
	if not ok then
		reportError("GTSTNSKN 包装", err)
	end
end

local function sknInstallHooks()
	if gssk.hooksInstalled then return true end
	if type(GTSTNSKN) ~= "function" or type(GT_Sprite_DisplayMessage) ~= "function" then
		return false
	end
	sknOrigGTSTNSKN = GTSTNSKN
	sknOrigDisplay = GT_Sprite_DisplayMessage
	GT_Sprite_DisplayMessage = sknHookedDisplay
	GTSTNSKN = sknHookedGTSTNSKN
	gssk.hooksInstalled = true
	note("已挂接 cdtweaks 石肤反馈兜底")
	return true
end

local function sknSendFallback(sprite, text)
	if not sknOrigDisplay then return false end
	local ok, err = pcall(sknOrigDisplay, sprite, text, GS_SKN_TEXT_COLOR)
	if not ok then
		reportError("补发石肤消息", err)
		return false
	end
	return true
end

local function onListsResolvedImpl(sprite)
	if not sprite then return end
	if not gssk.hooksInstalled then
		if not sknInstallHooks() then return end
	end
	local ok, n = pcall(function()
		local raw = sprite.m_derivedStats.m_nStoneSkins
		return tonumber(raw) or 0
	end)
	if not ok then return end
	local id = sknSpriteId(sprite)
	if not id then return end
	local st = sknTrack[id]
	if n > 0 then
		if not st then
			st = {}
			sknTrack[id] = st
		end
		st.had = true
		return
	end
	if not st or not st.had then return end

	st.had = false
	local last = st.lastReported
	local pre, suf = st.pre, st.suf
	st.lastReported = nil
	st.pre = nil
	st.suf = nil
	if last == nil or last == 0 then return end
	if not pre or not suf then return end
	sknSendFallback(sprite, pre .. "0" .. suf)
end

function gsConfigIA_StoneSkin_OnListsResolved(sprite)
	local ok, err = pcall(onListsResolvedImpl, sprite)
	if not ok then reportError("列表结算回调", err) end
end

local function clearTrack()
	for k in pairs(sknTrack) do sknTrack[k] = nil end
end

if type(EEex_Menu_AddAfterMainFileLoadedListener) == "function" then
	EEex_Menu_AddAfterMainFileLoadedListener(function()
		pcall(sknInstallHooks)
	end)
end

if type(EEex_Opcode_AddListsResolvedListener) == "function" then
	local ok, err = pcall(EEex_Opcode_AddListsResolvedListener, gsConfigIA_StoneSkin_OnListsResolved)
	if not ok then note("注册效果列表回调失败：" .. tostring(err)) end
end

if type(EEex_GameState_AddDestroyedListener) == "function" then
	pcall(EEex_GameState_AddDestroyedListener, clearTrack)
end

-- 供离线单测使用（不影响正常逻辑）
gssk._test = {
	installHooks = sknInstallHooks,
	clearTrack = clearTrack,
	trackCount = function()
		local c = 0
		for _ in pairs(sknTrack) do c = c + 1 end
		return c
	end,
	get = function(id) return sknTrack[id] end,
}
