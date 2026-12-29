-- gsConfigIA —— 遗产模式豁免回绕修复（移植自 bg-eeex-ExpandedLegacy 核心）
--
-- 目标：BG2EE 2.7.3.0 / 2.6.6.0（EEex v1.3.1）
-- 功能：只保留原版「遗产模式（Legacy of Bhaal）」档位 1，接管
--       CGameSprite::Unmarshal 的噩梦数值块；其余数值沿用原版公式，
--       仅把五个 base 豁免的 -5 从「无符号 byte 回绕」改成「钳到 0」。
--       由 Baldur.lua [Game Options] ExpandedLegacyFixSaves 控制（默认 1，
--       0 = 保留原版回绕）。
-- 不包含：扩展三档难度、难度选单 UI、NightmareDowngrade / Reload APR 替换。
-- 加载时机：引擎按 M_*.lua 自动加载（Infinity_DoFile），本文件顶层只放纯 Lua；
-- 引擎函数/钩子一律推迟到 EEex_Menu_AddAfterMainFileLoadedListener 回调里。

if EEex_Active == false then return end

gsConfigIALegacy = gsConfigIALegacy or {}
local gel = gsConfigIALegacy

gel.VERSION = "0.1.0"
gel.TIER_VANILLA = 1 -- 巴尔遗产（原版）
gel.MAX_TIER = 1

-- Baldur.lua 通用规则（'Game Options' 节；键名与 bg-eeex-ExpandedLegacy 一致）
gel.INI_SECTION = "Game Options"
gel.INI_KEY_FIX_SAVES = "ExpandedLegacyFixSaves" -- 1 = 豁免写入钳到 0（默认）；0 = 保留原版回绕

-- 内存偏移（m_baseStats = sprite + 0x560，CCreatureFileHeader 副本）
local BASE_OFF = 0x560
local SPRITE_EA_OFF = 0x38 -- m_typeAI.m_EnemyAlly
local CRE_EA_OFF = 0x270 -- 来源 CRE 头的 EA
local OFF_FLAGS = 0x08
local OFF_XPVALUE = 0x0C
local OFF_GOLD = 0x14
local OFF_HP = 0x1C
local OFF_MAXHP = 0x1E
local OFF_AC_NAT = 0x3E
local OFF_AC_BASE = 0x40
local OFF_THAC0 = 0x4A
local OFF_SAVES = 0x4C -- 5 字节：0x4C..0x50
local OFF_NIGHTMARE = 0x75
local OFF_LEVELS = 0x22C -- 3 字节：0x22C..0x22E

-- CGameOptions（嵌在 CInfGame + 0x7cd0）里的选项字段
local OFF_CINF_NIGHTMARE = 0x7EC8
local OFF_CINF_BONUS_GOLD = 0x7ECC
local OFF_CINF_BONUS_XP = 0x7ED0

local HP_CAP = 32767 -- 遗产加成后的 HP 上限（防 16 位溢出）

-- 钩点地址（BG2EE 2.7.3.0 / 2.6.6.0，来自 bg-eeex-ExpandedLegacy）
local TARGETS = {
	["2.7"] = {
		name = "BG2EE 2.7.3.0",
		unmarshalEntry = 0x14037AD4A,
		unmarshalExit = 0x14037B030,
		unmarshalPatchLen = 0x14, -- 7+7+6（三条完整指令）
		unmarshalSig = { 0x48, 0x8B, 0x05, 0xF7, 0xC7, 0x2E, 0x00,
			0x48, 0x8B, 0x88, 0x90, 0x10, 0x00, 0x00, 0x8B, 0x81, 0xC8, 0x7E, 0x00, 0x00 },
		gameSlot = 0x140667548,
	},
	["2.6"] = {
		name = "BG2EE 2.6.6.0",
		unmarshalEntry = 0x14037A70A,
		unmarshalExit = 0x14037A9F0,
		unmarshalPatchLen = 0x14,
		unmarshalSig = { 0x48, 0x8B, 0x05, 0x8F, 0xA9, 0x2E, 0x00,
			0x48, 0x8B, 0x88, 0x90, 0x10, 0x00, 0x00, 0x8B, 0x81, 0xC8, 0x7E, 0x00, 0x00 },
		gameSlot = 0x1406650A0,
	},
}

local function note(msg)
	print("[gsleg] " .. tostring(msg))
end

