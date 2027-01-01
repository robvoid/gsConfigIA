-- gsConfigIA —— InfinityUI 物品栏“打开那一下”提速（u013_20261231_inv_fastopen）
--
-- 三层叠加（均可独立开关，任一层校验/运行失败自动回退原版 rgUpdateSlots）：
--   1) GsInvNoFullGC（默认 1）：运行时把 CGameSprite::UpdateLuaStats 里唯一一处
--      call lua_gc(LUA_GCCOLLECT, 0) NOP 成 5 个 nop，保留引擎增量 GC 的安全机制，
--      只去掉每次刷新强制全量回收。运行期可恢复原始 5 字节。
--   2) GsInvFastOpen（默认 1）：JIT 原生桥直接按 CGameSprite* 调 UpdateLuaStats，
--      覆盖全局 rgUpdateSlots（不改其算法文本，兼容 RgInvPartyFastLoad 0/1）：
--      只按当前头像顺序刷新 0..numChars-1 各一次，不点 6 次头像、不写越界槽、
--      不跑 7 次现场编译的 updateAttrTable()，最后同步选中槽和 Lua 全局表。
--   3) GsInvContentCache（默认 1）：非当前选中角色的内容指纹缓存。指纹直接读
--      引擎实时内存：HP.current（sprite+0x57C）、m_portraitIcons 链表（statusEffects
--      的真实来源：icon/frame/BAM resref）、39 个 CItem* 槽位及每件物品的
--      resref / 使用次数 / wear / flags / pRes。只有元素级逐项相等且未超 TTL 才跳过；
--      当前选中角色每次都刷，charTable / 名字串每次都按当前头像顺序现拼。
--
-- Baldur.lua [Game Options] 可调：
--   GsInvFastOpen = 1 | 0
--   GsInvNoFullGC = 1 | 0
--   GsInvContentCache = 1 | 0
--   GsInvContentCacheTTL = 30000（毫秒，1000..600000）
--   GsInvFastDebug = 0 | 1（每次打开打印 rgUpdateSlots 耗时/刷新数/缓存命中数）
--
-- 游戏内 EEex 控制台命令（实时 A/B，不用重启）：
--   GSINV.setMode("off")             恢复原 rgUpdateSlots + 恢复原 lua_gc 调用
--   GSINV.setMode("fast")            开启全部三层（可用第二参数 opts 单独关某层）
--   GSINV.setMode("auto")            恢复按 Baldur.lua INI 设置
--   GSINV.phase("nochange")          给后续计时样本打阶段标签
--   GSINV.report()                   打印 onOpen / rgUpdateSlots 中位数、均值、倍率
--   GSINV.resetStats()               清空计时样本（保留安装状态）
--
-- 顶层只放纯 Lua 定义；内存补丁 / JIT / 监听一律在 AfterMainFileLoaded 回调里执行。

if EEex_Active == false then return end

GSINV = GSINV or {}
local M = GSINV

M.VERSION = "1.0.0"
M.INI_SECTION = "Game Options"
M.SCAN_SPAN = 0x6800
M.CACHE_MAX_TTL = 600000
M.BENCH_CAP = 256

-- 已从 BG2EE 2.7.3.0 Baldur.exe 核对的字节签名
local ULS_SIG = {
	0x48, 0x8B, 0xC4, 0x48, 0x89, 0x58, 0x10, 0x48,
	0x89, 0x70, 0x18, 0x48, 0x89, 0x78, 0x20, 0x55,
	0x41, 0x54, 0x41, 0x55, 0x41, 0x56, 0x41, 0x57,
	0x48, 0x8D, 0xA8, 0x38, 0xFE, 0xFF, 0xFF, 0x48,
}
local LUA_GC_SIG = {
	0x48, 0x89, 0x5C, 0x24, 0x08, 0x48, 0x89, 0x74,
	0x24, 0x10, 0x57, 0x48, 0x83, 0xEC, 0x20, 0x48,
}
local GC_ARG_PREFIX = { 0x45, 0x33, 0xC0, 0x41, 0x8D, 0x50, 0x02 } -- xor r8d,r8d; lea edx,[r8+2]
local ULS_FALLBACK_VA = 0x14037F2E0 -- 仅当签名完全匹配时才采用，不写未验证地址

-- 结构偏移（CGameSprite / CItem / CPtrList / CPortraitIcon，已与 2.7.3.0 反汇编交叉核对）
local OFF_M_ID = 0x48
local OFF_HP_CUR = 0x57C -- m_baseStats(+0x560).m_hitPoints(+0x1C)
local OFF_EQUIP = 0xFC0 -- m_equipment.m_items（39 个 CItem*）
local OFF_SEL_WEAPON = 0x10F8 -- m_equipment.m_selectedWeapon（装备区 +0x138）
local OFF_ICON_LIST = 0x4CC0 -- m_portraitIcons（CPtrList）
local OFF_ICON_HEAD = OFF_ICON_LIST + 0x08
local OFF_ICON_COUNT = OFF_ICON_LIST + 0x18
local OFF_CHITIN_INV = 0x10C8 -- CBaldurChitin.m_pEngineInventory
local OFF_INV_SEL_SLOT = 0x48 -- CScreenInventory 选中头像槽索引（CBaldurEngine::GetSelectedCharacter 读这里）
local OFF_INV_SEL_SUB = 0x684 -- CScreenInventory::OnPortraitLClick 里清零的子槽焦点

