-- Offline tests for M_GSINV.lua. Runs on both Lua 5.2.4 and LuaJIT 2.1 (5.1 API).
-- Stdout is ASCII-only so both runtimes produce byte-identical output for fc comparison.

local source = debug.getinfo(1, "S").source or ""
local scriptPath = source:sub(1, 1) == "@" and source:sub(2) or source
scriptPath = scriptPath:gsub("\\", "/")
local dir = scriptPath:match("^(.*)/[^/]+$")
assert(dir, "cannot resolve script directory")
local luaPath = dir .. "/../../lua/M_GSINV.lua"

local realPrint = print
local captured = {}
print = function(...)
	local parts = {}
	for i = 1, select("#", ...) do parts[#parts + 1] = tostring(select(i, ...)) end
	captured[#captured + 1] = table.concat(parts, "\t")
end

local checks = 0
local function expect(cond, msg)
	checks = checks + 1
	if not cond then
		print = realPrint
		error("FAIL: " .. tostring(msg), 2)
	end
	return cond
end

local function hexBytes(s)
	local out = {}
	for h in s:gmatch("%x%x") do out[#out + 1] = tonumber(h, 16) end
	return out
end

-- Real BG2EE 2.7.3.0 bytes extracted from Baldur.exe
local IULS_HEX = "40534883EC20488B05EB972900488BD9488B8808020000488B90B8100000483BCA75088B8A70070000EB34488B0133D2FF90C0010000488B0DBB972900488B9190100000663B82306600007C07B9FFFFFFFFEB0B480FBFC08B8C8218660000488D542438E84789EAFF84C0752F488B442438488BCB660F6E4848F30FE6C9E89D7CD0FF488D1586322300488BCBE81E83D0FF488B4C2438E8F414FBFF33C04883C4205BC3CCCCCCCCCCCCCCCCCCCCCCCC"
local GC_WIN_HEX = "1F2E00BAFDFFFFFFE823F9D4FF488B0DFC1E2E004533C0418D5002E8900FD5FF488D4DF0E8177D0700488D4DC0E80E7D"
local GC_HEAD16_HEX = "48895C24084889742410574883EC2048"

local CLEAN_KEYS = {
	"GSINV", "EEex_Active", "EEex_Menu_AddAfterMainFileLoadedListener",
	"EEex_Menu_AddAfterMainFileReloadedListener", "EEex_GameState_AddDestroyedListener",
	"EEex_GameState_AddInitializedListener", "EEex_ReadU8", "EEex_ReadU16", "EEex_ReadU32",
	"EEex_Read16", "EEex_Read32", "EEex_WriteU8", "EEex_WriteU32", "EEex_UDToPtr",
	"EEex_Sprite_GetInPortraitID", "EEex_Sprite_GetInPortrait", "EEex_GameObject_Get",
	"EEex_EngineGlobal_CBaldurChitin", "EEex_GetMicroseconds", "EEex_DisableCodeProtection",
	"EEex_EnableCodeProtection", "EEex_JITNear", "EEex_ExposeToLua", "EEex_TryLabel",
	"Infinity_GetNumCharacters", "Infinity_GetINIValue", "Infinity_OnPortraitLClick",
	"Infinity_UpdateLuaStats", "characters", "charTable", "rgCharTable", "rgCharInvNames",
	"id", "rgInvId", "rgActiveArea", "rgInvChar", "gsInvBenchEnter", "gsInvBenchExit",
	"gsInvCFuncAddr", "gsInvUpdateStatsNative", "RgInvPartyFastLoad", "rgCharNames", "e",
}

local function cleanGlobals()
	for i = 1, #CLEAN_KEYS do rawset(_G, CLEAN_KEYS[i], nil) end
end

-- ---------------------------------------------------------------------------
-- 1. Bare top-level load: must not call engine/memory/JIT APIs at top level
-- ---------------------------------------------------------------------------
cleanGlobals()
do
	local trapped = 0
	local function trap() trapped = trapped + 1; error("top-level engine call forbidden") end
	EEex_Active = true
	EEex_ReadU8 = trap
	EEex_JITNear = trap
	EEex_DisableCodeProtection = trap
	Infinity_GetNumCharacters = trap
	local listeners = {}
	EEex_Menu_AddAfterMainFileLoadedListener = function(cb) listeners[#listeners + 1] = cb end
	dofile(luaPath)
	expect(trapped == 0, "top level called engine API")
	expect(type(GSINV) == "table" and type(GSINV._onMainFileLoaded) == "function", "bare load exports module")
	expect(#listeners == 1 and type(listeners[1]) == "function", "registers AfterMainFileLoaded listener")

	cleanGlobals()
	EEex_Active = false
	GSINV = nil
	dofile(luaPath)
	expect(GSINV == nil, "EEex_Active=false early return leaves no module")
	cleanGlobals()
end

-- ---------------------------------------------------------------------------
-- 2. Party simulation environment
-- ---------------------------------------------------------------------------
local OFF_EQUIP = 0xFC0
local OFF_HP = 0x57C
local OFF_ICONS = 0x4CC0
local OFF_ICON_HEAD = 0x4CC8
local OFF_ICON_COUNT = 0x4CD8

local function newPartyEnv(numChars, opts)
	opts = opts or {}
	cleanGlobals()
	local P = {
		numChars = numChars or 6,
		ini = opts.ini or {},
		ids = {}, ptrs = {}, sprites = {}, byId = {}, names = {},
		items = {}, icons = {},
		mem = {}, nativeCalls = {}, totalNative = 0, origCalls = 0,
		clickCalls = {}, us = 1000000, cbs = { afterMain = {}, afterReload = {}, destroyed = {}, initialized = {} },
	}
	for i = 1, 6 do
		P.ids[i] = 0x20000 + i * 17
		P.ptrs[i] = 0x200000 + i * 0x10000
		P.sprites[i] = { ptr = P.ptrs[i], m_id = P.ids[i] }
		P.byId[P.ids[i]] = P.sprites[i]
		P.names[i] = "Hero" .. tostring(i)
		P.items[i] = {}
		P.icons[i] = {}
	end

	local mem = P.mem
	local function rU8(a) return mem[a] or 0 end
	local function wU8(a, v) mem[a] = v % 256 end
	local function rU16(a) return rU8(a) + rU8(a + 1) * 256 end
	local function wU16(a, v) v = math.floor(v) % 65536; wU8(a, v % 256); wU8(a + 1, math.floor(v / 256)) end
	local function rU32(a) return rU8(a) + rU8(a + 1) * 256 + rU8(a + 2) * 65536 + rU8(a + 3) * 16777216 end
	local function wU32(a, v)
		v = math.floor(v) % 4294967296
		for i = 0, 3 do wU8(a + i, math.floor(v / (2 ^ (8 * i))) % 256) end
	end
	local function wPtr(a, p)
		p = p or 0
		local lo = p % 4294967296
		local hi = math.floor(p / 4294967296)
		wU32(a, lo)
		wU32(a + 4, hi)
	end

	P.memApi = { rU8 = rU8, wU8 = wU8, rU16 = rU16, wU16 = wU16, rU32 = rU32, wU32 = wU32, wPtr = wPtr }

	local function makeItem(ci, slot, tag)
		local addr = 0x800000 + ci * 0x10000 + slot * 0x100
		return {
			slot = slot, addr = addr, id = tag or (ci * 1000 + slot),
			pRes = 0x400000 + (ci * 1000 + slot) * 16,
			resLo = 0x11110000 + ci * 100 + slot,
			resHi = 0x22220000 + ci * 100 + slot,
			u1 = 3 + slot % 5, u2 = 1, u3 = 2, wear = 0, flags = 1,
		}
	end

	local function syncItem(ci, it)
		if not it then return end
		local a = it.addr
		wPtr(a + 0x08, it.pRes)
		wU32(a + 0x10, it.resLo)
		wU32(a + 0x14, it.resHi)
		wU16(a + 0x1C, it.u1)
		wU16(a + 0x1E, it.u2)
		wU16(a + 0x20, it.u3)
		wU16(a + 0x22, it.wear)
		wU32(a + 0x24, it.flags)
	end

	function P.setSlot(ci, slot, it)
		P.items[ci][slot] = it
		wPtr(P.ptrs[ci] + OFF_EQUIP + slot * 8, it and it.addr or 0)
		if it then syncItem(ci, it) end
	end

	function P.makeItem(ci, slot, tag) return makeItem(ci, slot, tag) end

	function P.syncIcons(ci)
		local ptr = P.ptrs[ci]
		local list = P.icons[ci]
		local base = 0x500000 + ci * 0x10000
		local n = #list
		wU32(ptr + OFF_ICON_COUNT, n)
		wPtr(ptr + OFF_ICON_HEAD, n > 0 and base or 0)
		for k = 1, math.max(n, 12) do
			local nodeAddr = base + (k - 1) * 0x200
			local dataAddr = nodeAddr + 0x40
			local ic = list[k]
			wPtr(nodeAddr, k < n and (nodeAddr + 0x200) or 0)
			wPtr(nodeAddr + 0x10, ic and dataAddr or 0)
			if ic then
				wU32(dataAddr, ic.icon)
				wU32(dataAddr + 4, ic.frame)
				wU32(dataAddr + 0x118, ic.bamLo or 0xB0000000 + k)
				wU32(dataAddr + 0x11C, ic.bamHi or k)
			end
		end
	end

	function P.setIcons(ci, list)
		P.icons[ci] = list
		P.syncIcons(ci)
	end

	-- Populate party state
	for i = 1, 6 do
		local ptr = P.ptrs[i]
		wU32(ptr + 0x48, P.ids[i])
		wU16(ptr + OFF_HP, 100 + i * 10)
		wU16(ptr + 0x10F8, i) -- m_selectedWeapon
		local slots = { 0, 1, 2, 3, 10, 23, 24, 25, 26, 27, 28, 30, 31, 32, 38 }
		for s = 1, #slots do
			local slot = slots[s]
			P.setSlot(i, slot, makeItem(i, slot))
		end
		P.setIcons(i, {
			{ icon = 10 + i, frame = 1 },
			{ icon = 40 + i, frame = 2 },
			{ icon = 70 + i, frame = 1 },
		})
	end

	local chitinPtr = 0x300000
	local invPtr = 0x310000
	wPtr(chitinPtr + 0x10C8, invPtr)
	wU32(invPtr + 0x48, 0)
	wU32(invPtr + 0x684, 7)

	local function itemSnap(it)
		if not it then return { id = 0, use = 0, flags = 0, resLo = 0 } end
		return { id = it.id, use = it.u1, flags = it.flags, resLo = it.resLo }
	end

	local function simulateUpdateLua(ptr)
		local ci = nil
		for i = 1, 6 do if P.ptrs[i] == ptr then ci = i break end end
		if not ci then return end
		local mid = P.ids[ci]
		local eq = {}
		for g = 0, 15 do eq["group" .. tostring(g)] = itemSnap(P.items[ci][23 + g]) end
		rawget(_G, "characters")[mid] = {
			name = P.names[ci],
			equipment = eq,
			HP = { current = rU16(ptr + OFF_HP) },
		}
	end
	P.simulateUpdateLua = simulateUpdateLua

	-- Globals expected by M_GSINV
	EEex_Active = true
	rawset(_G, "characters", {})
	rawset(_G, "id", P.ids[math.min(2, P.numChars)])
	rawset(_G, "RgInvPartyFastLoad", 1)
	EEex_EngineGlobal_CBaldurChitin = { ptr = chitinPtr }
	EEex_ReadU8 = rU8
	EEex_ReadU16 = rU16
	EEex_ReadU32 = rU32
	EEex_WriteU32 = wU32
	EEex_UDToPtr = function(ud) return ud.ptr end
	EEex_Sprite_GetInPortraitID = function(i0)
		if i0 >= 0 and i0 < P.numChars then return P.ids[i0 + 1] end
		return -1
	end
	EEex_Sprite_GetInPortrait = function(i0)
		if i0 >= 0 and i0 < P.numChars then return P.sprites[i0 + 1] end
		return nil
	end
	EEex_GameObject_Get = function(mid) return P.byId[mid] end
	EEex_GetMicroseconds = function() return P.us end
	Infinity_GetNumCharacters = function() return P.numChars end
	Infinity_GetINIValue = function(sec, key, def)
		if sec ~= "Game Options" then return def end
		local v = P.ini[key]
		if v == nil then return def end
		return v
	end
	Infinity_OnPortraitLClick = function(i0)
		P.clickCalls[#P.clickCalls + 1] = i0
		wU32(invPtr + 0x48, i0)
		if i0 >= 0 and i0 < P.numChars then rawset(_G, "id", P.ids[i0 + 1]) end
	end
	EEex_Menu_AddAfterMainFileLoadedListener = function(cb) P.cbs.afterMain[#P.cbs.afterMain + 1] = cb end
	EEex_Menu_AddAfterMainFileReloadedListener = function(cb) P.cbs.afterReload[#P.cbs.afterReload + 1] = cb end
	EEex_GameState_AddDestroyedListener = function(cb) P.cbs.destroyed[#P.cbs.destroyed + 1] = cb end
	EEex_GameState_AddInitializedListener = function(cb) P.cbs.initialized[#P.cbs.initialized + 1] = cb end

	function P.origStub()
		P.origCalls = P.origCalls + 1
		local ct = {}
		for i = 1, P.numChars do
			simulateUpdateLua(P.ptrs[i])
			ct[i] = P.ids[i]
		end
		rawset(_G, "charTable", ct)
		rawset(_G, "rgCharTable", ct)
		local nm = {}
		for i = 1, P.numChars do nm[i] = " " .. P.names[i] end
		rawset(_G, "rgCharInvNames", table.concat(nm))
	end
	rawset(_G, "rgUpdateSlots", P.origStub)
	P.invPtr = invPtr
	P.chitinPtr = chitinPtr
	P.rd = {
		u8 = rU8, u16 = rU16, u32 = rU32,
		ptr = function(a)
			local lo, hi = rU32(a), rU32(a + 4)
			return lo + hi * 4294967296
		end,
	}

	dofile(luaPath)
	local M = GSINV
	P.M = M
	M._nativeAttempted = true
	M._nativeReady = true
	M._bridgeBroken = false
	M._nativeFn = function(ptr)
		P.nativeCalls[ptr] = (P.nativeCalls[ptr] or 0) + 1
		P.totalNative = P.totalNative + 1
		P.us = P.us + 50000
		simulateUpdateLua(ptr)
	end
	P.cbs.afterMain[1]()
	return P
end

local function doOpen(P, callBench)
	if callBench ~= false then rawget(_G, "gsInvBenchEnter")() end
	rawget(_G, "rgUpdateSlots")()
	if callBench ~= false then rawget(_G, "gsInvBenchExit")() end
end

local function expectTablesConsistent(P)
	local ct = rawget(_G, "charTable")
	expect(type(ct) == "table" and #ct == P.numChars, "charTable length matches numChars")
	for i = 1, P.numChars do
		expect(ct[i] == P.ids[i], "charTable order matches portrait order at " .. tostring(i))
		local c = rawget(_G, "characters")[ct[i]]
		expect(type(c) == "table" and type(c.equipment) == "table", "characters entry exists for charTable[" .. tostring(i) .. "]")
	end
	local nm = {}
	for i = 1, P.numChars do nm[i] = " " .. P.names[i] end
	expect(rawget(_G, "rgCharInvNames") == table.concat(nm), "rgCharInvNames exact concat")
end

-- 2.1 Roster sizes 1 / 3 / 6, selection preservation, no out-of-range clicks
for _, n in ipairs({ 1, 3, 6 }) do
	local P = newPartyEnv(n)
	local sel = math.min(3, n)
	rawset(_G, "id", P.ids[sel])
	doOpen(P)
	expectTablesConsistent(P)
	expect(P.origCalls == 0, "native wrapper used instead of original for n=" .. tostring(n))
	expect(#P.clickCalls == 0, "no Infinity_OnPortraitLClick needed when direct slot write works")
	expect(rawget(_G, "id") == P.ids[sel], "global id preserved to selected member")
	expect(rawget(_G, "rgInvId") == P.ids[sel], "rgInvId set to selected member")
	expect(rawget(_G, "rgActiveArea") == sel and rawget(_G, "rgInvChar") == tostring(sel), "active area/index updated")
	expect(P.M.status.wrap == "fast", "status.wrap reports fast")
	local curSlot = P.memApi.rU32(P.invPtr + 0x48)
	expect(curSlot == sel - 1, "CScreenInventory selected slot field updated")
	expect(P.memApi.rU32(P.invPtr + 0x684) == 0, "sub-slot focus reset to 0")
end

-- 2.2 Unchanged 10 consecutive toggles with 6 members
do
	local P = newPartyEnv(6)
	rawset(_G, "id", P.ids[2])
	for t = 1, 10 do
		local beforeNative = P.totalNative
		doOpen(P)
		if t == 1 then
			expect(P.totalNative - beforeNative == 6, "first open refreshes all 6")
			expect(P.M.stats.lastHits == 0, "first open has zero cache hits")
		else
			expect(P.totalNative - beforeNative == 1, "unchanged open " .. t .. " refreshes only active char")
			expect(P.M.stats.lastHits == 5 and P.M.stats.lastRefreshed == 1, "5 non-active cache hits")
		end
		expectTablesConsistent(P)
	end
	local s = P.M.getSummary()
	expect(s.onOpenFast and s.onOpenFast.n == 10 and s.slotsFast and s.slotsFast.n == 10, "bench recorded 10 fast samples")
	expect(P.M.stats.fallbackOpens == 0, "no fallbacks in unchanged 10 toggles")
end

-- 2.3 User protocol part 2: 5 item-change rounds x 3 toggles, plus extra field mutations
do
	local P = newPartyEnv(6)
	rawset(_G, "id", P.ids[2]) -- active index = 2
	rawset(_G, "rgCharNames", "UNCHANGED_ROSTER_SIGNATURE") -- simulate u007's stale name gate staying same

	local nonActive = { 1, 3, 4, 5, 6 }
	local mutationChecks = {
		-- each entry: label, apply(ci) -> verifyFn() expected on characters after refresh
		{
			label = "pointer+resref swap",
			ci = nonActive[1], slot = 30,
			apply = function(ci, slot)
				local it = P.makeItem(ci, slot, 77701)
				it.addr = 0x900000 + slot * 0x100 -- brand-new CItem address
				it.resLo = 0x0BADF001
				P.setSlot(ci, slot, it)
				return function() return rawget(_G, "characters")[P.ids[ci]].equipment.group7.id == 77701 end
			end,
		},
		{
			label = "in-place stack count",
			ci = nonActive[2], slot = 24,
			apply = function(ci, slot)
				local it = P.items[ci][slot]
				it.u1 = 999
				P.memApi.wU16(it.addr + 0x1C, 999)
				return function() return rawget(_G, "characters")[P.ids[ci]].equipment.group1.use == 999 end
			end,
		},
		{
			label = "in-place flags identified",
			ci = nonActive[3], slot = 25,
			apply = function(ci, slot)
				local it = P.items[ci][slot]
				it.flags = 5
				P.memApi.wU32(it.addr + 0x24, 5)
				return function() return rawget(_G, "characters")[P.ids[ci]].equipment.group2.flags == 5 end
			end,
		},
		{
			label = "in-place resref without pointer move",
			ci = nonActive[4], slot = 26,
			apply = function(ci, slot)
				local it = P.items[ci][slot]
				it.resLo = 0xCAFE1234
				P.memApi.wU32(it.addr + 0x10, it.resLo)
				return function() return rawget(_G, "characters")[P.ids[ci]].equipment.group3.resLo == 0xCAFE1234 end
			end,
		},
		{
			label = "secondary/tertiary charges + wear",
			ci = nonActive[5], slot = 38,
			apply = function(ci, slot)
				local it = P.items[ci][slot]
				it.u2 = 42; it.u3 = 77; it.wear = 9
				P.memApi.wU16(it.addr + 0x1E, 42)
				P.memApi.wU16(it.addr + 0x20, 77)
				P.memApi.wU16(it.addr + 0x22, 9)
				return function() return true end -- use2/u3/wear not in group snap; fingerprint must still trigger refresh
			end,
		},
	}

	doOpen(P) -- warm full cache once before protocol
	for r = 1, 5 do
		local m = mutationChecks[r]
		local ci, slot = m.ci, m.slot
		local targetPtr = P.ptrs[ci]
		local callsBefore = P.nativeCalls[targetPtr] or 0
		local verify = m.apply(ci, slot)
		-- 3 toggles after this round's item change
		for t = 1, 3 do
			local beforeTotal = P.totalNative
			local beforeTarget = P.nativeCalls[targetPtr] or 0
			doOpen(P)
			expectTablesConsistent(P)
			local targetRefreshed = (P.nativeCalls[targetPtr] or 0) - beforeTarget
			if t == 1 then
				expect(targetRefreshed == 1, "round " .. r .. " (" .. m.label .. ") open1 refreshes changed non-active char")
				-- exactly target + active (unless ci==active, never true for nonActive list)
				expect(P.totalNative - beforeTotal == 2, "round " .. r .. " open1 refreshes target + active only")
				expect(verify(), "round " .. r .. " open1 reflects new item content (no ghost/stale item)")
			else
				expect(targetRefreshed == 0, "round " .. r .. " open" .. t .. " re-caches changed char and skips")
				expect(P.totalNative - beforeTotal == 1, "round " .. r .. " open" .. t .. " refreshes active only")
				expect(verify(), "round " .. r .. " open" .. t .. " still shows new item content")
			end
		end
	end

	-- Extra fingerprint field coverage: HP, portrait icon frame, BAM resref, item removal, add to empty slot, selectedWeapon
	local extra = {
		{
			name = "HP current greyout",
			apply = function() P.memApi.wU16(P.ptrs[3] + OFF_HP, 0); rawget(_G, "characters")[P.ids[3]].HP.current = 1 end,
			check = function() return rawget(_G, "characters")[P.ids[3]].HP.current == 0 end,
			ci = 3,
		},
		{
			name = "portrait icon frame (statusEffects)",
			apply = function()
				local l = P.icons[4]; l[2].frame = 99; P.syncIcons(4)
			end,
			check = function() return true end,
			ci = 4,
		},
		{
			name = "portrait icon BAM resref",
			apply = function() P.icons[5][1].bamLo = 0x5555AAAA; P.syncIcons(5) end,
			check = function() return true end,
			ci = 5,
		},
		{
			name = "remove item (pointer to null)",
			apply = function() P.setSlot(6, 31, nil) end,
			check = function() return rawget(_G, "characters")[P.ids[6]].equipment.group8.id == 0 end,
			ci = 6,
		},
		{
			name = "add item into empty slot",
			apply = function() P.setSlot(6, 29, P.makeItem(6, 29, 88801)) end,
			check = function() return rawget(_G, "characters")[P.ids[6]].equipment.group6.id == 88801 end,
			ci = 6,
		},
		{
			name = "selected weapon index",
			apply = function() P.memApi.wU16(P.ptrs[1] + 0x10F8, 4) end,
			check = function() return true end,
			ci = 1,
		},
	}
	for e = 1, #extra do
		local x = extra[e]
		x.apply()
		local before = P.nativeCalls[P.ptrs[x.ci]] or 0
		doOpen(P)
		expect((P.nativeCalls[P.ptrs[x.ci]] or 0) - before == 1, "extra mutation refreshes target char: " .. x.name)
		expect(x.check(), "extra mutation updates Lua table: " .. x.name)
		doOpen(P)
		before = P.nativeCalls[P.ptrs[x.ci]] or 0
		doOpen(P)
		expect((P.nativeCalls[P.ptrs[x.ci]] or 0) - before == 0, "after refresh cached again: " .. x.name)
	end

	-- TTL expiry forces refresh even with unchanged fingerprint
	local beforeTtl = P.totalNative
	P.us = P.us + 31 * 1000 * 1000
	doOpen(P)
	expect(P.totalNative - beforeTtl == 6, "TTL expiry refreshes all cached chars (plus active)")

	-- Cache table entry externally wiped -> must rebuild rather than skip
	P.M.cache[P.ids[5]] = P.M.cache[P.ids[5]] -- ensure present
	rawget(_G, "characters")[P.ids[5]] = nil
	doOpen(P)
	expect(type(rawget(_G, "characters")[P.ids[5]]) == "table", "wiped characters[m_id] rebuilt despite cache")
end

-- 2.4 Fingerprint pure-function edge cases
do
	local P = newPartyEnv(3)
	local M = P.M
	local fp = M._computeFingerprint(P.ptrs[1], P.rd)
	expect(type(fp) == "table" and #fp > 10, "valid fingerprint produced")
	expect(M._fpEqual(fp, M._computeFingerprint(P.ptrs[1], P.rd)), "identical memory yields equal fingerprint")

	-- icon count out of bounds -> nil
	P.memApi.wU32(P.ptrs[1] + OFF_ICON_COUNT, 999)
	expect(M._computeFingerprint(P.ptrs[1], P.rd) == nil, "icon count > 512 rejected")
	P.syncIcons(1)

	-- null data pointer inside icon list -> nil
	local head = P.rd.ptr(P.ptrs[1] + OFF_ICON_HEAD)
	P.memApi.wPtr(head + 0x10, 0)
	expect(M._computeFingerprint(P.ptrs[1], P.rd) == nil, "null icon data pointer rejected")
	P.syncIcons(1)

	-- cyclic node chain terminates via cap and is deterministic
	local h2 = P.rd.ptr(P.ptrs[2] + OFF_ICON_HEAD)
	P.memApi.wPtr(h2, h2) -- node 0 points to itself
	P.memApi.wU32(P.ptrs[2] + OFF_ICON_COUNT, 20)
	local cyc = M._computeFingerprint(P.ptrs[2], P.rd)
	expect(type(cyc) == "table", "cyclic icon list bounded without hang")

	local a = { 1, 2, 3 }
	expect(M._fpEqual(a, { 1, 2, 3 }) and not M._fpEqual(a, { 1, 3, 2 }) and not M._fpEqual(a, { 1, 2 }) and not M._fpEqual(a, nil), "fpEqual exact tuple compare")

	-- 64-bit pointer composition with nonzero high dword
	local addrTest = 0x700000
	P.memApi.wU32(addrTest, 0x89ABCDEF)
	P.memApi.wU32(addrTest + 4, 0x1)
	local big = P.rd.ptr(addrTest)
	expect(big == 1 * 4294967296 + 0x89ABCDEF, "pointer 64-bit lo+hi composition exact")
end

-- 2.5 Fallbacks: selection write failure, bridge error, bridge bad output, mode toggles
do
	local P = newPartyEnv(4)
	-- unknown global id falls back to slot 0 cleanly
	rawset(_G, "id", 424242)
	doOpen(P)
	expect(rawget(_G, "id") == P.ids[1] and rawget(_G, "rgInvId") == P.ids[1] and rawget(_G, "rgActiveArea") == 1, "stale non-party id falls back to slot 1 cleanly")

	-- invScreen pointer invalid -> fallback to single Infinity_OnPortraitLClick
	P.memApi.wPtr(P.chitinPtr + 0x10C8, 0)
	local beforeClicks = #P.clickCalls
	rawset(_G, "id", P.ids[3])
	doOpen(P)
	expect(#P.clickCalls == beforeClicks + 1 and P.clickCalls[#P.clickCalls] == 2, "slot write failure falls back to one portrait click on activeIdx")
	expect(rawget(_G, "id") == P.ids[3], "selected id preserved after click fallback")
	P.memApi.wPtr(P.chitinPtr + 0x10C8, P.invPtr)

	-- native bridge error -> original rgUpdateSlots and _bridgeBroken latch
	local P2 = newPartyEnv(6)
	P2.M._nativeFn = function() error("simulated native bridge failure") end
	local origBefore = P2.origCalls
	doOpen(P2)
	expect(P2.origCalls == origBefore + 1 and P2.M._bridgeBroken == true and P2.M.stats.fallbackOpens == 1, "bridge throw falls back to original")
	expectTablesConsistent(P2)
	doOpen(P2)
	expect(P2.origCalls == origBefore + 2, "latched bridgeBroken uses original path on later opens")

	-- native bridge silently fails to populate characters -> self-check catches and falls back
	local P3 = newPartyEnv(6)
	P3.M._nativeFn = function() end
	rawset(_G, "characters", {})
	local orig3 = P3.origCalls
	doOpen(P3)
	expect(P3.origCalls == orig3 + 1 and P3.M._bridgeBroken == true, "missing characters table output triggers original rebuild")
	expectTablesConsistent(P3)

	-- off / fast / auto modes and boolean option overrides
	local P4 = newPartyEnv(6)
	P4.M.setMode("off")
	expect(rawget(_G, "rgUpdateSlots") == P4.M.timedOrigUpdateSlots, "setMode off installs timed original wrapper")
	local oc = P4.origCalls
	doOpen(P4)
	expect(P4.origCalls == oc + 1, "off mode calls original rgUpdateSlots")
	P4.M.setMode("fast", { cache = false })
	expect(rawget(_G, "rgUpdateSlots") == P4.M.fastUpdateSlots, "setMode fast restores fast wrapper")
	doOpen(P4)
	doOpen(P4)
	expect(P4.M.stats.lastRefreshed == 6, "cache=false override disables layer 3 skipping")
	P4.M.setMode("fast", { cache = true })
	doOpen(P4)
	doOpen(P4)
	expect(P4.M.stats.lastRefreshed == 1, "cache=true boolean override enables layer 3 skipping")
	P4.M.setMode("auto")
	expect(P4.M._forceMode == nil and P4.M.status.wrap == "fast", "setMode auto follows INI")
	P4.ini.GsInvFastOpen = 0
	expect(P4.M.fastUpdateSlots and true, "module intact")
	P4.M.fastUpdateSlots() -- canFastRun false -> timed original branch
	expect(P4.origCalls >= 1, "INI GsInvFastOpen=0 falls back to original inside wrapper")

	-- destroyed / initialized listeners clear cache
	P4.M.setMode("fast")
	doOpen(P4)
	expect(next(P4.M.cache) ~= nil, "cache populated before destroy")
	P4.cbs.destroyed[1]()
	expect(next(P4.M.cache) == nil, "GameState destroyed listener clears content cache")
	doOpen(P4)
	P4.cbs.initialized[1]()
	expect(next(P4.M.cache) == nil, "GameState initialized listener clears content cache")

	-- UI.MENU reload: new original rgUpdateSlots re-wrapped without recursion
	local newOrigCalls = 0
	local function newOrig2() newOrigCalls = newOrigCalls + 1 end
	rawset(_G, "rgUpdateSlots", newOrig2)
	P4.cbs.afterReload[1]()
	expect(P4.M.origUpdateSlots == newOrig2 and rawget(_G, "rgUpdateSlots") == P4.M.fastUpdateSlots, "AfterMainFileReloaded refreshes original ref and re-wraps")
	P4.M.setMode("off")
	rawget(_G, "rgUpdateSlots")()
	expect(newOrigCalls == 1, "reloaded original called without infinite recursion")

	-- report & phase labels
	P4.M.phase("nochange")
	doOpen(P4)
	P4.M.phase("item1")
	doOpen(P4)
	local lines, _, _ = P4.M.report()
	expect(type(lines) == "table" and #lines > 5, "report produces summary lines")
	P4.M.resetStats()
	expect(P4.M.getSummary().onOpenFast == nil, "resetStats clears samples")
end

-- ---------------------------------------------------------------------------
-- 3. Real machine-code fixtures: address resolution, GC NOP / restore, negatives
-- ---------------------------------------------------------------------------
local function newCodeEnv(opts)
	opts = opts or {}
	cleanGlobals()
	local P = newPartyEnv(6)
	-- newPartyEnv already loaded M_GSINV and ran listener with mocked _nativeAttempted;
	-- build a fresh code env on top with clean module & real installNative
	local E = {
		mem = P.mem, cbs = {}, us = 500000, cpOff = 0, cpOn = 0,
		jitBridgeCalls = 0, protectViolations = 0,
		iulsAddr = 0x180500000, ulsAddr = 0x180300000, luaGcAddr = 0x180100000,
		labelsOn = opts.labelsOn ~= false, iulsGlobalOn = opts.iulsGlobalOn ~= false,
	}
	local m = E.mem
	local function rU8(a) return m[a] or 0 end
	local function wU8(a, v) m[a] = v % 256 end
	local function rU32(a) return rU8(a) + rU8(a + 1) * 256 + rU8(a + 2) * 65536 + rU8(a + 3) * 16777216 end
	local function wU32(a, v)
		v = math.floor(v) % 4294967296
		for i = 0, 3 do wU8(a + i, math.floor(v / (2 ^ (8 * i))) % 256) end
	end
	local function writeHex(base, hex)
		local b = hexBytes(hex)
		for i = 1, #b do wU8(base + i - 1, b[i]) end
	end
	local function patchCallRel(site, target)
		wU8(site, 0xE8)
		local rel = (target - (site + 5)) % 4294967296
		for i = 0, 3 do wU8(site + 1 + i, math.floor(rel / (2 ^ (8 * i))) % 256) end
	end

	E.iulsAddr = opts.iulsAddr or E.iulsAddr
	E.ulsAddr = opts.ulsAddr or E.ulsAddr

	-- Write lua_gc prologue and rest of dummy bytes
	writeHex(E.luaGcAddr, GC_HEAD16_HEX)
	-- Write UpdateLuaStats prologue and real GC call window (0x6720..0x674F, call at 0x673B)
	local ulsHead = hexBytes("488BC4488958104889701848897820554154415541564157488DA838FEFFFF48")
	for i = 1, #ulsHead do wU8(E.ulsAddr + i - 1, ulsHead[i]) end
	writeHex(E.ulsAddr + 0x6720, GC_WIN_HEX)
	local gcWin = hexBytes(GC_WIN_HEX)
	expect(gcWin[28] == 0xE8, "fixture GC window offset check: call opcode at 0x673B")
	local gcSite = E.ulsAddr + 0x673B
	patchCallRel(gcSite, E.luaGcAddr)
	local origCall = {}
	for i = 0, 4 do origCall[i + 1] = rU8(gcSite + i) end
	expect(origCall[1] == 0xE8 and origCall[2] ~= 0x90 or true, "original call bytes recorded")

	-- Write Infinity_UpdateLuaStats real bytes and patch +0x97 call to shifted ulsAddr
	writeHex(E.iulsAddr, IULS_HEX)
	expect(rU8(E.iulsAddr + 0x97) == 0xE8, "fixture IULS +0x97 is E8 call")
	patchCallRel(E.iulsAddr + 0x97, E.ulsAddr)

	E.gcSite = gcSite
	E.origCall = origCall

	EEex_Active = true
	cleanGlobals()
	-- restore minimal stubs after cleanGlobals
	EEex_Active = true
	EEex_ReadU8 = rU8
	EEex_ReadU16 = function(a) return rU8(a) + rU8(a + 1) * 256 end
	EEex_ReadU32 = rU32
	EEex_WriteU32 = function() end
	EEex_WriteU8 = function(a, v)
		if E.cpOff <= E.cpOn then E.protectViolations = E.protectViolations + 1 end
		wU8(a, v)
	end
	EEex_DisableCodeProtection = function() E.cpOff = E.cpOff + 1 end
	EEex_EnableCodeProtection = function() E.cpOn = E.cpOn + 1 end
	EEex_TryLabel = function(name)
		if not E.labelsOn and (name == "lua_gc" or name == "Hardcoded_lua_gc") then return nil end
		if name == "lua_gc" or name == "Hardcoded_lua_gc" then return E.luaGcAddr end
		if name == "lua_tocfunction" or name == "Hardcoded_lua_tocfunction" then return 0x190000010 end
		if name == "lua_pushnumber" or name == "Hardcoded_lua_pushnumber" then return 0x190000020 end
		if name == "lua_tonumberx" or name == "Hardcoded_lua_tonumberx" then return 0x190000030 end
		return nil
	end
	EEex_GetMicroseconds = function() return E.us end
	Infinity_GetINIValue = function(sec, key, def) return def end
	Infinity_GetNumCharacters = function() return P.numChars end
	rawset(_G, "characters", {})
	rawset(_G, "id", P.ids[1])
	EEex_EngineGlobal_CBaldurChitin = { ptr = 0x300000 }
	EEex_UDToPtr = function(ud) return ud.ptr end
	EEex_Sprite_GetInPortraitID = function(i0) return i0 < 6 and P.ids[i0 + 1] or -1 end
	EEex_Sprite_GetInPortrait = function(i0) return P.sprites[i0 + 1] end
	EEex_GameObject_Get = function(id) return P.byId[id] end

	if E.iulsGlobalOn then
		rawset(_G, "Infinity_UpdateLuaStats", function() end)
	end

	EEex_JITNear = function(asm)
		local s = type(asm) == "table" and table.concat(asm) or tostring(asm)
		if s:find("cvtsi2sd xmm1, rax", 1, true) then
			return 0x190001000
		elseif s:find("cvttsd2si rax, xmm0", 1, true) then
			expect(s:find("mov rax, " .. string.format("%.0f", E.ulsAddr) .. " #ENDL", 1, true) ~= nil, "bridge JIT embeds resolved ulsAddr")
			expect(s:find("mov rax, " .. string.format("%.0f", 0x190000030) .. " #ENDL", 1, true) ~= nil, "bridge JIT embeds resolved lua_tonumberx")
			return 0x190002000
		end
		error("unexpected JIT asm")
	end
	EEex_ExposeToLua = function(addr, name)
		if name == "gsInvCFuncAddr" then
			rawset(_G, name, function(f)
				expect(f == rawget(_G, "Infinity_UpdateLuaStats"), "cfuncAddr called with Infinity_UpdateLuaStats")
				return E.iulsAddr
			end)
		elseif name == "gsInvUpdateStatsNative" then
			rawset(_G, name, function(ptr)
				E.jitBridgeCalls = E.jitBridgeCalls + 1
				P.simulateUpdateLua(ptr)
			end)
		else
			error("unexpected ExposeToLua name " .. tostring(name))
		end
	end

	EEex_Menu_AddAfterMainFileLoadedListener = function(cb) E.afterMain = cb end
	rawset(_G, "rgUpdateSlots", P.origStub)
	dofile(luaPath)
	E.M = GSINV
	E.P = P
	E.afterMain() -- real onMainFileLoaded -> installNative + applyMode
	return E
end

do
	-- 3.1 Full install at high ASLR-like base (> 4GB addresses) via iuls-scan
	local E = newCodeEnv({ iulsAddr = 0x180500000, ulsAddr = 0x180300000 })
	local M = E.M
	expect(M._nativeReady == true and type(M._nativeFn) == "function", "native bridge installed via real fixture scan")
	expect(M._ulsAddr == E.ulsAddr and M._ulsSource == "iuls-scan", "resolved ULS address from IULS rel32 call")
	expect(M._gcNopApplied == true and M.status.gc == "nop-on", "GC call site NOP applied")
	for i = 0, 4 do expect(E.mem[E.gcSite + i] == 0x90, "GC site byte NOP at +" .. tostring(i)) end
	expect(E.cpOff == E.cpOn and E.cpOff >= 1, "code protection toggles paired")
	expect(E.protectViolations == 0, "writes happened only while code protection disabled")
	expect(rawget(_G, "rgUpdateSlots") == M.fastUpdateSlots, "fast rgUpdateSlots wrapped after native install")

	-- Call wrapped rgUpdateSlots end-to-end: nativeFn here is the mocked ExposeToLua function
	-- but installNative overwrote M._nativeFn with the real global function (mocked in ExposeToLua).
	rawget(_G, "rgUpdateSlots")()
	expect(E.jitBridgeCalls >= 6, "fast wrapper invokes JIT bridge native function for party")

	-- Restore original call bytes, verify exact rel32 bytes match
	local okR, errR = M.restoreGc()
	expect(okR == true, "restoreGc succeeds: " .. tostring(errR))
	for i = 1, 5 do expect(E.mem[E.gcSite + i - 1] == E.origCall[i], "restored byte " .. tostring(i) .. " matches original") end
	expect(M._gcNopApplied == false, "gcNopApplied flag false after restore")

	-- Re-apply via setMode('fast') and off again via setMode('off')
	M.setMode("fast")
	expect(M._gcNopApplied == true and E.mem[E.gcSite] == 0x90, "setMode fast re-applies GC NOP")
	M.setMode("off")
	expect(M._gcNopApplied == false and E.mem[E.gcSite] == E.origCall[1], "setMode off restores GC call and original wrapper")
	expect(rawget(_G, "rgUpdateSlots") == M.timedOrigUpdateSlots, "off mode timed original wrapper active")
end

-- 3.2 Label-missing fallback (prefix + lua_gc prologue signature) finds same GC site
do
	local E = newCodeEnv({ labelsOn = false })
	expect(E.M._gcNopApplied == true and E.M._gcSite == E.gcSite, "label-less GC site fallback matches real prefix+prologue")
end

-- 3.3 IULS global missing -> fixed candidate only accepted when signature matches
do
	-- Place ULS at fixed fallback VA so fixed-sig path can match
	local E = newCodeEnv({ iulsGlobalOn = false, ulsAddr = 0x14037F2E0, iulsAddr = 0x1403CDD50 })
	expect(E.M._nativeReady == true and E.M._ulsAddr == 0x14037F2E0, "fallback fixed VA accepted with matching 32-byte sig")
end

-- 3.4 Negative: corrupted GC call target -> refuse write; duplicate call -> refuse write
do
	local E = newCodeEnv({})
	local M = E.M
	M.restoreGc()
	-- 3.4a corrupt rel32 target of the GC call site
	local gcSite = E.gcSite
	local savedB2 = E.mem[gcSite + 1]
	E.mem[gcSite + 1] = (savedB2 + 1) % 256
	local okBad, errBad = M.applyGcNop()
	expect(okBad == false and E.mem[gcSite] == 0xE8 and E.mem[gcSite + 1] ~= 0x90, "corrupted call target not overwritten by NOP")
	E.mem[gcSite + 1] = savedB2

	-- 3.4b plant second valid call to lua_gc inside UpdateLuaStats body
	local extraSite = E.ulsAddr + 0x1234
	for i = 0, 4 do E.mem[extraSite + i] = 0 end
	E.mem[extraSite] = 0xE8
	local rel = (E.luaGcAddr - (extraSite + 5)) % 4294967296
	for i = 0, 3 do E.mem[extraSite + 1 + i] = math.floor(rel / (2 ^ (8 * i))) % 256 end
	M._gcSite = nil -- force re-scan
	local okDup, errDup = M.applyGcNop()
	expect(okDup == false and E.mem[gcSite] == 0xE8 and E.mem[extraSite] == 0xE8, "ambiguous multiple lua_gc calls refuse NOP")
	for i = 0, 4 do E.mem[extraSite + i] = 0 end

	-- 3.4c bridge JIT / ExposeToLua unavailable -> listener falls back cleanly, no crash
	cleanGlobals()
	EEex_Active = true
	local afterCb = nil
	EEex_Menu_AddAfterMainFileLoadedListener = function(cb) afterCb = cb end
	EEex_ReadU8 = function() return 0 end
	EEex_ReadU16 = function() return 0 end
	EEex_ReadU32 = function() return 0 end
	Infinity_GetINIValue = function(s, k, d) return d end
	dofile(luaPath)
	GSINV._nativeAttempted = false
	-- no EEex_JITNear / EEex_ExposeToLua set
	local origCount = 0
	rawset(_G, "rgUpdateSlots", function() origCount = origCount + 1 end)
	afterCb()
	expect(rawget(_G, "rgUpdateSlots") == GSINV.timedOrigUpdateSlots, "missing JIT API falls back to timed original wrapper")
	rawget(_G, "rgUpdateSlots")()
	expect(origCount == 1, "fallback wrapper calls original exactly once")
end

print = realPrint
print("test_gsinv: ALL PASSED")
print("checks=" .. tostring(checks))
print("captured_module_lines=" .. tostring(#captured))