local errorCount = 0
local function reportError(where, err)
	errorCount = errorCount + 1
	if errorCount <= 5 then
		note(where .. " 出错：" .. tostring(err))
	end
end

local fixSavesCache = nil

-- 通用规则读取（默认 1 = 修复豁免溢出）
function gel.GetFixSaves()
	if fixSavesCache ~= nil then
		return fixSavesCache
	end
	local v = 1
	if type(Infinity_GetINIValue) == "function" then
		local ok, raw = pcall(Infinity_GetINIValue, gel.INI_SECTION, gel.INI_KEY_FIX_SAVES, 1)
		if ok and tonumber(raw) == 0 then
			v = 0
		end
	end
	fixSavesCache = v
	return v
end

local function loadConfig()
	local tiers = gsConfigIALegacy_tiers
	if type(tiers) ~= "table" then
		note("未找到 override/M_GSLCFG.lua（gsConfigIALegacy_tiers 缺失）")
		return false
	end
	if type(tiers[gel.TIER_VANILLA]) ~= "table" then
		note("配置表缺少档位 " .. gel.TIER_VANILLA)
		return false
	end
	return true
end

local function getCfg(tier)
	local tiers = gsConfigIALegacy_tiers
	if type(tiers) ~= "table" then
		return nil
	end
	return tiers[tier]
end

local function num(v, default)
	local n = tonumber(v)
	if n == nil then
		return default
	end
	return n
end

local function clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

-- ---------------------------------------------------------------------------
-- 内存读写封装（EEex 指针都是 Lua 数字）
-- ---------------------------------------------------------------------------
local function readU8(addr)
	return EEex_ReadU8(addr)
end

local function readU16(addr)
	return EEex_ReadU16(addr)
end

local function readU32(addr)
	return EEex_ReadU32(addr)
end

local function writeU8(addr, v)
	EEex_WriteU8(addr, math.floor(v) % 256)
end

local function writeU16(addr, v)
	EEex_WriteU16(addr, math.floor(v) % 65536)
end

local function writeU32(addr, v)
	v = math.floor(v)
	if v < 0 then
		v = 0
	elseif v > 4294967295 then
		v = 4294967295
	end
	EEex_WriteU32(addr, v)
end

-- CInfGame*（读不到返回 0）
local function getCInfGame()
	local eg = rawget(_G, "EngineGlobals")
	if eg ~= nil and type(EEex_UDToPtr) == "function" then
		local ok, cinf = pcall(function()
			local ud = eg.g_pBaldurChitin.m_pObjectGame
			if ud == nil then
				return 0
			end
			return EEex_UDToPtr(ud)
		end)
		if ok and type(cinf) == "number" and cinf ~= 0 then
			return cinf
		end
	end
	local t = gel.version
	if not t or not t.gameSlot or type(EEex_ReadU64) ~= "function" then
		return 0
	end
	local ok, outer = pcall(EEex_ReadU64, t.gameSlot)
	if not ok or type(outer) ~= "number" or outer == 0 then
		return 0
	end
	local ok2, cinf = pcall(EEex_ReadU64, outer + 0x1090)
	if not ok2 or type(cinf) ~= "number" then
		return 0
	end
	return cinf
end

-- 当前生效档位：本版只有原版档位 1（后续扩展难度时在这里接入档位选择）
local function resolveActiveTier()
	return gel.TIER_VANILLA
end

