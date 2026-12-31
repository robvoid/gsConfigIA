-- gsConfigIA 原型组件：属性 / 免疫多窗口查看器（M_GSINSP.lua）
-- 纯 EEex Lua API，只读游戏状态；不打原生汇编钩子、不写 dialog.tlk、不用外部美术资源。
-- 免疫/附魔展示思路参考 BG2RadarOverlay（MIT, Copyright (c) 2022 Aleksandra Lukianchenko），Lua 实现为独立重写。
-- 交互：鼠标指向活着的生物按一下 V（默认）-> 弹出一个独立窗口，可拖动、点按钮关闭、最多开 8 个。
-- 自动关闭：窗口绑定的生物死亡 / 离开当前区域时自动关闭；读档 / 回主菜单时全部清理。

if EEex_Active == false then return end

GSINSP = GSINSP or {}
local M = GSINSP

M.REFRESH_MS = 500
M.MENU_FILE = "GSINSP"
M.MENU_PREFIX = "GSINSP"

M.slots = M.slots or {}
M.slotByActor = M.slotByActor or {}
M.spellNameCache = M.spellNameCache or {}
M._installed = M._installed or false
M._listenersAdded = M._listenersAdded or false

-- 构建期注入：GSINSP_LAYOUT = { w=..., h=..., slots=... }、GSINSP_OPCODE_IDS = { ... }、GSINSP_L10N_TABLES

local function winW()
	local l = rawget(_G, "GSINSP_LAYOUT")
	return (type(l) == "table" and tonumber(l.w)) or 380
end

local function winH()
	local l = rawget(_G, "GSINSP_LAYOUT")
	return (type(l) == "table" and tonumber(l.h)) or 520
end

local function maxSlots()
	local l = rawget(_G, "GSINSP_LAYOUT")
	local s = (type(l) == "table" and tonumber(l.slots)) or 8
	if s < 1 then s = 1 end
	return math.floor(s)
end

local function menuName(i)
	return M.MENU_PREFIX .. tostring(i)
end

local function gfield(t, k)
	return t[k]
end

local function gnum(t, k, def)
	if t == nil then return def or 0 end
	local ok, v = pcall(gfield, t, k)
	if ok and type(v) == "number" then return v end
	return def or 0
end

local function resStr(r)
	if r == nil then return "" end
	local ok, v = pcall(function() return r:get() end)
	if ok and type(v) == "string" then return v end
	return ""
end

local function langNow()
	if type(Infinity_GetINIString) ~= "function" then return "zh_CN" end
	local ok, v = pcall(Infinity_GetINIString, "Language", "Text", "zh_CN")
	if ok and type(v) == "string" and v ~= "" then return v end
	return "zh_CN"
end

local function lookupStr(key)
	local tables = rawget(_G, "GSINSP_L10N_TABLES")
	if type(tables) ~= "table" then return nil end
	local t = tables[langNow()]
	if type(t) == "table" and type(t[key]) == "string" then return t[key] end
	local en = tables["en_US"]
	if type(en) == "table" and type(en[key]) == "string" then return en[key] end
	return nil
end

local function T(key)
	return lookupStr(key) or ("[" .. key .. "]")
end

local function TF(key, ...)
	local fmt = T(key)
	local ok, out = pcall(string.format, fmt, ...)
	if ok then return out end
	return fmt
end

M.T = T
M.TF = TF

local function cleanText(s)
	if type(s) ~= "string" then return "" end
	s = s:gsub("\r\n", " "):gsub("\r", " "):gsub("\n", " ")
	s = s:gsub("^%s+", ""):gsub("%s+$", "")
	return s
end

local function fetchStrRef(sr)
	if type(sr) ~= "number" or sr <= 0 or sr == 0xFFFFFFFF then return "" end
	if type(Infinity_FetchString) ~= "function" then return "" end
	local ok, s = pcall(Infinity_FetchString, sr)
	if not ok then return "" end
	return cleanText(s)
end

local function creatureName(sprite, actorId)
	local base = gfield(sprite, "m_baseStats")
	local sr = gnum(base, "m_apparentName", 0)
	local name = fetchStrRef(sr)
	if name == "" then name = fetchStrRef(gnum(base, "m_name", 0)) end
	if name == "" and type(EEex_Sprite_GetName) == "function" then
		local ok, s = pcall(EEex_Sprite_GetName, sprite)
		if ok then name = cleanText(s) end
	end
	if name == "" then name = "ID " .. tostring(actorId) end
	return name
end