M.status = M.status or { gc = "not-installed", bridge = "not-installed", wrap = "not-installed" }
M.stats = M.stats or {
	fastOpens = 0, fallbackOpens = 0, origOpens = 0,
	refreshedChars = 0, cacheHits = 0, lastRefreshed = 0, lastHits = 0,
}
M.cache = M.cache or {}
M._forceMode = M._forceMode or nil
M._optsOverride = M._optsOverride or {}
M._bridgeBroken = M._bridgeBroken or false
M._gcNopApplied = M._gcNopApplied or false
M._phase = M._phase or "default"

local function newBench()
	return {
		onOpenFast = {}, onOpenOrig = {},
		slotsFast = {}, slotsOrig = {},
		phases = {},
	}
end
if not M._bench then M._bench = newBench() end
if not M._phaseCounters then M._phaseCounters = {} end

local function note(msg)
	print("[gsinv] " .. tostring(msg))
end

local function debugOn()
	return M._opt("debug", "GsInvFastDebug", 0) == 1
end

local function nowUs()
	local f = rawget(_G, "EEex_GetMicroseconds")
	if type(f) == "function" then
		local ok, v = pcall(f)
		if ok and type(v) == "number" then return v end
	end
	return (os.clock() or 0) * 1000000
end

function M._opt(key, iniKey, default)
	local ov = M._optsOverride and M._optsOverride[key]
	if ov == true then return 1 end
	if ov == false then return 0 end
	if ov ~= nil then return ov end
	if type(Infinity_GetINIValue) == "function" then
		local ok, v = pcall(Infinity_GetINIValue, M.INI_SECTION, iniKey, default)
		if ok and v ~= nil then return tonumber(v) or v end
	end
	return default
end

local function ttlMs()
	local v = tonumber(M._opt("cacheTtl", "GsInvContentCacheTTL", 30000)) or 30000
	if v < 1000 then v = 1000 end
	if v > M.CACHE_MAX_TTL then v = M.CACHE_MAX_TTL end
	return v
end

local function withCodeProtection(what, fn)
	local off = rawget(_G, "EEex_DisableCodeProtection")
	local on = rawget(_G, "EEex_EnableCodeProtection")
	if type(off) == "function" then pcall(off) end
	local ok, err = pcall(fn)
	if type(on) == "function" then pcall(on) end
	if not ok then error(what .. ": " .. tostring(err), 0) end
	return true
end

local function imm64(v)
	return string.format("%.0f", v)
end

local function labelNum(names)
	local tl = rawget(_G, "EEex_TryLabel")
	for i = 1, #names do
		if type(tl) == "function" then
			local ok, v = pcall(tl, names[i])
			if ok and type(v) == "number" and v > 0 then return v end
		end
	end
	return nil
end

function M._makeReader()
	local u8f = rawget(_G, "EEex_ReadU8")
	local u16f = rawget(_G, "EEex_ReadU16") or rawget(_G, "EEex_Read16")
	local u32f = rawget(_G, "EEex_ReadU32") or rawget(_G, "EEex_Read32")
	if type(u8f) ~= "function" or type(u16f) ~= "function" or type(u32f) ~= "function" then
		return nil
	end
	local rd = {}
	function rd.u8(a)
		local v = u8f(a)
		if type(v) ~= "number" then return nil end
		return v % 256
	end
	function rd.u16(a)
		local v = u16f(a)
		if type(v) ~= "number" then return nil end
		return v % 65536
	end
	function rd.u32(a)
		local v = u32f(a)
		if type(v) ~= "number" then return nil end
		return v % 4294967296
	end
	function rd.ptr(a)
		local lo = rd.u32(a)
		if not lo then return nil end
		local hi = rd.u32(a + 4)
		if not hi then return nil end
		return lo + hi * 4294967296
	end
	return rd
end

local function sigMatch(a, sig, rd)
	for i = 1, #sig do
		local b = rd.u8(a + i - 1)
		if b ~= sig[i] then return false end
	end
	return true
end

local function rel32Target(rd, at)
	if rd.u8(at) ~= 0xE8 then return nil end
	local lo = rd.u32(at + 1)
	if not lo then return nil end
	local rel = lo
	if rel >= 0x80000000 then rel = rel - 4294967296 end
	return at + 5 + rel
end

-- 内容指纹：元素级元组，不用哈希值，杜绝哈希碰撞误判“未变化”
function M._fpEqual(a, b)
	if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then return false end
	for i = 1, #a do
		if a[i] ~= b[i] then return false end
	end
	return true
end