-- ---------------------------------------------------------------------------
-- 按档位套用 / 撤销数值（m_baseStats）
-- ---------------------------------------------------------------------------
-- base = sprite + 0x560；sprite 用于读 EA（m_typeAI.m_EnemyAlly）；
-- cinf 用于读 bonus XP / bonus Gold 开关（读不到 0 则不加这两项）。
local function applyTier(base, sprite, tier, cinf)
	local cfg = getCfg(tier)
	if not cfg then
		return
	end

	local ea = readU8(sprite + SPRITE_EA_OFF)
	local big = ea > 6

	-- HP：x -> floor(mul*x + add)，按 EA 分组，钳到 [1, HP_CAP]
	local hpCfg = type(cfg.hp) == "table" and cfg.hp or {}
	local grp = big and hpCfg.big or hpCfg.small
	grp = type(grp) == "table" and grp or {}
	local hpMul = num(grp.mul, big and 3 or 2)
	local hpAdd = num(grp.add, big and 80 or 20)
	local cur = readU16(base + OFF_HP)
	local max = readU16(base + OFF_MAXHP)
	local cur2 = clamp(math.floor(hpMul * cur + hpAdd), 1, HP_CAP)
	local max2 = clamp(math.floor(hpMul * max + hpAdd), 1, HP_CAP)
	if cur2 > max2 then
		cur2 = max2
	end
	writeU16(base + OFF_HP, cur2)
	writeU16(base + OFF_MAXHP, max2)

	-- AC（天生 / 基础）
	local ac = num(cfg.ac, 11)
	writeU16(base + OFF_AC_NAT, (readU16(base + OFF_AC_NAT) - ac) % 65536)
	writeU16(base + OFF_AC_BASE, (readU16(base + OFF_AC_BASE) - ac) % 65536)

	-- THAC0（byte）
	local thac0 = num(cfg.thac0, 5)
	writeU8(base + OFF_THAC0, (readU8(base + OFF_THAC0) - thac0) % 256)

	-- 五个豁免（byte）：默认钳到 0，可被 Baldur.lua 开关关掉（保留原版回绕）
	local saves = num(cfg.saves, 5)
	local fix = gel.GetFixSaves()
	for i = 0, 4 do
		local a = base + OFF_SAVES + i
		local v = readU8(a) - saves
		if fix == 1 then
			v = clamp(v, 0, 255)
		else
			v = v % 256
		end
		writeU8(a, v)
	end

	-- 三个职业等级（非 0 才加）
	local lv = num(cfg.levels, 12)
	for i = 0, 2 do
		local a = base + OFF_LEVELS + i
		local v = readU8(a)
		if v ~= 0 then
			writeU8(a, clamp(v + lv, 0, 255))
		end
	end

	-- XP 值 / 金币：仅原版档位（巴尔遗产）生效
	if tier == gel.TIER_VANILLA then
		if cinf ~= 0 and readU32(cinf + OFF_CINF_BONUS_XP) ~= 0 then
			local old = readU32(base + OFF_XPVALUE)
			if old ~= 0 then
				local xpCfg = type(cfg.xp) == "table" and cfg.xp or {}
				local mul = num(xpCfg.mul, 2)
				local add = num(xpCfg.add, 1000)
				writeU32(base + OFF_XPVALUE, math.floor(mul * old + add))
			end
		end

		if cinf ~= 0 and readU32(cinf + OFF_CINF_BONUS_GOLD) ~= 0 then
			local old = readU32(base + OFF_GOLD)
			if old ~= 0 then
				writeU32(base + OFF_GOLD, old + num(cfg.gold, 75))
			end
		end
	end
end

-- 线性式逆运算：v = floor(mul*x + add) → 取最近整数
local function invLinear(v, mul, add)
	if mul == 0 then
		return v
	end
	return math.floor((v - add) / mul + 0.5)
end