local function currentAreaResref()
	if type(EEex_Area_GetVisible) ~= "function" then return "" end
	local ok, area = pcall(EEex_Area_GetVisible)
	if not ok or area == nil then return "" end
	return resStr(gfield(area, "m_resref"))
end

local function isAliveSpriteId(actorId)
	if type(EEex_GameObject_IsSpriteID) == "function" then
		local ok, v = pcall(EEex_GameObject_IsSpriteID, actorId, false)
		return ok and (v == true or v == 1)
	end
	if type(EEex_GameObject_Get) == "function" then
		local ok, obj = pcall(EEex_GameObject_Get, actorId)
		return ok and obj ~= nil
	end
	return false
end

-- 纯视觉 / 文字 / 颜色类 opcode：不参与「效果免疫」展示，避免刷出无意义条目
local SKIP_OPCODES = {
	[7] = true, [8] = true, [9] = true, [14] = true, [41] = true,
	[50] = true, [51] = true, [52] = true, [53] = true, [61] = true,
	[66] = true, [103] = true, [107] = true, [110] = true, [113] = true,
	[114] = true, [118] = true, [121] = true, [138] = true, [139] = true,
	[140] = true, [141] = true, [169] = true, [170] = true, [174] = true,
	[215] = true, [240] = true, [267] = true, [269] = true, [271] = true,
	[287] = true, [290] = true, [291] = true, [295] = true, [296] = true,
	[315] = true, [327] = true, [330] = true, [336] = true,
}

local opNameIds
local function hasOpName(id)
	if opNameIds == nil then
		opNameIds = {}
		local arr = rawget(_G, "GSINSP_OPCODE_IDS")
		if type(arr) == "table" then
			for i = 1, #arr do
				local v = tonumber(arr[i])
				if v then opNameIds[v] = true end
			end
		end
	end
	return opNameIds[id] == true
end