local function pushVal(t, v)
	if v == nil then return false end
	t[#t + 1] = v
	return true
end

function M._computeFingerprint(ptr, rd)
	if type(ptr) ~= "number" or ptr <= 0x10000 or type(rd) ~= "table" then return nil end
	local fp = {}
	if not pushVal(fp, rd.u16(ptr + OFF_HP_CUR)) then return nil end

	-- statusEffects 来源：m_portraitIcons 链表的 (icon, frame, bam resref)
	local iconCount = rd.u32(ptr + OFF_ICON_COUNT)
	if not iconCount or iconCount > 512 then return nil end
	fp[#fp + 1] = iconCount
	local node = rd.ptr(ptr + OFF_ICON_HEAD)
	if node == nil then return nil end
	local cap = iconCount < 128 and iconCount or 128
	local walked = 0
	for s = 1, cap do
		if not node or node == 0 then break end
		local data = rd.ptr(node + 0x10)
		if not data or data < 0x10000 then return nil end
		if not pushVal(fp, rd.u32(data)) then return nil end -- icon
		if not pushVal(fp, rd.u32(data + 4)) then return nil end -- frame
		if not pushVal(fp, rd.u32(data + 0x118)) then return nil end -- bam resref lo
		if not pushVal(fp, rd.u32(data + 0x11C)) then return nil end -- bam resref hi
		walked = walked + 1
		node = rd.ptr(node)
	end
	fp[#fp + 1] = walked

	-- 全部 39 个装备/背包槽：先记录 CItem* 指针序列，再记录非空物品内容字段
	if not pushVal(fp, rd.u16(ptr + OFF_SEL_WEAPON)) then return nil end
	local itemPtrs = {}
	for slot = 0, 38 do
		local ip = rd.ptr(ptr + OFF_EQUIP + slot * 8)
		if ip == nil then return nil end
		itemPtrs[#itemPtrs + 1] = ip
	end
	for slot = 1, 39 do
		local ip = itemPtrs[slot]
		fp[#fp + 1] = ip
		if ip ~= 0 then
			if ip < 0x10000 then return nil end
			if not pushVal(fp, rd.ptr(ip + 0x08)) then return nil end -- CResHelper.pRes
			if not pushVal(fp, rd.u32(ip + 0x10)) then return nil end -- resref bytes 0..3
			if not pushVal(fp, rd.u32(ip + 0x14)) then return nil end -- resref bytes 4..7
			if not pushVal(fp, rd.u16(ip + 0x1C)) then return nil end -- m_useCount1
			if not pushVal(fp, rd.u16(ip + 0x1E)) then return nil end -- m_useCount2
			if not pushVal(fp, rd.u16(ip + 0x20)) then return nil end -- m_useCount3
			if not pushVal(fp, rd.u16(ip + 0x22)) then return nil end -- m_wear
			if not pushVal(fp, rd.u32(ip + 0x24)) then return nil end -- m_flags
		end
	end
	return fp
end

-- ---------------------------------------------------------------------------
-- 原生 JIT 桥
-- ---------------------------------------------------------------------------

local function jitExpose(name, asmLines)
	local jit = rawget(_G, "EEex_JITNear")
	local expose = rawget(_G, "EEex_ExposeToLua")
	if type(jit) ~= "function" or type(expose) ~= "function" then
		error("缺少 EEex_JITNear / EEex_ExposeToLua")
	end
	local addr = jit(asmLines)
	if type(addr) ~= "number" or addr <= 0 then error(name .. ": JITNear 未返回有效地址") end
	expose(addr, name)
	local fn = rawget(_G, name)
	if type(fn) ~= "function" then error(name .. ": ExposeToLua 后全局函数不存在") end
	return fn, addr
end

local function buildCFuncAddrBridge()
	local existing = rawget(_G, "gsInvCFuncAddr")
	if type(existing) == "function" then return existing end
	local toc = labelNum({ "lua_tocfunction", "Hardcoded_lua_tocfunction" })
	local pushn = labelNum({ "lua_pushnumber", "Hardcoded_lua_pushnumber" })
	if not toc or not pushn then error("找不到 lua_tocfunction / lua_pushnumber 标签") end
	-- Lua C 入口 rsp ≡ 8 (mod 16)；sub 40 后 rsp ≡ 0，[rsp..rsp+31] 为 shadow，[rsp+32] 存 L
	local asm = {
		"sub rsp, 40 #ENDL",
		"mov qword ptr [rsp+32], rcx #ENDL",
		"mov edx, 1 #ENDL",
		"mov rax, " .. imm64(toc) .. " #ENDL",
		"call rax #ENDL",
		"mov rcx, qword ptr [rsp+32] #ENDL",
		"cvtsi2sd xmm1, rax #ENDL",
		"mov rax, " .. imm64(pushn) .. " #ENDL",
		"call rax #ENDL",
		"mov eax, 1 #ENDL",
		"add rsp, 40 #ENDL",
		"ret #ENDL",
	}
	local fn = jitExpose("gsInvCFuncAddr", asm)
	return fn
end

local function findUpdateLuaStatsAddr(rd, iulsAddr)
	local candidates = {}
	if type(iulsAddr) == "number" and iulsAddr > 0x10000 then
		candidates[#candidates + 1] = iulsAddr
	end
	for c = 1, #candidates do
		local base = candidates[c]
		local hits = {}
		for off = 0, 0x11C do
			local at = base + off
			if rd.u8(at) == 0xE8 then
				local target = rel32Target(rd, at)
				if target and sigMatch(target, ULS_SIG, rd) then
					hits[#hits + 1] = target
				end
			end
		end
		if #hits == 1 then return hits[1], "iuls-scan" end
	end
	if sigMatch(ULS_FALLBACK_VA, ULS_SIG, rd) then
		return ULS_FALLBACK_VA, "fixed-sig"
	end
	return nil, "未找到带已知 prologue 的 CGameSprite::UpdateLuaStats"
end

local function buildUpdateStatsBridge(ulsAddr)
	local existing = rawget(_G, "gsInvUpdateStatsNative")
	if type(existing) == "function" then return existing end
	local tonum = labelNum({ "lua_tonumberx", "Hardcoded_lua_tonumberx" })
	if not tonum then error("找不到 lua_tonumberx 标签") end
	-- 参数 1 = spritePtr 的 Lua number；只调 CGameSprite::UpdateLuaStats(rcx=sprite)，返回 0 个 Lua 值
	local asm = {
		"sub rsp, 40 #ENDL",
		"mov edx, 1 #ENDL",
		"xor r8d, r8d #ENDL",
		"mov rax, " .. imm64(tonum) .. " #ENDL",
		"call rax #ENDL",
		"cvttsd2si rax, xmm0 #ENDL",
		"test rax, rax #ENDL",
		"jz gsinv_ul_done #ENDL",
		"mov rcx, rax #ENDL",
		"mov rax, " .. imm64(ulsAddr) .. " #ENDL",
		"call rax #ENDL",
		"gsinv_ul_done: #ENDL",
		"xor eax, eax #ENDL",
		"add rsp, 40 #ENDL",
		"ret #ENDL",
	}
	local fn = jitExpose("gsInvUpdateStatsNative", asm)
	return fn
end

-- ---------------------------------------------------------------------------
-- 第 1 层：UpdateLuaStats 内强制 lua_gc(LUA_GCCOLLECT) 调用 NOP / 恢复
-- ---------------------------------------------------------------------------

local function findGcCallSite(rd, ulsAddr)
	local luaGc = labelNum({ "lua_gc", "Hardcoded_lua_gc" })
	local useLabel = luaGc and sigMatch(luaGc, LUA_GC_SIG, rd)
	local found = {}
	for off = 8, M.SCAN_SPAN - 5 do
		local at = ulsAddr + off
		if rd.u8(at) == 0xE8 then
			local target = rel32Target(rd, at)
			if target then
				if useLabel and target == luaGc then
					found[#found + 1] = { site = at, gc = target }
				elseif not useLabel and off >= 7 then
					local prefixOk = true
					for p = 1, #GC_ARG_PREFIX do
						if rd.u8(at - 8 + p) ~= GC_ARG_PREFIX[p] then
							prefixOk = false
							break
						end
					end
					if prefixOk and sigMatch(target, LUA_GC_SIG, rd) then
						found[#found + 1] = { site = at, gc = target }
					end
				end
			end
		end
	end
	if #found ~= 1 then
		return nil, "UpdateLuaStats 内 lua_gc 调用点数量=" .. tostring(#found) .. "（预期 1）"
	end
	return found[1].site, found[1].gc
end

local function readCallBytes(rd, site)
	local t = {}
	for i = 0, 4 do
		local b = rd.u8(site + i)
		if not b then return nil end
		t[i + 1] = b
	end
	return t
end

local function allNop(t)
	return t and t[1] == 0x90 and t[2] == 0x90 and t[3] == 0x90 and t[4] == 0x90 and t[5] == 0x90
end

local function makeCallBytes(site, target)
	local rel = target - (site + 5)
	if rel < -0x80000000 or rel > 0x7FFFFFFF then return nil end
	if rel < 0 then rel = rel + 4294967296 end
	local t = { 0xE8 }
	for i = 0, 3 do
		t[#t + 1] = math.floor(rel / (2 ^ (8 * i))) % 256
	end
	return t
end

local function writeBytesProtected(site, bytes, what)
	local w = rawget(_G, "EEex_WriteU8")
	if type(w) ~= "function" then error("缺少 EEex_WriteU8") end
	withCodeProtection(what, function()
		for i = 1, 5 do w(site + i - 1, bytes[i]) end
	end)
end

function M._setGcNop(enable)
	local rd = M._makeReader()
	if not rd then return false, "缺少内存读取 API" end
	if enable then
		if not M._gcSite or not M._luaGcAddr then
			local uls = M._ulsAddr
			if not uls then
				uls = select(1, findUpdateLuaStatsAddr(rd, nil))
			end
			if not uls then return false, "UpdateLuaStats 地址未解析" end
			M._ulsAddr = uls
			local site, gc = findGcCallSite(rd, uls)
			if not site then return false, gc end
			M._gcSite, M._luaGcAddr = site, gc
		end
		local cur = readCallBytes(rd, M._gcSite)
		if allNop(cur) then
			if not M._gcOrigBytes then M._gcOrigBytes = makeCallBytes(M._gcSite, M._luaGcAddr) end
			M._gcNopApplied = true
			M.status.gc = "nop-on"
			return true
		end
		if not cur or cur[1] ~= 0xE8 or rel32Target(rd, M._gcSite) ~= M._luaGcAddr then
			return false, "GC 调用点字节已被外部改动，拒绝 NOP"
		end
		M._gcOrigBytes = cur
		local okW, errW = pcall(writeBytesProtected, M._gcSite, { 0x90, 0x90, 0x90, 0x90, 0x90 }, "gc nop")
		if not okW then return false, "NOP 写入异常：" .. tostring(errW) end
		local after = readCallBytes(rd, M._gcSite)
		if not allNop(after) then
			return false, "NOP 写入后回读校验失败"
		end
		M._gcNopApplied = true
		M.status.gc = "nop-on"
		return true
	end

	-- restore
	if not M._gcSite then
		M._gcNopApplied = false
		return true
	end
	local cur = readCallBytes(rd, M._gcSite)
	local orig = M._gcOrigBytes or (M._luaGcAddr and makeCallBytes(M._gcSite, M._luaGcAddr))
	if not orig then return false, "缺少原始 GC 调用字节，无法恢复" end
	if cur and cur[1] == orig[1] and cur[2] == orig[2] and cur[3] == orig[3] and cur[4] == orig[4] and cur[5] == orig[5] then
		M._gcNopApplied = false
		M.status.gc = "restored"
		return true
	end
	if not allNop(cur) then
		return false, "当前 GC 调用点不是本补丁写入的 NOP，拒绝恢复覆盖"
	end
	local okW, errW = pcall(writeBytesProtected, M._gcSite, orig, "gc restore")
	if not okW then return false, "GC 恢复写入异常：" .. tostring(errW) end
	local after = readCallBytes(rd, M._gcSite)
	if not (after and after[1] == orig[1] and after[2] == orig[2] and after[3] == orig[3] and after[4] == orig[4] and after[5] == orig[5]) then
		return false, "GC 恢复后回读校验失败"
	end
	M._gcNopApplied = false
	M.status.gc = "restored"
	return true
end

function GSINV.applyGcNop()
	local ok, err = M._setGcNop(true)
	if not ok then note("强制 GC NOP 未生效：" .. tostring(err)) end
	return ok, err
end

function GSINV.restoreGc()
	local ok, err = M._setGcNop(false)
	if not ok then note("恢复 lua_gc 失败：" .. tostring(err)) end
	return ok, err
end

local function installNative()
	local rd = M._makeReader()
	if not rd then
		M.status.bridge = "缺少内存读取 API"
		return false, "缺少内存读取 API"
	end
	local cfn = buildCFuncAddrBridge()
	local iulsAddr = nil
	local iulsLua = rawget(_G, "Infinity_UpdateLuaStats")
	if type(iulsLua) == "function" then
		local ok, v = pcall(cfn, iulsLua)
		if ok and type(v) == "number" and v > 0x10000 then iulsAddr = v end
	end
	local uls, src = findUpdateLuaStatsAddr(rd, iulsAddr)
	if not uls then
		M.status.bridge = "解析失败：" .. tostring(src)
		return false, "UpdateLuaStats 解析失败：" .. tostring(src)
	end
	M._ulsAddr = uls
	M._ulsSource = src
	local nativeFn = buildUpdateStatsBridge(uls)
	M._nativeFn = nativeFn
	M._nativeReady = true
	M._bridgeBroken = false
	M.status.bridge = "ok(" .. tostring(src) .. ")"

	if M._opt("gcNop", "GsInvNoFullGC", 1) == 1 then
		local okG, errG = M._setGcNop(true)
		if not okG then
			M.status.gc = "跳过：" .. tostring(errG)
			note("强制 GC NOP 跳过（原生刷新桥仍可用）：" .. tostring(errG))
		end
	else
		M._setGcNop(false)
	end
	return true
end

-- ---------------------------------------------------------------------------
-- 精灵 / 选中槽读取与同步
-- ---------------------------------------------------------------------------

local function getPortraitSprite(i0)
	local u32f = rawget(_G, "EEex_ReadU32") or rawget(_G, "EEex_Read32")
	local udToPtr = rawget(_G, "EEex_UDToPtr")
	if type(u32f) ~= "function" or type(udToPtr) ~= "function" then return nil end
	local mid = nil
	local getPid = rawget(_G, "EEex_Sprite_GetInPortraitID")
	if type(getPid) == "function" then
		local ok, v = pcall(getPid, i0)
		if ok and type(v) == "number" and v > 0 then mid = v end
	end
	local ud = nil
	local getInP = rawget(_G, "EEex_Sprite_GetInPortrait")
	if type(getInP) == "function" then
		local ok, u = pcall(getInP, i0)
		if ok and u ~= nil then ud = u end
	end
	local getObj = rawget(_G, "EEex_GameObject_Get")
	if not ud and getObj and mid then
		local ok, o = pcall(getObj, mid)
		if ok and o ~= nil then ud = o end
	end
	if not mid and ud then
		local ok, v = pcall(function() return ud.m_id end)
		if ok and type(v) == "number" and v > 0 then mid = v end
	end
	if not mid or not ud then return nil end
	local okP, ptr = pcall(udToPtr, ud)
	if not okP or type(ptr) ~= "number" or ptr < 0x10000 then return nil end
	local okId, rawMid = pcall(u32f, ptr + OFF_M_ID)
	if not okId or type(rawMid) ~= "number" then return nil end
	if rawMid % 4294967296 ~= mid then return nil end
	return mid, ptr
end

local function getInvScreenPtr(rd)
	local chitinUd = rawget(_G, "EEex_EngineGlobal_CBaldurChitin")
	if chitinUd == nil then
		local e = rawget(_G, "e")
		chitinUd = e
	end
	local udToPtr = rawget(_G, "EEex_UDToPtr")
	if chitinUd == nil or type(udToPtr) ~= "function" then return nil end
	local ok, chitinPtr = pcall(udToPtr, chitinUd)
	if not ok or type(chitinPtr) ~= "number" or chitinPtr < 0x10000 then return nil end
	local invPtr = rd.ptr(chitinPtr + OFF_CHITIN_INV)
	if type(invPtr) ~= "number" or invPtr < 0x10000 then return nil end
	return invPtr
end

local function setInvSelectedDirect(idx0)
	local rd = M._makeReader()
	local w32 = rawget(_G, "EEex_WriteU32")
	local r32 = rawget(_G, "EEex_ReadU32") or rawget(_G, "EEex_Read32")
	if not rd or type(w32) ~= "function" or type(r32) ~= "function" then return false end
	local ok, invPtr = pcall(function() return getInvScreenPtr(rd) end)
	if not ok or not invPtr then return false end
	local okW = pcall(function()
		local cur = r32(invPtr + OFF_INV_SEL_SLOT)
		if type(cur) ~= "number" or not (cur <= 8 or cur == 0xFFFFFFFF) then
			error("unexpected selected slot field")
		end
		w32(invPtr + OFF_INV_SEL_SLOT, idx0)
		w32(invPtr + OFF_INV_SEL_SUB, 0)
		local chk = r32(invPtr + OFF_INV_SEL_SLOT)
		if chk ~= idx0 then error("selected slot write verify failed") end
	end)
	return okW == true
end

-- ---------------------------------------------------------------------------
-- rgUpdateSlots 替代与计时
-- ---------------------------------------------------------------------------

local function pushSample(list, ms)
	if #list >= M.BENCH_CAP then table.remove(list, 1) end
	list[#list + 1] = ms
end

local function phaseBucket(name)
	local b = M._bench.phases[name]
	if not b then
		b = { onOpenFast = {}, onOpenOrig = {}, slotsFast = {}, slotsOrig = {} }
		M._bench.phases[name] = b
	end
	return b
end

local function phaseCounters(name)
	local c = M._phaseCounters[name]
	if not c then
		c = { refreshed = 0, hits = 0 }
		M._phaseCounters[name] = c
	end
	return c
end

local function recordKind(kind, ms)
	local b = M._bench
	pushSample(b[kind], ms)
	pushSample(phaseBucket(M._phase)[kind], ms)
end

local function isFastEnabled()
	if M._forceMode ~= nil then return M._forceMode == "fast" end
	return M._opt("fastOpen", "GsInvFastOpen", 1) == 1
end

local function canFastRun()
	return isFastEnabled()
		and M._nativeReady == true
		and type(M._nativeFn) == "function"
		and not M._bridgeBroken
		and type(M.origUpdateSlots) == "function"
		and type(rawget(_G, "Infinity_GetNumCharacters")) == "function"
end

M._fastUpdateSlotsImpl = function()
	local chars = rawget(_G, "characters")
	if type(chars) ~= "table" then return false, "characters 全局表不存在" end
	local numCharsFn = rawget(_G, "Infinity_GetNumCharacters")
	local n = numCharsFn and numCharsFn() or 0
	if type(n) ~= "number" or n < 1 then return false, "队伍人数无效：" .. tostring(n) end
	n = math.floor(n)
	if n > 6 then n = 6 end

	local ids, ptrs = {}, {}
	for i = 1, n do
		local mid, ptr = getPortraitSprite(i - 1)
		if not mid or not ptr then return false, "头像 " .. tostring(i - 1) .. " 精灵指针/m_id 校验失败" end
		ids[i], ptrs[i] = mid, ptr
	end

	local oldId = rawget(_G, "id")
	local activeIdx = nil
	for i = 1, n do
		if ids[i] == oldId then activeIdx = i break end
	end
	if not activeIdx then activeIdx = 1 end
	local selectedId = ids[activeIdx]

	local useCache = M._opt("cache", "GsInvContentCache", 1) == 1
	local rd = M._makeReader()
	if not rd then return false, "内存读取 API 缺失" end
	local ttl = ttlMs()
	local nowMs = nowUs() / 1000
	local refreshed, hits = 0, 0

	for i = 1, n do
		local mid, ptr = ids[i], ptrs[i]
		local doRefresh = true
		local fp = nil
		if i ~= activeIdx and useCache then
			local entry = M.cache[mid]
			local c = chars[mid]
			if entry and entry.ptr == ptr and type(c) == "table"
				and type(c.equipment) == "table" and c.name ~= nil
				and (nowMs - (entry.at or 0)) < ttl then
				fp = M._computeFingerprint(ptr, rd)
				if fp and M._fpEqual(entry.fp, fp) then
					doRefresh = false
				end
			end
		end

		if doRefresh then
			local okCall = pcall(M._nativeFn, ptr)
			if not okCall then
				M._bridgeBroken = true
				return false, "原生 UpdateLuaStats 调用报错"
			end
			refreshed = refreshed + 1
			local c = chars[mid]
			if type(c) ~= "table" or c.name == nil or type(c.equipment) ~= "table" then
				M._bridgeBroken = true
				return false, "原生刷新未生成有效 characters[" .. tostring(mid) .. "]"
			end
			if useCache then
				if not fp then fp = M._computeFingerprint(ptr, rd) end
				if fp then M.cache[mid] = { ptr = ptr, fp = fp, at = nowUs() / 1000 } end
			end
		else
			hits = hits + 1
		end
	end

	local newCharTable, namesParts, rgCopy = {}, {}, {}
	for i = 1, n do
		local mid = ids[i]
		local c = chars[mid]
		local nm = (type(c) == "table") and c.name or nil
		if type(nm) ~= "string" then return false, "characters[" .. tostring(mid) .. "].name 非字符串" end
		newCharTable[i] = mid
		rgCopy[i] = mid
		namesParts[i] = " " .. nm
	end
	rawset(_G, "charTable", newCharTable)
	rawset(_G, "rgCharTable", rgCopy)
	rawset(_G, "rgCharInvNames", table.concat(namesParts))

	if not setInvSelectedDirect(activeIdx - 1) then
		local clickFn = rawget(_G, "Infinity_OnPortraitLClick")
		if type(clickFn) ~= "function" then return false, "恢复选中角色无可用路径" end
		local okClick = pcall(clickFn, activeIdx - 1)
		if not okClick then return false, "Infinity_OnPortraitLClick 恢复选中失败" end
	end
	rawset(_G, "id", selectedId)
	rawset(_G, "rgInvId", selectedId)
	rawset(_G, "rgActiveArea", activeIdx)
	rawset(_G, "rgInvChar", tostring(activeIdx))

	M.stats.refreshedChars = M.stats.refreshedChars + refreshed
	M.stats.cacheHits = M.stats.cacheHits + hits
	M.stats.lastRefreshed = refreshed
	M.stats.lastHits = hits
	local pc = phaseCounters(M._phase)
	pc.refreshed = pc.refreshed + refreshed
	pc.hits = pc.hits + hits
	return true
end

function M.fastUpdateSlots()
	if not canFastRun() then
		return M.timedOrigUpdateSlots()
	end
	local t0 = nowUs()
	local ok, res, why = pcall(M._fastUpdateSlotsImpl)
	local dtMs = (nowUs() - t0) / 1000
	if ok and res then
		M.stats.fastOpens = M.stats.fastOpens + 1
		recordKind("slotsFast", dtMs)
		if debugOn() then
			note(string.format("fast rgUpdateSlots %.3f ms（刷新 %d，缓存命中 %d）",
				dtMs, M.stats.lastRefreshed or 0, M.stats.lastHits or 0))
		end
		return
	end
	local reason = (not ok) and tostring(res) or tostring(why or res)
	M.stats.fallbackOpens = M.stats.fallbackOpens + 1
	if debugOn() or M.stats.fallbackOpens <= 5 then
		note("本次回退原版 rgUpdateSlots：" .. reason)
	end
	local o0 = nowUs()
	local ret = M.origUpdateSlots()
	recordKind("slotsOrig", (nowUs() - o0) / 1000)
	return ret
end

function M.timedOrigUpdateSlots()
	local t0 = nowUs()
	local ret = M.origUpdateSlots()
	M.stats.origOpens = M.stats.origOpens + 1
	recordKind("slotsOrig", (nowUs() - t0) / 1000)
	return ret
end

local function benchEnter()
	M._openPending = true
	M._openStartUs = nowUs()
	M._openFastMode = isFastEnabled() and not M._bridgeBroken and M._nativeReady == true
end

local function benchExit()
	if not M._openPending then return end
	M._openPending = false
	local dtMs = (nowUs() - M._openStartUs) / 1000
	recordKind(M._openFastMode and "onOpenFast" or "onOpenOrig", dtMs)
end

M._onOpenEnter = benchEnter
M._onOpenExit = benchExit
-- UI.MENU INVENTORY.onOpen 内以 if gsInvBenchEnter then ... end 守卫调用，纯 Lua 全局赋值
rawset(_G, "gsInvBenchEnter", benchEnter)
rawset(_G, "gsInvBenchExit", benchExit)

-- ---------------------------------------------------------------------------
-- 模式切换、缓存清理与报告
-- ---------------------------------------------------------------------------

function GSINV.clearCache()
	M.cache = {}
end

local function applyMode()
	local orig = M.origUpdateSlots
	if type(orig) ~= "function" then
		M.status.wrap = "找不到原版 rgUpdateSlots"
		return false
	end
	if canFastRun() then
		rawset(_G, "rgUpdateSlots", M.fastUpdateSlots)
		M.status.wrap = "fast"
	else
		rawset(_G, "rgUpdateSlots", M.timedOrigUpdateSlots)
		M.status.wrap = "orig-timed"
	end
	return true
end
M.applyMode = applyMode

function GSINV.setMode(mode, opts)
	if mode ~= "off" and mode ~= "fast" and mode ~= "auto" and mode ~= nil then
		error("GSINV.setMode 参数须为 'off' / 'fast' / 'auto'")
	end
	M.cache = {}
	if mode == "off" then
		M._forceMode = "off"
		M._optsOverride = {}
		local okG, errG = M._setGcNop(false)
		applyMode()
		note("已切到原版路径（原生 rgUpdateSlots + lua_gc " .. (okG and "已恢复" or ("恢复失败: " .. tostring(errG))) .. "）")
		return okG, errG
	elseif mode == "fast" then
		M._forceMode = "fast"
		M._optsOverride = opts or {}
		local okG, errG = M._setGcNop(M._opt("gcNop", "GsInvNoFullGC", 1) == 1)
		applyMode()
		note(string.format("已切到快速路径：fastOpen=%s gcNop=%s cache=%s wrap=%s",
			tostring(isFastEnabled()), tostring(M._gcNopApplied), tostring(M._opt("cache", "GsInvContentCache", 1)),
			tostring(M.status.wrap)))
		return okG, errG
	else
		M._forceMode = nil
		M._optsOverride = {}
		if M._opt("gcNop", "GsInvNoFullGC", 1) == 1 then M._setGcNop(true) else M._setGcNop(false) end
		applyMode()
		note("已切回按 INI 自动配置（wrap=" .. tostring(M.status.wrap) .. "）")
		return true
	end
end

function GSINV.phase(name)
	M._phase = (type(name) == "string" and name ~= "") and name or "default"
end

function GSINV.resetStats()
	M._bench = newBench()
	M._phaseCounters = {}
	M.stats.fastOpens = 0
	M.stats.fallbackOpens = 0
	M.stats.origOpens = 0
	M.stats.refreshedChars = 0
	M.stats.cacheHits = 0
end

local function sortedCopy(t)
	local s = {}
	for i = 1, #t do s[i] = t[i] end
	table.sort(s)
	return s
end

local function summarize(t)
	local n = #t
	if n == 0 then return nil end
	local s = sortedCopy(t)
	local sum = 0
	for i = 1, n do sum = sum + s[i] end
	local med = (n % 2 == 1) and s[(n + 1) / 2] or ((s[n / 2] + s[n / 2 + 1]) / 2)
	return { n = n, mean = sum / n, median = med, min = s[1], max = s[n] }
end

local function lineFor(label, s)
	if not s then return string.format("  %-22s n=0", label) end
	return string.format("  %-22s n=%d mean=%.3f med=%.3f min=%.3f max=%.3f ms",
		label, s.n, s.mean, s.median, s.min, s.max)
end

local function reportBucket(label, b, ind)
	local lines = {}
	local indStr = ind or ""
	lines[#lines + 1] = indStr .. "[" .. label .. "]"
	local of, oo = summarize(b.onOpenFast), summarize(b.onOpenOrig)
	local sf, so = summarize(b.slotsFast), summarize(b.slotsOrig)
	lines[#lines + 1] = lineFor("onOpen(fast)", of)
	lines[#lines + 1] = lineFor("onOpen(orig)", oo)
	lines[#lines + 1] = lineFor("rgUpdateSlots(fast)", sf)
	lines[#lines + 1] = lineFor("rgUpdateSlots(orig)", so)
	local speedOnOpen = (of and oo and of.median > 0) and (oo.median / of.median) or nil
	local speedSlots = (sf and so and sf.median > 0) and (so.median / sf.median) or nil
	lines[#lines + 1] = string.format("%s  中位数倍率：onOpen=%s  rgUpdateSlots=%s",
		indStr, speedOnOpen and string.format("%.2fx", speedOnOpen) or "-",
		speedSlots and string.format("%.2fx", speedSlots) or "-")
	return lines, speedOnOpen, speedSlots
end

function GSINV.getSummary()
	return {
		onOpenFast = summarize(M._bench.onOpenFast),
		onOpenOrig = summarize(M._bench.onOpenOrig),
		slotsFast = summarize(M._bench.slotsFast),
		slotsOrig = summarize(M._bench.slotsOrig),
	}
end

function GSINV.report()
	local lines = {}
	lines[#lines + 1] = string.format("[gsinv] v%s mode=%s wrap=%s gc=%s(%s) bridge=%s cacheOpt=%s fallback=%d lastFallback=%s",
		M.VERSION, tostring(M._forceMode or "ini"), tostring(M.status.wrap), tostring(M._gcNopApplied),
		tostring(M.status.gc), tostring(M.status.bridge), tostring(M._opt("cache", "GsInvContentCache", 1)),
		M.stats.fallbackOpens, tostring(M._lastFallbackReason or "-"))
	local all = {
		onOpenFast = M._bench.onOpenFast, onOpenOrig = M._bench.onOpenOrig,
		slotsFast = M._bench.slotsFast, slotsOrig = M._bench.slotsOrig,
	}
	local out, sOpen, sSlots = reportBucket("total", all, "")
	for i = 1, #out do lines[#lines + 1] = out[i] end
	local phaseNames = {}
	for k in pairs(M._bench.phases) do phaseNames[#phaseNames + 1] = k end
	table.sort(phaseNames)
	for p = 1, #phaseNames do
		local pname = phaseNames[p]
		local pc = M._phaseCounters[pname] or { refreshed = 0, hits = 0 }
		local pl = reportBucket("phase=" .. pname .. string.format(" refreshed=%d hits=%d", pc.refreshed, pc.hits),
			M._bench.phases[pname], "  ")
		for i = 1, #pl do lines[#lines + 1] = pl[i] end
	end
	for i = 1, #lines do print(lines[i]) end
	return lines, sOpen, sSlots
end

-- ---------------------------------------------------------------------------
-- 安装与监听
-- ---------------------------------------------------------------------------

local function rememberOriginal()
	local cur = rawget(_G, "rgUpdateSlots")
	if type(cur) == "function" and cur ~= M.fastUpdateSlots and cur ~= M.timedOrigUpdateSlots then
		M.origUpdateSlots = cur
	end
end

local function onMainFileLoaded()
	if M._installing then return end
	M._installing = true
	local ok, err = pcall(function()
		rememberOriginal()
		if not M._nativeAttempted then
			M._nativeAttempted = true
			local okP, okN, errN = pcall(installNative)
			if not okP or not okN then
				M._nativeReady = false
				local msg = okP and tostring(errN) or tostring(okN)
				M.status.bridge = "安装失败：" .. msg
				note("原生刷新桥安装失败（回退原版 rgUpdateSlots）：" .. msg)
			end
		end
		applyMode()

		if not M._listenersAdded then
			M._listenersAdded = true
			local addReload = rawget(_G, "EEex_Menu_AddAfterMainFileReloadedListener")
			if type(addReload) == "function" then
				pcall(addReload, function()
					pcall(function() rememberOriginal(); applyMode() end)
				end)
			end
			local addDest = rawget(_G, "EEex_GameState_AddDestroyedListener")
			if type(addDest) == "function" then
				pcall(addDest, function() M.cache = {} end)
			end
			local addInit = rawget(_G, "EEex_GameState_AddInitializedListener")
			if type(addInit) == "function" then
				pcall(addInit, function() M.cache = {} end)
			end
		end

		if not M._reportedInstall then
			M._reportedInstall = true
			note(string.format("v%s 初始化：bridge=%s gcNop=%s wrap=%s（控制台 GSINV.setMode('off'/'fast') 可实时 A/B，GSINV.report() 看计时）",
				M.VERSION, tostring(M.status.bridge), tostring(M._gcNopApplied), tostring(M.status.wrap)))
		end
	end)
	M._installing = false
	if not ok then note("初始化回调异常：" .. tostring(err)) end
end
M._onMainFileLoaded = onMainFileLoaded

if type(EEex_Menu_AddAfterMainFileLoadedListener) == "function" then
	EEex_Menu_AddAfterMainFileLoadedListener(onMainFileLoaded)
else
	print("[gsinv] 缺少 EEex_Menu_AddAfterMainFileLoadedListener，未初始化")
end