local function revertTier(base, sprite, tier, cinf)
	local cfg = getCfg(tier)
	if not cfg then
		return
	end

	local ea = readU8(sprite + SPRITE_EA_OFF)
	local big = ea > 6

	-- HP
	local hpCfg = type(cfg.hp) == "table" and cfg.hp or {}
	local grp = big and hpCfg.big or hpCfg.small
	grp = type(grp) == "table" and grp or {}
	local hpMul = num(grp.mul, big and 3 or 2)
	local hpAdd = num(grp.add, big and 80 or 20)
	local cur = readU16(base + OFF_HP)
	local max = readU16(base + OFF_MAXHP)
	local cur2 = clamp(invLinear(cur, hpMul, hpAdd), 1, HP_CAP)
	local max2 = clamp(invLinear(max, hpMul, hpAdd), 1, HP_CAP)
	if cur2 > max2 then
		cur2 = max2
	end
	writeU16(base + OFF_HP, cur2)
	writeU16(base + OFF_MAXHP, max2)

	-- AC
	local ac = num(cfg.ac, 11)
	writeU16(base + OFF_AC_NAT, (readU16(base + OFF_AC_NAT) + ac) % 65536)
	writeU16(base + OFF_AC_BASE, (readU16(base + OFF_AC_BASE) + ac) % 65536)

	-- THAC0
	local thac0 = num(cfg.thac0, 5)
	writeU8(base + OFF_THAC0, (readU8(base + OFF_THAC0) + thac0) % 256)

	-- 豁免：钳 0 模式下钳到上限；若遇到旧存档里原版回绕出的 251..255，
	-- 按原值 +5 取模可精确还原（这些值不可能是钳 0 模式自己写出的）
	local saves = num(cfg.saves, 5)
	local fix = gel.GetFixSaves()
	for i = 0, 4 do
		local a = base + OFF_SAVES + i
		local raw = readU8(a)
		local v
		if fix == 1 then
			if raw >= 251 then
				v = (raw + saves) % 256
			else
				v = clamp(raw + saves, 0, 255)
			end
		else
			v = (raw + saves) % 256
		end
		writeU8(a, v)
	end

	-- 等级
	local lv = num(cfg.levels, 12)
	for i = 0, 2 do
		local a = base + OFF_LEVELS + i
		local v = readU8(a)
		if v ~= 0 then
			writeU8(a, clamp(v - lv, 0, 255))
		end
	end

	-- XP 值 / 金币：仅原版档位（巴尔遗产）生效，与 applyTier 保持一致
	if tier == gel.TIER_VANILLA then
		if cinf ~= 0 and readU32(cinf + OFF_CINF_BONUS_XP) ~= 0 then
			local old = readU32(base + OFF_XPVALUE)
			if old ~= 0 then
				local xpCfg = type(cfg.xp) == "table" and cfg.xp or {}
				local mul = num(xpCfg.mul, 2)
				local add = num(xpCfg.add, 1000)
				writeU32(base + OFF_XPVALUE, clamp(invLinear(old, mul, add), 0, 4294967295))
			end
		end

		if cinf ~= 0 and readU32(cinf + OFF_CINF_BONUS_GOLD) ~= 0 then
			local old = readU32(base + OFF_GOLD)
			if old ~= 0 then
				local gold = num(cfg.gold, 75)
				writeU32(base + OFF_GOLD, clamp(old - gold, 0, 4294967295))
			end
		end
	end
end

-- 修复旧存档里已被原版写成 251..255 的 base 豁免（全部来自 0..4 的 -5 回绕）
local function repairWrappedSaves(base)
	for i = 0, 4 do
		local a = base + OFF_SAVES + i
		if readU8(a) >= 251 then
			writeU8(a, 0)
		end
	end
end

-- ---------------------------------------------------------------------------
-- 钩子回调（由 EEex_GenLuaCall 调用）
-- ---------------------------------------------------------------------------
local function onUnmarshalImpl(sprite, creBuf)
	local base = sprite + BASE_OFF

	-- 当前 HP（word，原版按有符号比较：<=0 直接跳过）
	local hpNow = readU16(base + OFF_HP)
	if hpNow == 0 or hpNow >= 0x8000 then
		return
	end

	local cinf = getCInfGame()
	local nightmareActive = (cinf ~= 0) and (readU32(cinf + OFF_CINF_NIGHTMARE) ~= 0)

	-- 原版适用性：nightmare 开着 且 满足 EA/xpValue 条件 且 flags 无 0x400000 位
	local desired = 0
	if nightmareActive then
		local ea = readU8(creBuf + CRE_EA_OFF)
		local xpVal = readU32(base + OFF_XPVALUE)
		local eligible = (ea > 31) or (ea == 5) or (xpVal == 0 and ea ~= 2)
		if eligible then
			local flags = readU32(base + OFF_FLAGS)
			if flags % 0x800000 >= 0x400000 then -- bit 22
				eligible = false
			end
		end
		if eligible then
			desired = resolveActiveTier()
		end
	end

	local existing = readU8(base + OFF_NIGHTMARE)
	if existing > gel.MAX_TIER then
		existing = gel.TIER_VANILLA -- 未知/不支持的档位：按原版（1）撤销
	end

	if existing == desired then
		-- 旧存档：已标成遗产 1 档但豁免仍是回绕值（251..255），加载时一并修正
		if desired ~= 0 and gel.GetFixSaves() == 1 then
			repairWrappedSaves(base)
		end
		return
	end

	if existing ~= 0 then
		revertTier(base, sprite, existing, cinf)
	end
	if desired ~= 0 then
		applyTier(base, sprite, desired, cinf)
	end
	writeU8(base + OFF_NIGHTMARE, desired)
end