local function collectOpcodeImmunities(ds)
	local seenId = {}
	local list = gfield(ds, "m_cImmunitiesEffect")
	if list ~= nil and type(EEex_Utility_IterateCPtrList) == "function" then
		pcall(EEex_Utility_IterateCPtrList, list, function(effect)
			local id = tonumber(gnum(effect, "m_effectId", 0))
			if id and id > 0 and not SKIP_OPCODES[id] then
				seenId[id] = true
			end
		end)
	end
	local ids = {}
	for id in pairs(seenId) do ids[#ids + 1] = id end
	table.sort(ids)

	local seenLabel, labels = {}, {}
	for i = 1, #ids do
		local id = ids[i]
		local label = hasOpName(id) and lookupStr("op." .. tostring(id)) or nil
		if label == nil or label == "" then label = "OP#" .. tostring(id) end
		if not seenLabel[label] then
			seenLabel[label] = true
			labels[#labels + 1] = label
		end
	end
	return labels
end

local function spellDisplayName(resref)
	local cache = M.spellNameCache
	if cache[resref] ~= nil then return cache[resref] end
	local name = ""
	if type(EEex_Resource_Demand) == "function" then
		local ok, header = pcall(EEex_Resource_Demand, resref, "SPL")
		if ok and header ~= nil then
			name = fetchStrRef(gnum(header, "genericName", 0))
		end
	end
	if name == "" then name = resref end
	cache[resref] = name
	return name
end

local function collectSpellImmunities(ds)
	local resSet = {}
	local list = gfield(ds, "m_cImmunitiesSpell")
	if list ~= nil and type(EEex_Utility_IterateCPtrList) == "function" then
		pcall(EEex_Utility_IterateCPtrList, list, function(item)
			local r = cleanText(resStr(gfield(item, "m_res")))
			if r ~= "" then resSet[r:upper()] = true end
		end)
	end
	local labels, seen = {}, {}
	for r in pairs(resSet) do
		local label = spellDisplayName(r)
		if not seen[label] then
			seen[label] = true
			labels[#labels + 1] = label
		end
	end
	table.sort(labels)
	return labels
end

local function collectWeaponProtections(ds)
	local count, protectNormal, otherRules = 0, false, 0
	local bestEnh
	local list = gfield(ds, "m_cImmunitiesWeapon")
	if list ~= nil and type(EEex_Utility_IterateCPtrList) == "function" then
		pcall(EEex_Utility_IterateCPtrList, list, function(w)
			count = count + 1
			local flags = gnum(w, "m_itemFlags", 0)
			local mask = gnum(w, "m_itemFlagMask", 0)
			local attr = gnum(w, "m_attributes", 0)
			if flags == 0 and mask == 0x40 then
				protectNormal = true
			elseif flags == 0 and mask == 0 then
				if bestEnh == nil or attr > bestEnh then bestEnh = attr end
			else
				otherRules = otherRules + 1
			end
		end)
	end
	local reqEnh = 0
	if protectNormal then reqEnh = 1 end
	if bestEnh ~= nil and bestEnh + 1 > reqEnh then reqEnh = bestEnh + 1 end
	return reqEnh, otherRules, count
end

local function maxImmuneSpellLevel(ds)
	local lvlObj = gfield(ds, "m_cImmunitiesSpellLevel")
	if lvlObj == nil then return 0 end
	local levels = gfield(lvlObj, "m_levels")
	if levels == nil then return 0 end
	for i = 9, 1, -1 do
		local ok, val = pcall(function() return levels:get(i) end)
		if ok and type(val) == "number" and val > 0 then return i end
	end
	return 0
end

local function labelValue(label, value)
	return tostring(label) .. " " .. tostring(value)
end

-- CLASS.IDS 多职业编号 -> 内部职业槽顺序（与 CDerivedStats level1/2/3 对应）
local CLASS_COMPONENTS = {
	[7] = { 2, 1 },       -- FIGHTER_MAGE
	[8] = { 2, 3 },       -- FIGHTER_CLERIC
	[9] = { 2, 4 },       -- FIGHTER_THIEF
	[10] = { 2, 1, 4 },   -- FIGHTER_MAGE_THIEF
	[13] = { 1, 4 },      -- MAGE_THIEF
	[14] = { 3, 1 },      -- CLERIC_MAGE
	[15] = { 3, 4 },      -- CLERIC_THIEF
	[16] = { 2, 11 },     -- FIGHTER_DRUID
	[17] = { 2, 1, 3 },   -- FIGHTER_MAGE_CLERIC
	[18] = { 3, 12 },     -- CLERIC_RANGER
}

local function twoDARowLabel(arr, rowIndex)
	if type(EEex_Resource_Get2DARowLabel) == "function" then
		local ok, s = pcall(EEex_Resource_Get2DARowLabel, arr, rowIndex)
		if ok and type(s) == "string" then return s end
	end
	local ok, s = pcall(function() return arr:getRowLabel(rowIndex) end)
	if ok and type(s) == "string" then return s end
	return ""
end

local function twoDAGet(arr, col, rowLabel)
	if type(EEex_Resource_GetAt2DALabels) == "function" then
		local ok, s = pcall(EEex_Resource_GetAt2DALabels, arr, col, rowLabel)
		if ok and type(s) == "string" then return s end
	end
	local ok, s = pcall(function() return arr:getAtLabels(col, rowLabel) end)
	if ok and type(s) == "string" then return s end
	return ""
end

local function loadKitTable()
	if M.kitLoaded then return M.kitById end
	M.kitLoaded = true
	M.kitById = {}
	if type(EEex_Resource_Load2DA) ~= "function" then return M.kitById end
	local ok, arr = pcall(EEex_Resource_Load2DA, "KITLIST")
	if not ok or arr == nil then return M.kitById end
	local sizeY = gnum(arr, "m_nSizeY", 0)
	for r = 0, sizeY - 1 do
		local rowLabel = twoDARowLabel(arr, r)
		if rowLabel ~= "" then
			local kitId = tonumber(twoDAGet(arr, "KITIDS", rowLabel))
			if kitId and kitId ~= 0 and kitId ~= 0x4000 and M.kitById[kitId] == nil then
				local nameRef = tonumber(twoDAGet(arr, "MIXED", rowLabel)) or 0
				if nameRef <= 0 or nameRef == 0xFFFFFFFF then
					nameRef = tonumber(twoDAGet(arr, "LOWER", rowLabel)) or 0
				end
				local name = fetchStrRef(nameRef)
				if name == "" then name = rowLabel end
				M.kitById[kitId] = {
					name = name,
					baseClass = tonumber(twoDAGet(arr, "CLASS", rowLabel)) or 0,
				}
			end
		end
	end
	return M.kitById
end

local function loadRaceNameMap()
	if M.raceLoaded then return M.raceNameById end
	M.raceLoaded = true
	M.raceNameById = {}
	if type(EEex_Resource_Load2DA) ~= "function" then return M.raceNameById end
	local ok, arr = pcall(EEex_Resource_Load2DA, "racetext")
	if not ok or arr == nil then return M.raceNameById end
	local sizeY = gnum(arr, "m_nSizeY", 0)
	for r = 0, sizeY - 1 do
		local rowLabel = twoDARowLabel(arr, r)
		if rowLabel ~= "" then
			local id = tonumber(twoDAGet(arr, "ID", rowLabel))
			local nameRef = tonumber(twoDAGet(arr, "NAME", rowLabel)) or 0
			local name = fetchStrRef(nameRef)
			if id and id > 0 and name ~= "" and M.raceNameById[id] == nil then
				M.raceNameById[id] = name
			end
		end
	end
	return M.raceNameById
end

local function idsSymbol(resref, id, cacheKey)
	if id <= 0 then return "" end
	local cache = M.idsCache and M.idsCache[cacheKey]
	if not cache then
		cache = {}
		M.idsCache = M.idsCache or {}
		M.idsCache[cacheKey] = cache
	end
	if cache[id] ~= nil then return cache[id] end
	local line = ""
	if type(EEex_Resource_LoadIDS) == "function" and type(EEex_Resource_GetIDSLine) == "function" then
		M.idsLists = M.idsLists or {}
		local ids = M.idsLists[resref]
		if ids == nil then
			local ok, v = pcall(EEex_Resource_LoadIDS, resref, false)
			if ok and v ~= nil then
				M.idsLists[resref] = v
				ids = v
			end
		end
		if ids ~= nil then
			local ok, s = pcall(EEex_Resource_GetIDSLine, ids, id)
			if ok and type(s) == "string" then line = cleanText(s) end
		end
	end
	cache[id] = line
	return line
end

local function baseClassName(cid)
	if cid <= 0 then return T("cls.unknown") end
	local s = lookupStr("cls." .. tostring(cid))
	if s and s ~= "" then return s end
	local sym = idsSymbol("CLASS", cid, "CLASS")
	if sym ~= "" then return sym end
	return "Class#" .. tostring(cid)
end

local function kitForSprite(ds)
	local kitVal = gnum(ds, "m_nKit", 0)
	if kitVal == 0 or kitVal == 0x4000 then return nil end
	return loadKitTable()[kitVal]
end

local function singleClassDisplayName(classId, ds)
	local overrideRef = gnum(ds, "m_sClassStringOverrideLower", 0)
	if overrideRef <= 0 or overrideRef == 0xFFFFFFFF then
		overrideRef = gnum(ds, "m_sClassStringOverrideMixed", 0)
	end
	local override = fetchStrRef(overrideRef)
	if override ~= "" then return override end
	return baseClassName(classId)
end

local function classAndLevelText(sprite, ds)
	local typeAI = gfield(sprite, "m_typeAI")
	local classId = gnum(typeAI, "m_Class", 0)
	local levels = { gnum(ds, "m_nLevel1", 0), gnum(ds, "m_nLevel2", 0), gnum(ds, "m_nLevel3", 0) }
	local kit = kitForSprite(ds)
	local comps = CLASS_COMPONENTS[classId]
	local names, lvls = {}, {}
	if comps then
		for i = 1, #comps do
			local lv = levels[i]
			if lv > 0 then
				local cid = comps[i]
				local nm
				if kit and kit.baseClass == cid then
					nm = kit.name
				else
					nm = baseClassName(cid)
				end
				names[#names + 1] = nm
				lvls[#lvls + 1] = tostring(math.floor(lv))
			end
		end
	end
	if #names == 0 then
		local nm = (kit and kit.name) or singleClassDisplayName(classId, ds)
		names[1] = nm
		local lv1 = levels[1]
		if lv1 <= 0 then lv1 = levels[2] end
		lvls[1] = tostring(math.floor(lv1))
	end
	return table.concat(names, "/"), table.concat(lvls, "/")
end

local function raceDisplayName(sprite)
	local typeAI = gfield(sprite, "m_typeAI")
	local raceId = gnum(typeAI, "m_Race", 0)
	local name = loadRaceNameMap()[raceId]
	if name and name ~= "" then return name end
	local sym = idsSymbol("RACE", raceId, "RACE")
	if sym ~= "" then return sym end
	return "#" .. tostring(raceId)
end

local function alignmentDisplayName(sprite)
	local typeAI = gfield(sprite, "m_typeAI")
	local al = gnum(typeAI, "m_Alignment", 0)
	local s = lookupStr("al." .. tostring(al))
	if s and s ~= "" then return s end
	return "#" .. tostring(al)
end

local function hasAprType3(sprite)
	local list = gfield(sprite, "m_equipedEffectList")
	if list == nil or type(EEex_Utility_IterateCPtrList) ~= "function" then return false end
	local found = false
	pcall(EEex_Utility_IterateCPtrList, list, function(e)
		if gnum(e, "m_effectId", 0) == 1 and gnum(e, "m_dWFlags", 0) == 3 then
			found = true
			return true
		end
		return false
	end)
	return found
end

-- IESDP opcode 1 Key 表：0..5 为整轮攻击数，6/7/8... 对应 0.5/1.5/2.5...
local function formatAPR(ds, sprite)
	local key = math.floor(gnum(ds, "m_nNumberOfAttacks", 0))
	if key < 0 then key = 0 end
	local genState = gnum(ds, "m_generalState", 0)
	local hasteState = math.floor(genState / 32768) % 2 == 1 -- STATE_HASTED = 0x8000
	if hasteState and gnum(ds, "m_bImprovedHaste", 0) == 0 and not hasAprType3(sprite) then
		if key < 6 then return tostring(key * 2) end
		return tostring(key * 2 - 11)
	end
	if key < 6 then return tostring(key) end
	return string.format("%d/2", key * 2 - 11)
end

local function formatTHAC0(ds)
	return tostring(gnum(ds, "m_nTHAC0", 0) - gnum(ds, "m_nHitBonus", 0) - gnum(ds, "m_THAC0BonusRight", 0))
end

local function pct(v)
	return tostring(math.floor(tonumber(v) or 0)) .. "%"
end

local function buildBody(actorId)
	if type(EEex_GameObject_Get) ~= "function" then return nil end
	local okGet, sprite = pcall(EEex_GameObject_Get, actorId)
	if not okGet or sprite == nil then return nil end
	local okDs, ds = pcall(EEex_Sprite_GetActiveStats, sprite)
	if not okDs or ds == nil then return nil end

	local lines = {}
	local base = gfield(sprite, "m_baseStats")
	local hpNow = gnum(base, "m_hitPoints", 0)
	local hpMax = gnum(ds, "m_nMaxHitPoints", 0)
	local classText, lvText = classAndLevelText(sprite, ds)
	local xpValue = gnum(base, "m_xpValue", gnum(ds, "m_nXPValue", 0))

	lines[#lines + 1] = T("sec.basic")
	lines[#lines + 1] = T("lbl.id") .. " " .. tostring(actorId) .. "    " .. T("lbl.level") .. " " .. lvText
		.. "    " .. T("lbl.xp") .. " " .. tostring(xpValue)
	lines[#lines + 1] = labelValue(T("lbl.class"), classText)
	lines[#lines + 1] = labelValue(T("lbl.race"), raceDisplayName(sprite)) .. "    "
		.. labelValue(T("lbl.align"), alignmentDisplayName(sprite))
	lines[#lines + 1] = labelValue(T("lbl.hp"), tostring(hpNow) .. "/" .. tostring(hpMax)) .. "    "
		.. T("lbl.ac") .. " " .. tostring(gnum(ds, "m_nArmorClass", 0))
	lines[#lines + 1] = labelValue(T("lbl.thac0"), formatTHAC0(ds)) .. "    "
		.. labelValue(T("lbl.apr"), formatAPR(ds, sprite))

	local strText = tostring(gnum(ds, "m_nSTR", 0))
	local strEx = gnum(ds, "m_nSTRExtra", 0)
	if strEx > 0 then strText = strText .. "/" .. tostring(strEx) end
	lines[#lines + 1] = labelValue(T("lbl.str"), strText) .. "   " .. labelValue(T("lbl.dex"), gnum(ds, "m_nDEX", 0))
		.. "   " .. labelValue(T("lbl.con"), gnum(ds, "m_nCON", 0))
	lines[#lines + 1] = labelValue(T("lbl.int"), gnum(ds, "m_nINT", 0)) .. "   " .. labelValue(T("lbl.wis"), gnum(ds, "m_nWIS", 0))
		.. "   " .. labelValue(T("lbl.cha"), gnum(ds, "m_nCHR", 0))
	local savesText = string.format(T("save.abbr"),
		gnum(ds, "m_nSaveVSDeath", 0), gnum(ds, "m_nSaveVSWands", 0), gnum(ds, "m_nSaveVSPoly", 0),
		gnum(ds, "m_nSaveVSBreath", 0), gnum(ds, "m_nSaveVSSpell", 0))
	lines[#lines + 1] = labelValue(T("lbl.saves_compact"), savesText)

	local traits = {}
	local skins = gnum(ds, "m_nStoneSkins", 0)
	if skins > 0 then traits[#traits + 1] = TF("trait.stoneskin", skins) end
	if gnum(ds, "m_bSeeInvisible", 0) ~= 0 then traits[#traits + 1] = T("trait.see_invis") end
	if gnum(ds, "m_bImmunityToBackStab", 0) ~= 0 then traits[#traits + 1] = T("trait.backstab_imm") end
	if gnum(ds, "m_bImprovedHaste", 0) ~= 0 then traits[#traits + 1] = T("trait.imp_haste") end
	if #traits > 0 then
		lines[#lines + 1] = ""
		lines[#lines + 1] = T("sec.traits")
		lines[#lines + 1] = table.concat(traits, ", ")
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = T("sec.resist")
	lines[#lines + 1] = pct(gnum(ds, "m_nResistFire", 0)) .. " " .. T("res.fire")
		.. "   " .. pct(gnum(ds, "m_nResistCold", 0)) .. " " .. T("res.cold")
		.. "   " .. pct(gnum(ds, "m_nResistElectricity", 0)) .. " " .. T("res.elec")
	lines[#lines + 1] = pct(gnum(ds, "m_nResistAcid", 0)) .. " " .. T("res.acid")
		.. "   " .. pct(gnum(ds, "m_nResistMagic", 0)) .. " " .. T("res.magic")
		.. "   " .. pct(gnum(ds, "m_nMagicDamageResistance", 0)) .. " " .. T("res.magicdmg")
	lines[#lines + 1] = pct(gnum(ds, "m_nResistPoison", 0)) .. " " .. T("res.poison")
		.. "   " .. pct(gnum(ds, "m_nResistSlashing", 0)) .. " " .. T("res.slash")
		.. "   " .. pct(gnum(ds, "m_nResistCrushing", 0)) .. " " .. T("res.crush")
	lines[#lines + 1] = pct(gnum(ds, "m_nResistPiercing", 0)) .. " " .. T("res.pierce")
		.. "   " .. pct(gnum(ds, "m_nResistMissile", 0)) .. " " .. T("res.missile")

	lines[#lines + 1] = ""
	lines[#lines + 1] = T("sec.protect")
	local reqEnh, otherRules = collectWeaponProtections(ds)
	local protLines = {}
	if reqEnh > 0 then protLines[#protLines + 1] = TF("fmt.enhance_need", reqEnh) end
	if otherRules > 0 then protLines[#protLines + 1] = TF("fmt.spec_weapon_imm", otherRules) end
	local maxLvl = maxImmuneSpellLevel(ds)
	if maxLvl > 0 then protLines[#protLines + 1] = TF("fmt.spell_level_imm", maxLvl) end
	if #protLines > 0 then
		for i = 1, #protLines do lines[#lines + 1] = protLines[i] end
	else
		lines[#lines + 1] = T("imm.none")
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = T("sec.op_imm")
	local opLabels = collectOpcodeImmunities(ds)
	lines[#lines + 1] = #opLabels > 0 and table.concat(opLabels, ", ") or T("imm.none")

	lines[#lines + 1] = ""
	lines[#lines + 1] = T("sec.spl_imm")
	local spLabels = collectSpellImmunities(ds)
	lines[#lines + 1] = #spLabels > 0 and table.concat(spLabels, ", ") or T("imm.none")

	return table.concat(lines, "\n")
end

local function screenSize()
	if type(Infinity_GetScreenSize) == "function" then
		local ok, w, h = pcall(Infinity_GetScreenSize)
		if ok and type(w) == "number" and type(h) == "number" and w > 0 and h > 0 then
			return w, h
		end
	end
	return 1920, 1080
end

local function clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

local function applyOffset(i)
	local s = M.slots[i]
	if s and type(Infinity_SetOffset) == "function" then
		pcall(Infinity_SetOffset, menuName(i), s.x, s.y)
	end
end

local function refreshSlot(i, now)
	local s = M.slots[i]
	if not s or not s.active then return end
	local okGet, sprite = pcall(EEex_GameObject_Get, s.actorId)
	if not okGet or sprite == nil then return end
	local name = creatureName(sprite, s.actorId)
	local okBody, body = pcall(buildBody, s.actorId)
	if okBody and type(body) == "string" then
		s.title = name
		s.body = body
	end
	s.lastRefresh = now or M.now()
end

function M.now()
	if type(Infinity_GetClockTicks) == "function" then
		local ok, t = pcall(Infinity_GetClockTicks)
		if ok and type(t) == "number" then return t end
	end
	return 0
end

local function closeSlot(i)
	local s = M.slots[i]
	local name = menuName(i)
	if s then
		if s.actorId then M.slotByActor[s.actorId] = nil end
		s.active = false
		s.actorId = nil
		s.areaRes = nil
		s.title = ""
		s.body = ""
	end
	if type(Infinity_PopMenu) == "function" then
		pcall(Infinity_PopMenu, name)
	end
	return false
end

M.closeSlot = closeSlot

local function getKeyCode()
	if type(EEex_Key_GetFromName) ~= "function" then return 118 end
	local keyName = "v"
	if type(Infinity_GetINIString) == "function" then
		local ok, v = pcall(Infinity_GetINIString, "gsInspector", "InspectKey", "v")
		if ok and type(v) == "string" and v ~= "" then keyName = v end
	end
	local ok, code = pcall(EEex_Key_GetFromName, keyName)
	if ok and type(code) == "number" then return code end
	return 118
end

local function inWorldScreen()
	local ok, res = pcall(function()
		return worldScreen ~= nil and e ~= nil and worldScreen == e:GetActiveEngine()
	end)
	return ok and res == true
end

local function openForObject(obj)
	if obj == nil then return false end
	local actorId = gnum(obj, "m_id", 0)
	if actorId <= 0 then return false end

	local existing = M.slotByActor[actorId]
	if existing and M.slots[existing] and M.slots[existing].active then
		local mname = menuName(existing)
		if type(Infinity_PopMenu) == "function" and type(Infinity_PushMenu) == "function" then
			pcall(Infinity_PopMenu, mname)
			pcall(Infinity_PushMenu, mname)
			applyOffset(existing)
		end
		return true
	end

	local limit = maxSlots()
	local free
	for i = 1, limit do
		local s = M.slots[i]
		if not s or not s.active then free = i break end
	end
	if not free then
		local now = M.now()
		if now - (M._lastLimitMsg or -10000) >= 1500 then
			M._lastLimitMsg = now
			local msg = TF("sys.max_slots", limit)
			if type(Infinity_DisplayString) == "function" then pcall(Infinity_DisplayString, msg) end
		end
		return false
	end

	M.slots[free] = M.slots[free] or {}
	local s = M.slots[free]
	s.active = true
	s.actorId = actorId
	s.areaRes = currentAreaResref()
	s.lastRefresh = -M.REFRESH_MS
	s.title = ""
	s.body = ""
	M.slotByActor[actorId] = free

	local sw, sh = screenSize()
	local sx, sy
	if type(EEex_Menu_TranslateXYFromGame) == "function" and obj.m_pos ~= nil then
		local ok, x, y = pcall(EEex_Menu_TranslateXYFromGame, obj.m_pos.x, obj.m_pos.y)
		if ok and type(x) == "number" and type(y) == "number" then sx, sy = x, y end
	end
	local w, h = winW(), winH()
	local bx = sx and (sx + 28) or math.floor((sw - w) / 2)
	local by = sy and (sy - math.floor(h / 2)) or math.floor((sh - h) / 2)
	local cascade = ((free - 1) % 5) * 24
	s.x = clamp(bx + cascade, 0, math.max(0, sw - w))
	s.y = clamp(by + cascade, 0, math.max(0, sh - h))

	refreshSlot(free, M.now())
	if type(Infinity_PushMenu) == "function" then pcall(Infinity_PushMenu, menuName(free)) end
	applyOffset(free)
	return true
end

M.openForObject = openForObject
M.buildBody = buildBody

function M.onKeyPressed(key, bRepeat)
	if bRepeat then return false end
	if key ~= getKeyCode() then return false end
	if not inWorldScreen() then return false end
	if type(EEex_GameObject_GetUnderCursor) ~= "function" then return false end
	local ok, obj = pcall(EEex_GameObject_GetUnderCursor)
	if not ok or obj == nil then return false end

	local isSprite
	if type(EEex_GameObject_IsSprite) == "function" then
		local ok2, v = pcall(EEex_GameObject_IsSprite, obj)
		isSprite = ok2 and (v == true or v == 1)
	else
		isSprite = true
	end
	if not isSprite then return false end

	return openForObject(obj)
end

function M.tickSlot(i)
	local s = M.slots[i]
	if not s or not s.active then return false end

	local now = M.now()
	if now - (s.lastRefresh or -M.REFRESH_MS) >= M.REFRESH_MS then
		s.lastRefresh = now
		if not isAliveSpriteId(s.actorId) then
			closeSlot(i)
			return false
		end
		local curArea = currentAreaResref()
		if curArea ~= "" and s.areaRes ~= nil and s.areaRes ~= "" and curArea ~= s.areaRes then
			closeSlot(i)
			return false
		end
		refreshSlot(i, now)
	end
	return false
end

M.tickSlot = M.tickSlot

-- 供 .menu 表达式调用的全局函数（返回缓存字符串，避免每帧重组文本）
function gsInspTitle(i)
	local s = M.slots[i]
	return (s and s.title) or ""
end

function gsInspBody(i)
	local s = M.slots[i]
	return (s and s.body) or ""
end

function gsInspCloseLabel()
	return T("win.close")
end

function gsInspClose(i)
	return closeSlot(i)
end

function gsInspDrag(i)
	local s = M.slots[i]
	if not s or not s.active then return false end
	local dx = tonumber(rawget(_G, "motionX")) or 0
	local dy = tonumber(rawget(_G, "motionY")) or 0
	if dx == 0 and dy == 0 then return false end
	local sw, sh = screenSize()
	local w, h = winW(), winH()
	s.x = clamp((s.x or 0) + dx, 0, math.max(0, sw - w))
	s.y = clamp((s.y or 0) + dy, 0, math.max(0, sh - h))
	applyOffset(i)
	return false
end

function gsInspTick(i)
	return M.tickSlot(i)
end

local function resetSlotsAndSweepMenus()
	local limit = maxSlots()
	for i = 1, math.max(limit, #M.slots) do
		local name = menuName(i)
		if type(Infinity_IsMenuOnStack) == "function" then
			local ok, on = pcall(Infinity_IsMenuOnStack, name)
			if ok and (on == true or on == 1) and type(Infinity_PopMenu) == "function" then
				pcall(Infinity_PopMenu, name)
			end
		elseif type(Infinity_PopMenu) == "function" then
			pcall(Infinity_PopMenu, name)
		end
		local s = M.slots[i]
		if s then
			s.active = false
			s.actorId = nil
			s.areaRes = nil
			s.title = ""
			s.body = ""
		end
	end
	M.slotByActor = {}
end

function M.install()
	if M._installed then return false end
	M._installed = true

	for i = 1, maxSlots() do
		if not M.slots[i] then M.slots[i] = { active = false } end
	end

	if type(EEex_Key_AddPressedListener) == "function" then
		EEex_Key_AddPressedListener(function(key, bRepeat)
			local ok, err = pcall(M.onKeyPressed, key, bRepeat)
			if not ok and type(print) == "function" then print("[GSINSP] key handler error: " .. tostring(err)) end
			return false
		end)
	end

	if type(EEex_Menu_AddMainFileLoadedListener) == "function" then
		EEex_Menu_AddMainFileLoadedListener(function()
			if type(EEex_Menu_LoadFile) == "function" then pcall(EEex_Menu_LoadFile, M.MENU_FILE) end
		end)
	end
	if type(EEex_Menu_AddAfterMainFileReloadedListener) == "function" then
		EEex_Menu_AddAfterMainFileReloadedListener(function()
			if type(EEex_Menu_LoadFile) == "function" then pcall(EEex_Menu_LoadFile, M.MENU_FILE) end
			for i = 1, maxSlots() do
				local s = M.slots[i]
				if s and s.active and type(Infinity_PushMenu) == "function" then
					pcall(Infinity_PushMenu, menuName(i))
					applyOffset(i)
				end
			end
		end)
	end

	if type(EEex_GameState_AddDestroyedListener) == "function" then
		-- 与 M_GSQC 一致：销毁回调里不动界面栈，只清 Lua 状态
		EEex_GameState_AddDestroyedListener(function()
			for i = 1, maxSlots() do
				local s = M.slots[i]
				if s then
					s.active = false
					s.actorId = nil
					s.areaRes = nil
					s.title = ""
					s.body = ""
				end
			end
			M.slotByActor = {}
		end)
	end
	if type(EEex_GameState_AddInitializedListener) == "function" then
		EEex_GameState_AddInitializedListener(function()
			resetSlotsAndSweepMenus()
			M.spellNameCache = {}
			M.kitLoaded = false
			M.kitById = nil
			M.raceLoaded = false
			M.raceNameById = nil
			M.idsCache = {}
			opNameIds = nil
		end)
	end

	return true
end

if type(EEex_Key_AddPressedListener) == "function" or type(EEex_Menu_AddMainFileLoadedListener) == "function" then
	M.install()
end
