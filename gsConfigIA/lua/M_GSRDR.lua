-- gsConfigIA u003: InfinityUI 雷达 / PC 效果组件每帧回调节流
--
-- InfinityUI 的 RG_RADAR_PC（PC 效果）与 RADAR（雷达）菜单各挂 3 个 0x0 按钮，
-- 每个 UI 帧都会调用一次扫描/定位函数；大战时每帧对范围内所有生物重建物品与
-- 效果表，开销很大。安装期由 gsConfigIA u003 把 UI.MENU 里这两组按钮改成调用
-- 这里的入口，每 N 帧才真正执行一次原始回调（N 默认 5；显示延迟最多 N 帧）。
-- 顶层保持纯 Lua（不调用引擎函数）。
--
-- 调整刷新间隔（每个玩家可按硬件在 Baldur.lua 中加一行，改完重启游戏生效）：
--   SetPrivateProfileString('Game Options','RgRadarThrottleFrames','5')
-- 1 = 每帧执行（等同 InfinityUI 原版）；数值越大越省，画面更新越慢。

local GS_RADAR_FRAME_INTERVAL_DEFAULT = 5
local gsRadarFrameInterval = nil
local gsRadarPcFrame = 0
local gsRadarFrame = 0

local function gsRadarResolveFrameInterval()
	if gsRadarFrameInterval then
		return gsRadarFrameInterval
	end

	local interval = GS_RADAR_FRAME_INTERVAL_DEFAULT
	local ok, iniValue = pcall(Infinity_GetINIValue, 'Game Options', 'RgRadarThrottleFrames', GS_RADAR_FRAME_INTERVAL_DEFAULT)
	if ok and iniValue ~= nil then
		local n = tonumber(iniValue)
		if n and n >= 1 then
			interval = math.floor(n)
		end
	end

	gsRadarFrameInterval = interval
	return interval
end

function gsRadarNoop()
	return ""
end

-- RG_RADAR_PC 菜单：原每帧依次调用 hotkey 定位、PC 排序、扫描/检视/区域定位
function gsRadarPcFrameTick()
	gsRadarPcFrame = gsRadarPcFrame + 1
	if gsRadarPcFrame < gsRadarResolveFrameInterval() then
		return
	end
	gsRadarPcFrame = 0
	rgRadarUpdateHotkeySlotPosition(0)
	rgGetRadarPcOrder()
	rgRadarSearchSpritesPc()
end

-- RADAR 菜单：原每帧依次调用扫描、检视、区域定位
function gsRadarFrameTick()
	gsRadarFrame = gsRadarFrame + 1
	if gsRadarFrame < gsRadarResolveFrameInterval() then
		return
	end
	gsRadarFrame = 0
	my_screen_radar_Search_sprites()
	rgRadarInspectSprite()
	rgGetRadarEfectsArea()
end