function gsConfigIALegacy_OnUnmarshal(sprite, creBuf)
	local ok, err = pcall(onUnmarshalImpl, sprite, creBuf)
	if not ok then
		reportError("Unmarshal 钩子", err)
	end
end

-- ---------------------------------------------------------------------------
-- 钩子安装
-- ---------------------------------------------------------------------------
local function sigMatch(addr, sig)
	for i = 1, #sig do
		local ok, b = pcall(EEex_ReadU8, addr + i - 1)
		if not ok or b ~= sig[i] then
			return false
		end
	end
	return true
end

local function detectTarget()
	for _, key in ipairs({ "2.7", "2.6" }) do
		local t = TARGETS[key]
		if sigMatch(t.unmarshalEntry, t.unmarshalSig) then
			return key, t
		end
	end
	return nil, nil
end

local function withCodeProtection(what, fn)
	if type(EEex_DisableCodeProtection) == "function" then
		local ok, err = pcall(EEex_DisableCodeProtection)
		if not ok then
			note(what .. "：关代码保护失败：" .. tostring(err))
		end
	end
	local ok, err = pcall(fn)
	if type(EEex_EnableCodeProtection) == "function" then
		pcall(EEex_EnableCodeProtection)
	end
	if not ok then
		error(err, 0)
	end
end

local function installUnmarshalHook(t)
	withCodeProtection("Unmarshal 钩子", function()
		EEex_HookAfterRestoreWithLabels(t.unmarshalEntry, 0, 0, t.unmarshalPatchLen, {
			{ "manual_return", true },
			{ "gslegfix_unmarshal_continue", t.unmarshalExit },
		}, EEex_FlattenTable({
			{[[
				#MAKE_SHADOW_SPACE(80)
				mov qword ptr ss:[rsp+#SHADOW_SPACE_BOTTOM(-8)], rax
				mov qword ptr ss:[rsp+#SHADOW_SPACE_BOTTOM(-16)], rcx
				mov qword ptr ss:[rsp+#SHADOW_SPACE_BOTTOM(-24)], rdx
			]]},
			EEex_GenLuaCall("gsConfigIALegacy_OnUnmarshal", {
				["args"] = {
					function(off) return { "mov qword ptr ss:[rsp+#$(1)], rbx #ENDL", { off } } end,
					function(off) return { "mov qword ptr ss:[rsp+#$(1)], r12 #ENDL", { off } } end,
				},
			}),
			{[[
				call_error:
				mov rdx, qword ptr ss:[rsp+#SHADOW_SPACE_BOTTOM(-24)]
				mov rcx, qword ptr ss:[rsp+#SHADOW_SPACE_BOTTOM(-16)]
				mov rax, qword ptr ss:[rsp+#SHADOW_SPACE_BOTTOM(-8)]
				#DESTROY_SHADOW_SPACE
				#MANUAL_HOOK_EXIT(0)
				jmp #L(gslegfix_unmarshal_continue)
			]]},
		}))
	end)
end

local function installHooks()
	if gel.hooksInstalled then
		return
	end
	if type(EEex_HookAfterRestoreWithLabels) ~= "function"
		or type(EEex_GenLuaCall) ~= "function"
		or type(EEex_ReadU8) ~= "function"
		or type(EEex_WriteU8) ~= "function" then
		note("缺少钩子/内存 API，未安装")
		return
	end
	local key, t = detectTarget()
	if not t then
		note("未找到已知版本签名（BG2EE 2.7.3.0 / 2.6.6.0 都不匹配），钩子未安装")
		return
	end
	gel.versionKey = key
	gel.version = t

	local ok, err = pcall(installUnmarshalHook, t)
	if not ok then
		note("Unmarshal 钩子安装失败：" .. tostring(err))
		return
	end
	gel.hooksInstalled = true
	note("Unmarshal 钩子安装完成（" .. t.name .. "）")
end

local function onMainFileLoaded()
	if not loadConfig() then
		note("v" .. gel.VERSION .. " 配置无效，跳过初始化")
		return
	end
	installHooks()
	note(string.format("v%s 启动：修复豁免=%d", gel.VERSION, gel.GetFixSaves()))
end

if type(EEex_Menu_AddAfterMainFileLoadedListener) == "function" then
	EEex_Menu_AddAfterMainFileLoadedListener(onMainFileLoaded)
else
	print("[gsleg] 缺少 EEex_Menu_AddAfterMainFileLoadedListener，未初始化")
end
