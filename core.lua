local _, InterruptTrack = ...
InterruptTrack.NAMEPLATEFEATURE = false
local UNITS = {"player", "party1", "party2", "party3", "party4"}
local UNITMAP = {}
for i, unit in ipairs(UNITS) do
	UNITMAP[unit] = i
end

local PETUNITS = {"pet", "partypet1", "partypet2", "partypet3", "partypet4"}
local PETOWNER = {
	["pet"] = "player",
	["partypet1"] = "party1",
	["partypet2"] = "party2",
	["partypet3"] = "party3",
	["partypet4"] = "party4",
	["party1pet"] = "party1",
	["party2pet"] = "party2",
	["party3pet"] = "party3",
	["party4pet"] = "party4"
}

local INTERRUPTS = {
	["DEATHKNIGHT"] = {{47528, 15}},
	["DEMONHUNTER"] = {{183752, 15}},
	["DRUID"] = {{106839, 15}, {78675, 60, true}},
	["EVOKER"] = {{351338, 40}},
	["HUNTER"] = {{147362, 24}, {187707, 15, true}},
	["MAGE"] = {{2139, 24}},
	["MONK"] = {{116705, 15}},
	["PALADIN"] = {{96231, 15}, {31935, 15, true}},
	["PRIEST"] = {{15487, 45, true}},
	["ROGUE"] = {{1766, 15}},
	["SHAMAN"] = {{57994, 12}},
	["WARLOCK"] = {{19647, 24}},
	["WARRIOR"] = {{6552, 15}}
}
local SPELLRANKS = {}

if InterruptTrack:IsForever() then
	INTERRUPTS["DRUID"] = {{16979, 15, true, 20}}
	INTERRUPTS["HUNTER"] = {}
	INTERRUPTS["MAGE"] = {{2139, 30, false, 24}}
	INTERRUPTS["PALADIN"] = {}
	INTERRUPTS["PRIEST"] = {{15487, 45, true, 30}}
	INTERRUPTS["ROGUE"] = {{1766, 10, false, 12}}
	INTERRUPTS["SHAMAN"] = {{8042, 6, false, 4}}
	INTERRUPTS["WARLOCK"] = {{19647, 30, false, 36}}
	INTERRUPTS["WARRIOR"] = {{72, 12, false, 12}, {6552, 10, false, 38}}
	SPELLRANKS[72] = {72, 1671, 1672}
	SPELLRANKS[1766] = {1766, 1767, 1768, 1769}
	SPELLRANKS[6552] = {6552, 6554}
	SPELLRANKS[8042] = {8042, 8044, 8045, 8046, 10412, 10413, 10414}
	SPELLRANKS[16979] = {16979, 1238122}
	SPELLRANKS[19647] = {19244, 19647}
end

local SPECINTERRUPTS = {
	[102] = {78675},
	[103] = {106839},
	[104] = {106839},
	[105] = {},
	[253] = {147362},
	[254] = {147362},
	[255] = {187707},
	[65] = {96231},
	[66] = {31935, 96231},
	[70] = {96231},
	[256] = {},
	[257] = {},
	[258] = {15487}
}

local TRAVELTIME = {
	[31935] = 2,
	[147362] = 2
}

local SPELLCDS = {}
for class, list in pairs(INTERRUPTS) do
	for i, tab in ipairs(list) do
		SPELLCDS[tab[1]] = tab[2]
	end
end

local RANKTOBASE = {}
for baseID, ranks in pairs(SPELLRANKS) do
	for i, rankID in ipairs(ranks) do
		RANKTOBASE[rankID] = baseID
	end
end

local FALLBACKICON = 134400
local DEFAULT_BARTEXTURE = "BLIZZARD"
local DEFAULT_BARTEXTURE_PATH = "Interface\\TargetingFrame\\UI-StatusBar"
local PREVIEW_COLOR = {0.25, 0.65, 0.9, 1}
local BARTEXTURES = {
	{
		["value"] = "BLIZZARD",
		["label"] = "LID_BARTEXTURE_BLIZZARD",
		["texture"] = "Interface\\TargetingFrame\\UI-StatusBar"
	},
	{
		["value"] = "FLAT",
		["label"] = "LID_BARTEXTURE_FLAT",
		["texture"] = "Interface\\Buttons\\WHITE8X8"
	},
	{
		["value"] = "RAID",
		["label"] = "LID_BARTEXTURE_RAID",
		["texture"] = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill"
	},
	{
		["value"] = "SKILLS",
		["label"] = "LID_BARTEXTURE_SKILLS",
		["texture"] = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar"
	},
	{
		["value"] = "BARFILL",
		["label"] = "LID_BARTEXTURE_BARFILL",
		["texture"] = "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill"
	}
}

local function NormalizeTexturePath(path)
	if type(path) == "number" then return tostring(path) end
	if type(path) ~= "string" then return nil end
	local norm = strlower(gsub(path, "/", "\\"))
	norm = gsub(norm, "%.blp$", "")
	norm = gsub(norm, "%.tga$", "")
	return norm
end

local BARTEXTUREMAP = {}
local BARTEXTUREPATHS = {}
for i, item in ipairs(BARTEXTURES) do
	BARTEXTUREMAP[item.value] = item.texture
	local norm = NormalizeTexturePath(item.texture)
	if norm then BARTEXTUREPATHS[norm] = true end
end

local function GetLSM()
	if LibStub == nil then return nil end
	local ok, lsm = pcall(LibStub, "LibSharedMedia-3.0", true)
	if ok and type(lsm) == "table" and type(lsm.HashTable) == "function" and type(lsm.Fetch) == "function" then return lsm end
	return nil
end

local ROLEORDER = {
	["TANK"] = 1,
	["HEALER"] = 2,
	["DAMAGER"] = 3,
	["NONE"] = 4
}

local SORTERS = {}
SORTERS["ROLE"] = function(a, b)
	local ra = ROLEORDER[a.role] or 4
	local rb = ROLEORDER[b.role] or 4
	if ra ~= rb then return ra < rb end
	if a.name ~= b.name then return a.name < b.name end
	return a.spellID < b.spellID
end

SORTERS["COOLDOWNASC"] = function(a, b)
	if a.remaining ~= b.remaining then return a.remaining < b.remaining end
	if a.name ~= b.name then return a.name < b.name end
	return a.spellID < b.spellID
end

SORTERS["COOLDOWNDESC"] = function(a, b)
	if a.remaining ~= b.remaining then return a.remaining > b.remaining end
	if a.name ~= b.name then return a.name < b.name end
	return a.spellID < b.spellID
end

SORTERS["COOLDOWN"] = SORTERS["COOLDOWNASC"]
SORTERS["ROTATION"] = function(a, b)
	local ra = ROLEORDER[a.role] or 4
	local rb = ROLEORDER[b.role] or 4
	if ra ~= rb then return ra < rb end
	if a.guid ~= b.guid then return a.guid < b.guid end
	return a.spellID < b.spellID
end

local MINRATIO = 0.6
local SUCCESSWINDOW = 0.5
local DRIFTGRACE = 1.5
local entries = {}
local bars = {}
local casted = {}
local learned = {}
local pending = {}
local castStats = {}
local unknownCasts = {}
local hasAddon = {}
local hasBliZzi = {}
local hasRotation = {}
local knownInterrupts = {}
local specs = {}
local lastHello = 0
local helloGen = 0
local helloPending = false
local HELLO_DEBOUNCE = 3
local msgBlocked = false
local elapsed = 0
local markElapsed = 0
local lastKicker = nil
local lastKickSpell = nil
local announcer = nil
local syncedNext = nil
local announcePending = false
local chatPending = nil
local lastChatAnnounce = {}
local CHATANNOUNCECD = 3
local debug = false
local function GetDB()
	InterruptTrackG = InterruptTrackG or {}
	return InterruptTrackG
end

local function IsSecret(value)
	return InterruptTrack:IsSecret(value)
end

local function Safe(value, fallback)
	if value == nil or IsSecret(value) then return fallback end
	if InterruptTrack.CanAccessValue and InterruptTrack:CanAccessValue(value) ~= true then return fallback end
	return value
end

local function SafeString(value)
	if type(value) ~= "string" then return nil end
	if IsSecret(value) then return nil end
	if InterruptTrack.CanAccessValue and InterruptTrack:CanAccessValue(value) ~= true then return nil end
	if value == "" then return nil end
	return value
end

local function HasGroupPeers(checkFn, category)
	if checkFn == nil or GetNumGroupMembers == nil then return false end
	local inGroup = nil
	local count = nil
	if category ~= nil then
		inGroup = Safe(checkFn(category), false) == true
		if inGroup == false then return false end
		count = Safe(GetNumGroupMembers(category), 0)
	else
		inGroup = Safe(checkFn(), false) == true
		if inGroup == false then return false end
		count = Safe(GetNumGroupMembers(), 0)
	end

	return type(count) == "number" and count > 1
end

local function IsInInstanceGroup()
	if LE_PARTY_CATEGORY_INSTANCE == nil then return false end
	return HasGroupPeers(IsInGroup, LE_PARTY_CATEGORY_INSTANCE)
end

local function IsKnown(spellID)
	if C_SpellBook and C_SpellBook.IsSpellKnown and Safe(C_SpellBook.IsSpellKnown(spellID), false) == true then return true end
	if IsPlayerSpell and Safe(IsPlayerSpell(spellID), false) == true then return true end
	return false
end

local function IsKnownPetSpell(spellID)
	if C_SpellBook and C_SpellBook.IsSpellKnown and Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet then
		local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID, Enum.SpellBookSpellBank.Pet)
		if ok and Safe(known, false) == true then return true end
	end
	if IsSpellKnown then
		local ok, known = pcall(IsSpellKnown, spellID, true)
		if ok and Safe(known, false) == true then return true end
	end
	return false
end

local function IsKnownInterrupt(class, spellID)
	local ranks = SPELLRANKS[spellID]
	if ranks then
		for i, rankID in ipairs(ranks) do
			if IsKnown(rankID) then return true end
			if class == "WARLOCK" and IsKnownPetSpell(rankID) then return true end
		end
	elseif IsKnown(spellID) then
		return true
	end
	if class == "WARLOCK" then return IsKnownPetSpell(spellID) end
	return false
end

local function AllowsSpell(allow, spellID)
	return allow[spellID] == true or tContains(allow, spellID)
end

local function GetKey(guid, spellID)
	return guid .. "-" .. spellID
end

local function GetWindow(spellID)
	return TRAVELTIME[spellID] or SUCCESSWINDOW
end

local PK = {
	["size"] = 24,
	["spacing"] = 2,
	["offset"] = 4,
	["seq"] = 0,
	["icons"] = {},
	["boxes"] = {},
	["list"] = {},
	["next"] = nil
}

local function GetPlateUnit(unit)
	if unit == nil or IsSecret(unit) then return nil end
	if strmatch(unit, "^nameplate%d+$") then return unit end
	if C_NamePlate == nil then return nil end
	for i, plate in pairs(C_NamePlate.GetNamePlates()) do
		local token = plate.namePlateUnitToken
		if token == nil and plate.UnitFrame then token = plate.UnitFrame.unit end
		if token and IsSecret(token) == false and Safe(UnitIsUnit(token, unit), false) == true then return token end
	end
	return nil
end

local function AddPlateKick(token, key)
	if token == nil or key == nil then return end
	local ok, hostile = pcall(UnitCanAttack, "player", token)
	if ok and Safe(hostile, true) == false then return end
	local guid = strmatch(key, "^(.+)%-%d+$")
	if guid == nil then return end
	local icon = PK.icons[guid]
	if icon == nil then
		icon = {}
		PK.icons[guid] = icon
	end

	icon.key = key
	if icon.token ~= token then
		PK.seq = PK.seq + 1
		icon.seq = PK.seq
		icon.token = token
	end

	icon.waitGUID = nil
	icon.waitTarget = nil
end

function InterruptTrack:OnPlateRemoved(token)
	if token == nil or IsSecret(token) then return end
	local plateGUID = Safe(UnitGUID(token))
	local onTarget = Safe(UnitIsUnit(token, "target"), false) == true
	for guid, icon in pairs(PK.icons) do
		if icon.token == token then
			icon.token = nil
			icon.waitGUID = plateGUID
			icon.waitTarget = onTarget
		end
	end
end

function InterruptTrack:OnPlateAdded(token)
	if token == nil or IsSecret(token) then return end
	local plateGUID = Safe(UnitGUID(token))
	local onTarget = nil
	for guid, icon in pairs(PK.icons) do
		if icon.token == nil then
			local match = plateGUID ~= nil and icon.waitGUID == plateGUID
			if match == false and icon.waitTarget then
				if onTarget == nil then onTarget = Safe(UnitIsUnit(token, "target"), false) == true end
				match = onTarget
			end

			if match then
				icon.token = token
				icon.waitGUID = nil
				icon.waitTarget = nil
			end
		end
	end
end

function InterruptTrack:OnTargetChanged()
	for guid, icon in pairs(PK.icons) do
		icon.waitTarget = nil
	end

	if InterruptTrack.ProbeTargetSpellSecret then InterruptTrack:ProbeTargetSpellSecret() end
end

local function DebugValue(value)
	if IsSecret(value) then return "<secret>" end
	return tostring(value)
end

function InterruptTrack:DEBUG(...)
	if debug == false then return end
	InterruptTrack:MSG(...)
end

function InterruptTrack:GetSortModes()
	return {
		{
			["value"] = "ROLE",
			["label"] = "LID_SORTBYROLE"
		},
		{
			["value"] = "COOLDOWNDESC",
			["label"] = "LID_SORTBYCOOLDOWNDESC"
		},
		{
			["value"] = "COOLDOWNASC",
			["label"] = "LID_SORTBYCOOLDOWNASC"
		}
	}
end

function InterruptTrack:GetBarTextures()
	local choices = {}
	for i, item in ipairs(BARTEXTURES) do
		tinsert(choices, {
			["value"] = item.value,
			["label"] = item.label,
			["texture"] = item.texture,
			["textureColor"] = PREVIEW_COLOR
		})
	end

	local lsm = GetLSM()
	if lsm then
		local ok, hash = pcall(lsm.HashTable, lsm, "statusbar")
		if ok and type(hash) == "table" then
			local extra = {}
			for name, path in pairs(hash) do
				local validPath = (type(path) == "string" and path ~= "") or (type(path) == "number" and path > 0)
				if type(name) == "string" and name ~= "" and validPath then
					local norm = NormalizeTexturePath(path)
					if norm == nil or BARTEXTUREPATHS[norm] ~= true then
						tinsert(extra, {
							["name"] = name,
							["sort"] = strlower(name),
							["path"] = path
						})
					end
				end
			end

			table.sort(extra, function(a, b)
				if a.sort ~= b.sort then return a.sort < b.sort end
				return a.name < b.name
			end)

			for i, item in ipairs(extra) do
				tinsert(choices, {
					["value"] = "LSM:" .. item.name,
					["label"] = item.name,
					["texture"] = item.path,
					["textureColor"] = PREVIEW_COLOR
				})
			end
		end
	end

	return choices
end

function InterruptTrack:GetBarTexture()
	local key = InterruptTrack:GV(GetDB(), "BARTEXTURE", DEFAULT_BARTEXTURE)
	if type(key) == "string" then
		if BARTEXTUREMAP[key] then return BARTEXTUREMAP[key] end
		if strsub(key, 1, 4) == "LSM:" then
			local lsm = GetLSM()
			if lsm then
				local ok, path = pcall(lsm.Fetch, lsm, "statusbar", strsub(key, 5), true)
				if ok and ((type(path) == "string" and path ~= "") or (type(path) == "number" and path > 0)) then return path end
			end
		end
	end

	return DEFAULT_BARTEXTURE_PATH
end

function InterruptTrack:UpdateRoster()
	if Safe(IsInGroup(), false) == false and IsInInstanceGroup() == false then
		wipe(hasAddon)
		wipe(hasBliZzi)
		wipe(hasRotation)
		wipe(knownInterrupts)
		wipe(specs)
		wipe(lastChatAnnounce)
		chatPending = nil
		syncedNext = nil
	end

	wipe(entries)
	for i, unit in ipairs(UNITS) do
		if Safe(UnitExists(unit), false) and Safe(UnitIsPlayer(unit), false) then
			local _, class = UnitClass(unit)
			class = Safe(class)
			local list = INTERRUPTS[class]
			local guid = Safe(UnitGUID(unit))
			if list and guid then
				local name = Safe(UnitName(unit), unit)
				local role = Safe(InterruptTrack:GetRole(unit), "NONE")
				local filter = unit == "player"
				local allow = nil
				if filter == false then allow = knownInterrupts[name] or SPECINTERRUPTS[specs[name]] end
				for x, tab in ipairs(list) do
					local key = GetKey(guid, tab[1])
					local show = true
					if InterruptTrack:GetSpellInfo(tab[1]) == nil then
						show = false
					elseif filter then
						show = IsKnownInterrupt(class, tab[1])
					elseif allow then
						show = AllowsSpell(allow, tab[1])
					elseif tab[4] and Safe(UnitLevel(unit), 0) < tab[4] then
						show = false
					elseif tab[3] == true then
						show = casted[key] ~= nil
					end

					if show then
						tinsert(entries, {
							["unit"] = unit,
							["guid"] = guid,
							["key"] = key,
							["name"] = name,
							["class"] = class,
							["role"] = role,
							["spellID"] = tab[1],
							["remaining"] = 0,
							["duration"] = 0
						})
					end
				end
			end
		end
	end

	InterruptTrack:RefreshAnnouncer()
	InterruptTrack:ApplyLayout()
	InterruptTrack:UpdateBars()
	InterruptTrack:SendHello()
end

local nameIndex = nil
local function GetNameIndex()
	if nameIndex then return nameIndex end
	nameIndex = {}
	for spellID, cd in pairs(SPELLCDS) do
		local name = InterruptTrack:GetSpellInfo(spellID)
		if name and IsSecret(name) == false then nameIndex[name] = spellID end
	end

	for rankID, baseID in pairs(RANKTOBASE) do
		local name = InterruptTrack:GetSpellInfo(rankID)
		if name and IsSecret(name) == false and nameIndex[name] == nil then nameIndex[name] = baseID end
	end
	return nameIndex
end

local function ResolveSpellID(spellID)
	if spellID == nil then return nil, true end
	if IsSecret(spellID) == false then
		if SPELLCDS[spellID] then return spellID, true end
		if RANKTOBASE[spellID] then return RANKTOBASE[spellID], true end
		if C_Spell and C_Spell.GetBaseSpell then
			local ok, baseID = pcall(C_Spell.GetBaseSpell, spellID)
			if ok and baseID and IsSecret(baseID) == false then
				if SPELLCDS[baseID] then return baseID, true end
				if RANKTOBASE[baseID] then return RANKTOBASE[baseID], true end
			end
		end
		if C_Spell and C_Spell.GetSpellName then
			local ok, name = pcall(C_Spell.GetSpellName, spellID)
			if ok and name and IsSecret(name) == false then return GetNameIndex()[name] or spellID, true end
		end
		return spellID, true
	end
	local readable = false
	if C_Spell and C_Spell.GetSpellName then
		local ok, name = pcall(C_Spell.GetSpellName, spellID)
		if ok and name and IsSecret(name) == false then
			readable = true
			local id = GetNameIndex()[name]
			if id then return id, true end
		end
	end

	if C_Spell and C_Spell.GetBaseSpell then
		local ok, baseID = pcall(C_Spell.GetBaseSpell, spellID)
		if ok and baseID and IsSecret(baseID) == false then
			if SPELLCDS[baseID] then return baseID, true end
			if RANKTOBASE[baseID] then return RANKTOBASE[baseID], true end
		end
	end
	return nil, readable
end

local function FindReadyEntry(guid)
	for i, entry in ipairs(entries) do
		if entry.guid == guid and entry.remaining <= DRIFTGRACE then return entry end
	end
	return nil
end

local function SetLastKicker(guid, spellID)
	lastKicker = guid
	lastKickSpell = spellID
	announcePending = true
end

local function StartUnknownCooldown(entry, castTime, kicked, hasKicked, plate)
	casted[entry.key] = {
		["start"] = castTime,
		["duration"] = learned[entry.key] or SPELLCDS[entry.spellID],
		["success"] = true,
		["kicked"] = kicked,
		["hasKicked"] = hasKicked
	}

	AddPlateKick(plate, entry.key)
	SetLastKicker(entry.guid, entry.spellID)
end

function InterruptTrack:OnUnknownCast(unit)
	local owner = PETOWNER[unit] or unit
	if owner == "player" or UNITMAP[owner] == nil then return end
	local guid = Safe(UnitGUID(owner))
	if guid == nil then return end
	local name = Safe(UnitName(owner))
	if name and hasAddon[name] then return end
	local entry = FindReadyEntry(guid)
	if entry == nil then return end
	local now = GetTime()
	if pending.time ~= nil and now - pending.time <= SUCCESSWINDOW then
		unknownCasts[guid] = nil
		pending.time = nil
		StartUnknownCooldown(entry, now, pending.kicked, pending.hasKicked, pending.plate)
		InterruptTrack:DEBUG("UNIDENTIFIED CAST matched pending interrupt", entry.name)
		InterruptTrack:UpdateBars()
		return
	end

	unknownCasts[guid] = now
end

function InterruptTrack:OnCast(unit, spellID)
	if IsSecret(unit) then return end
	local resolved, readable = ResolveSpellID(spellID)
	if resolved == nil then
		if readable == false then InterruptTrack:OnUnknownCast(unit) end
		return
	end

	spellID = resolved
	local base = SPELLCDS[spellID]
	if base == nil then return end
	local owner = PETOWNER[unit] or unit
	if UNITMAP[owner] == nil then return end
	local guid = Safe(UnitGUID(owner))
	if guid == nil then return end
	local key = GetKey(guid, spellID)
	local now = GetTime()
	local isNew = casted[key] == nil
	if isNew == false then
		local measured = now - casted[key].start
		if measured >= base * MINRATIO and measured < (learned[key] or base) then learned[key] = measured end
	end

	casted[key] = {
		["start"] = now,
		["duration"] = learned[key] or base
	}

	if pending.time ~= nil and now - pending.time <= SUCCESSWINDOW then
		casted[key].success = true
		casted[key].kicked = pending.kicked
		casted[key].hasKicked = pending.hasKicked
		AddPlateKick(pending.plate, key)
		pending.time = nil
		InterruptTrack:DEBUG("CAST matched pending interrupt", DebugValue(spellID))
	end

	SetLastKicker(guid, spellID)
	if owner == "player" then InterruptTrack:SendKick(spellID, casted[key].duration) end
	InterruptTrack:DEBUG("CAST", DebugValue(unit), DebugValue(spellID), DebugValue(guid))
	if isNew then
		InterruptTrack:UpdateRoster()
	else
		InterruptTrack:UpdateBars()
	end
end

function InterruptTrack:OnInterrupted(unit, spellID)
	if IsSecret(unit) == false and (UNITMAP[unit] ~= nil or PETOWNER[unit] ~= nil) then return end
	local now = GetTime()
	local hasKicked = IsSecret(spellID) or spellID ~= nil
	local plate = GetPlateUnit(unit)
	local matched = false
	local duplicate = false
	for i, entry in ipairs(entries) do
		local cd = casted[entry.key]
		if cd ~= nil and now - cd.start <= GetWindow(entry.spellID) then
			if cd.success == true then
				duplicate = true
			else
				cd.success = true
				cd.kicked = spellID
				cd.hasKicked = hasKicked
				matched = true
			end

			AddPlateKick(plate, entry.key)
		end
	end

	if matched then
		InterruptTrack:DEBUG("INTERRUPTED matched a running cooldown")
		InterruptTrack:UpdateBars()
		return
	end

	if duplicate then
		InterruptTrack:DEBUG("INTERRUPTED ignored as duplicate")
		return
	end

	local guid = nil
	local newest = 0
	for castGuid, castTime in pairs(unknownCasts) do
		if now - castTime <= SUCCESSWINDOW and castTime > newest then
			newest = castTime
			guid = castGuid
		end
	end

	if guid then
		local target = FindReadyEntry(guid)
		if target then
			unknownCasts[guid] = nil
			StartUnknownCooldown(target, newest, spellID, hasKicked, plate)
			InterruptTrack:DEBUG("INTERRUPTED attributed to unidentified cast", target.name)
			InterruptTrack:UpdateBars()
			return
		end
	end

	pending.time = now
	pending.kicked = spellID
	pending.hasKicked = hasKicked
	pending.plate = plate
	InterruptTrack:DEBUG("INTERRUPTED stored as pending")
end

local function GetRemaining(entry)
	local now = GetTime()
	local cd = casted[entry.key]
	if cd then
		local remaining = cd.start + cd.duration - now
		if remaining > 0 then return remaining, cd.duration end
	end
	return 0, 0
end

function InterruptTrack:CreateBar(index)
	local bar = CreateFrame("Frame", "ITBar" .. index, self.frame)
	bar.bg = bar:CreateTexture(nil, "BACKGROUND")
	bar.bg:SetAllPoints(bar)
	bar.bg:SetColorTexture(0, 0, 0, 0.5)
	bar.icon = bar:CreateTexture(nil, "ARTWORK")
	bar.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local texture = InterruptTrack:GetBarTexture()
	bar.status = CreateFrame("StatusBar", "ITBar" .. index .. "Status", bar)
	bar.status:SetMinMaxValues(0, 1)
	bar.status:SetValue(1)
	bar.status:SetStatusBarTexture(texture)
	bar.statusTexture = texture
	bar.statusBg = bar.status:CreateTexture(nil, "BACKGROUND")
	bar.statusBg:SetAllPoints(bar.status)
	bar.statusBg:SetColorTexture(0.1, 0.1, 0.1, 0.7)
	bar.name = bar.status:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	bar.name:SetPoint("LEFT", bar.status, "LEFT", 4, 0)
	bar.name:SetJustifyH("LEFT")
	bar.time = bar.status:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	bar.time:SetPoint("RIGHT", bar.status, "RIGHT", -4, 0)
	bar.time:SetJustifyH("RIGHT")
	bar.circle = bar:CreateTexture(nil, "ARTWORK")
	bar.circle:SetTexture("Interface\\COMMON\\Indicator-Green")
	bar.circle:Hide()
	bar.mark = bar:CreateTexture(nil, "ARTWORK")
	bar.mark:Hide()
	bars[index] = bar
	return bar
end

local function IsInCombat(combatOverride)
	if combatOverride ~= nil then return combatOverride == true end
	if InCombatLockdown and Safe(InCombatLockdown(), false) == true then return true end
	if UnitAffectingCombat and Safe(UnitAffectingCombat("player"), false) == true then return true end
	return false
end

local function ShouldShowTracker(combatOverride)
	if InterruptTrack.IsSettingsOpen and InterruptTrack:IsSettingsOpen() then return true end
	local db = GetDB()
	if InterruptTrack:GV(db, "ONLYINCOMBAT", false) == true and IsInCombat(combatOverride) == false then return false end
	local inInstance = false
	local instanceType = "none"
	if IsInInstance then
		local ok, inInst, instType = pcall(IsInInstance)
		if ok then
			inInstance = Safe(inInst, false) == true
			instanceType = SafeString(instType) or "none"
		end
	end

	if inInstance then
		if instanceType == "party" then return InterruptTrack:GV(db, "SHOWDUNGEON", true) == true end
		if instanceType == "raid" then return InterruptTrack:GV(db, "SHOWRAID", true) == true end
		if instanceType == "arena" or instanceType == "pvp" then return InterruptTrack:GV(db, "SHOWPVP", true) == true end
	end

	if Safe(IsInRaid(), false) == true then return InterruptTrack:GV(db, "SHOWRAID", true) == true end
	if Safe(IsInGroup(), false) == true or IsInInstanceGroup() then return InterruptTrack:GV(db, "SHOWPARTY", true) == true end
	return InterruptTrack:GV(db, "SHOWSOLO", false) == true
end

function InterruptTrack:UpdateVisibility(combatOverride)
	if self.frame == nil then return end
	local show = ShouldShowTracker(combatOverride)
	local wasShown = self.frame:IsShown() == true
	self.frame:SetShown(show)
	if show and wasShown == false then InterruptTrack:UpdateBars() end
end

function InterruptTrack:ApplyLayout()
	if self.frame == nil then return end
	local db = GetDB()
	local width = InterruptTrack:GV(db, "BARWIDTH", 200)
	local height = InterruptTrack:GV(db, "BARHEIGHT", 24)
	local spacing = InterruptTrack:GV(db, "BARSPACING", 2)
	local texture = InterruptTrack:GetBarTexture()
	local defaultFontSize = math.max(8, math.min(32, math.floor(height * 0.5)))
	local fontSize = InterruptTrack:GV(db, "FONTSIZE", defaultFontSize)
	if type(fontSize) ~= "number" then fontSize = defaultFontSize end
	fontSize = math.max(8, math.min(32, math.floor(fontSize + 0.5)))
	for i = 1, #entries do
		local bar = bars[i] or InterruptTrack:CreateBar(i)
		bar:SetSize(width, height)
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, -((i - 1) * (height + spacing)))
		bar.icon:ClearAllPoints()
		bar.icon:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
		bar.icon:SetSize(height, height)
		bar.status:ClearAllPoints()
		bar.status:SetPoint("TOPLEFT", bar, "TOPLEFT", height + 2, 0)
		bar.status:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
		if bar.statusTexture ~= texture then
			bar.status:SetStatusBarTexture(texture)
			bar.statusTexture = texture
		end

		bar.circle:ClearAllPoints()
		bar.circle:SetPoint("RIGHT", bar, "LEFT", -2, 0)
		bar.circle:SetSize(height, height)
		bar.mark:ClearAllPoints()
		bar.mark:SetPoint("LEFT", bar, "RIGHT", 2, 0)
		bar.mark:SetSize(height, height)
		InterruptTrack:SetFontSize(bar.name, fontSize, "OUTLINE")
		InterruptTrack:SetFontSize(bar.time, fontSize, "OUTLINE")
		bar:Show()
	end

	for i = #entries + 1, #bars do
		bars[i]:Hide()
	end

	local count = math.max(1, #entries)
	self.frame:SetSize(width, count * (height + spacing) - spacing)
	self.frame.empty:SetShown(#entries == 0)
	InterruptTrack:SetFontSize(self.frame.emptyText, fontSize, "OUTLINE")
	self.frame.emptyText:SetShown(#entries == 0)
	InterruptTrack:UpdateVisibility()
end

local function IsGroupLeader(unit)
	if UnitIsGroupLeader then return Safe(UnitIsGroupLeader(unit), false) == true end
	if UnitIsPartyLeader then return Safe(UnitIsPartyLeader(unit), false) == true end
	return false
end

local function IsRotationUser(unit, name)
	if unit == "player" then return InterruptTrack:GV(GetDB(), "KICKROTATION", true) == true end
	return hasAddon[name] == true and hasRotation[name] == true
end

local function GetAnnouncer()
	local bestGUID = nil
	local bestRank = nil
	for i, unit in ipairs(UNITS) do
		if Safe(UnitExists(unit), false) and Safe(UnitIsPlayer(unit), false) then
			local name = Safe(UnitName(unit))
			local guid = Safe(UnitGUID(unit))
			if name and guid and IsRotationUser(unit, name) then
				local rank = 3
				if Safe(InterruptTrack:GetRole(unit), "NONE") == "TANK" then
					rank = 1
				elseif IsGroupLeader(unit) then
					rank = 2
				end

				if bestRank == nil or rank < bestRank or (rank == bestRank and guid < bestGUID) then
					bestRank = rank
					bestGUID = guid
				end
			end
		end
	end
	return bestGUID
end

function InterruptTrack:RefreshAnnouncer()
	local guid = GetAnnouncer()
	if guid == announcer then return end
	announcer = guid
	syncedNext = nil
end

local function IsAnnouncer()
	local me = Safe(UnitGUID("player"))
	return me ~= nil and announcer == me
end

local function CollectRotation(skipHealer)
	local order = {}
	local ready = {}
	for i, entry in ipairs(entries) do
		if skipHealer == false or entry.role ~= "HEALER" then
			if ready[entry.guid] == nil then
				ready[entry.guid] = false
				tinsert(order, entry.guid)
			end

			if entry.remaining <= 0 then ready[entry.guid] = true end
		end
	end
	return order, ready
end

local function GetNextInRotation()
	local skipHealer = InterruptTrack:GV(GetDB(), "ROTATIONSKIPHEALER", true) == true
	local order, ready = CollectRotation(skipHealer)
	if skipHealer and #order == 0 then order, ready = CollectRotation(false) end
	local count = #order
	if count == 0 then return nil end
	local start = 1
	if lastKicker ~= nil then
		for i, guid in ipairs(order) do
			if guid == lastKicker then
				start = i + 1
				break
			end
		end
	end

	local first = nil
	local second = nil
	for x = 0, count - 1 do
		local guid = order[((start - 1 + x) % count) + 1]
		if ready[guid] then
			if first == nil then
				first = guid
			else
				second = guid
				break
			end
		end
	end
	return first, second
end

local function SetKickedIcon(bar, spellID)
	if C_Spell == nil or C_Spell.GetSpellTexture == nil then return false end
	local ok, tex = pcall(C_Spell.GetSpellTexture, spellID)
	if ok == false or (IsSecret(tex) == false and (tex == nil or tex == 0)) then
		if ok == false then InterruptTrack:DEBUG("KICKED ICON FAILED", tostring(tex)) end
		return false
	end

	local ok2, err = pcall(bar.icon.SetTexture, bar.icon, tex)
	if ok2 == false then InterruptTrack:DEBUG("KICKED ICON FAILED", tostring(err)) end
	return ok2
end

function InterruptTrack:UpdateBars()
	if self.frame == nil then return end
	for i, entry in ipairs(entries) do
		entry.remaining, entry.duration = GetRemaining(entry)
	end

	local rotation = InterruptTrack:GV(GetDB(), "KICKROTATION", true)
	local mode = InterruptTrack:GV(GetDB(), "SORTBY", "ROLE")
	if rotation then mode = "ROTATION" end
	local sorter = SORTERS[mode] or SORTERS["ROLE"]
	table.sort(entries, sorter)
	local nextKicker = nil
	local afterKicker = nil
	local wasPending = announcePending
	announcePending = false
	local chatEnabled = InterruptTrack:GV(GetDB(), "ANNOUNCEKICKCHAT", false) == true
	local myGUID = Safe(UnitGUID("player"))
	if rotation then
		local mine = IsAnnouncer()
		if mine == false and syncedNext ~= nil then
			nextKicker = syncedNext
		else
			nextKicker, afterKicker = GetNextInRotation()
		end

		if mine and wasPending then
			if InterruptTrack:AnnounceNext(nextKicker, afterKicker) == "locked" and chatEnabled then
				chatPending = {
					["kickerGUID"] = lastKicker,
					["kickerSpellID"] = lastKickSpell,
					["rotation"] = true,
					["time"] = GetTime()
				}
			else
				chatPending = nil
			end
		elseif chatPending ~= nil then
			if chatEnabled == false or GetTime() - chatPending.time > CHATANNOUNCECD then
				chatPending = nil
			elseif mine and chatPending.rotation == true then
				local res = InterruptTrack:AnnounceChat(chatPending.kickerGUID, chatPending.kickerSpellID, nextKicker, afterKicker)
				if res ~= "locked" then chatPending = nil end
			end
		end
	elseif wasPending and lastKicker ~= nil and lastKicker == myGUID then
		if InterruptTrack:AnnounceChat(lastKicker, lastKickSpell, nil, nil) == "locked" and chatEnabled then
			chatPending = {
				["kickerGUID"] = lastKicker,
				["kickerSpellID"] = lastKickSpell,
				["rotation"] = false,
				["time"] = GetTime()
			}
		else
			chatPending = nil
		end
	elseif chatPending ~= nil then
		if chatEnabled == false or GetTime() - chatPending.time > CHATANNOUNCECD then
			chatPending = nil
		elseif chatPending.rotation == false and chatPending.kickerGUID ~= nil and chatPending.kickerGUID == myGUID then
			local res = InterruptTrack:AnnounceChat(chatPending.kickerGUID, chatPending.kickerSpellID, nil, nil)
			if res ~= "locked" then chatPending = nil end
		else
			chatPending = nil
		end
	end

	PK.next = nextKicker
	InterruptTrack:SyncPlateKickTextState(nextKicker)

	for i, entry in ipairs(entries) do
		local bar = bars[i]
		if bar then
			if nextKicker ~= nil and entry.guid == nextKicker then
				bar.circle:Show()
			else
				bar.circle:Hide()
			end

			local cd = casted[entry.key]
			local running = entry.remaining > 0 and entry.duration > 0
			local wantKicked = running and cd ~= nil and cd.hasKicked == true
			if wantKicked and bar.showKicked ~= true then
				if SetKickedIcon(bar, cd.kicked) then
					bar.showKicked = true
					bar.iconID = nil
				else
					cd.hasKicked = false
					wantKicked = false
				end
			end

			if wantKicked == false and bar.iconID ~= entry.spellID then
				bar.showKicked = false
				bar.iconID = entry.spellID
				local _, _, icon = InterruptTrack:GetSpellInfo(entry.spellID)
				if icon == nil or icon == 0 then icon = FALLBACKICON end
				bar.icon:SetTexture(icon)
			end

			local r, g, b, colorStr = InterruptTrack:GetClassColor(entry.class)
			local label = entry.name
			if false then
				if entry.unit == "player" or hasAddon[entry.name] == true then label = "[I]" .. label end
				if hasBliZzi[entry.name] == true then label = "[B]" .. label end
			end

			bar.name:SetText("|c" .. colorStr .. label .. "|r")
			if running then
				bar.status:SetValue(entry.remaining / entry.duration)
				bar.status:SetStatusBarColor(r * 0.5, g * 0.5, b * 0.5)
				bar.time:SetText(format("%.1f", entry.remaining))
				if cd and cd.success then
					bar.time:SetTextColor(0.2, 1, 0.2)
				else
					bar.time:SetTextColor(1, 0.3, 0.3)
				end
			else
				bar.status:SetValue(1)
				bar.status:SetStatusBarColor(r, g, b)
				bar.time:SetText(InterruptTrack:Trans("LID_READY"))
				bar.time:SetTextColor(0.2, 1, 0.2)
			end
		end
	end
end

local PREFIX = "InterruptTrack"
local BLIZZIPREFIX = "BliZziIT"
local SPECPREFIX = "LibSpec"
local PLATEICONSIZE = 28
local PLATEICONOFFSET = 20
local markers = {}
local function FirstChar(name)
	if name == nil or name == "" then return "" end
	local b = strbyte(name, 1)
	local len = 1
	if b >= 240 then
		len = 4
	elseif b >= 224 then
		len = 3
	elseif b >= 192 then
		len = 2
	end
	return strsub(name, 1, len)
end

local function GetPlateToken(plate)
	local token = plate.namePlateUnitToken
	if token == nil and plate.UnitFrame then token = plate.UnitFrame.unit end
	return token
end

local function GetPlateMarkFrame(plate)
	if plate.ITMark then return plate.ITMark end
	local frame = CreateFrame("Frame", nil, plate)
	frame:SetSize(PLATEICONSIZE, PLATEICONSIZE)
	frame:SetPoint("LEFT", plate, "RIGHT", PLATEICONOFFSET, 0)
	frame.icon = frame:CreateTexture(nil, "ARTWORK")
	frame.icon:SetAllPoints(frame)
	frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	frame.text:SetPoint("CENTER", frame, "CENTER", 0, 0)
	frame.time = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	frame.time:SetPoint("TOP", frame, "BOTTOM", 0, -2)
	frame:Hide()
	plate.ITMark = frame
	return frame
end

local function GetKickInfo()
	local best = nil
	local guid = GetNextInRotation()
	if guid then
		for i, entry in ipairs(entries) do
			if entry.guid == guid and entry.remaining <= 0 then
				best = entry
				break
			end
		end
	end

	if best == nil then
		for i, entry in ipairs(entries) do
			if best == nil or entry.remaining < best.remaining then best = entry end
		end
	end

	if best == nil then return nil end
	local _, _, icon = InterruptTrack:GetSpellInfo(best.spellID)
	if icon == nil or icon == 0 then icon = FALLBACKICON end
	return {
		["icon"] = icon,
		["initial"] = FirstChar(best.name),
		["remaining"] = best.remaining,
		["ready"] = best.remaining <= 0
	}
end

local function GetUnitByName(name)
	for i, unit in ipairs(UNITS) do
		if Safe(UnitName(unit)) == name then return unit end
	end
	return nil
end

local function GetTargetUnit(unit)
	if unit == "player" then return "target" end
	return unit .. "target"
end

local activeMarkers = {}
function InterruptTrack:UpdatePlates()
	if InterruptTrack.NAMEPLATEFEATURE ~= true then return end
	if C_NamePlate == nil then return end
	wipe(activeMarkers)
	for name, active in pairs(markers) do
		local unit = GetUnitByName(name)
		if unit then
			tinsert(activeMarkers, {
				["target"] = GetTargetUnit(unit)
			})
		end
	end

	local plates = C_NamePlate.GetNamePlates()
	local info = nil
	if #activeMarkers > 0 then info = GetKickInfo() end
	if info == nil then
		for i, plate in pairs(plates) do
			if plate.ITMark then plate.ITMark:Hide() end
		end
		return
	end

	for i, plate in pairs(plates) do
		local token = GetPlateToken(plate)
		local marked = false
		if token then
			for x, tab in ipairs(activeMarkers) do
				if Safe(UnitIsUnit(token, tab.target), false) == true then
					marked = true
					break
				end
			end
		end

		local frame = GetPlateMarkFrame(plate)
		if marked then
			frame.icon:SetTexture(info.icon)
			frame.icon:SetDesaturated(info.ready ~= true)
			frame.text:SetText(info.initial)
			if info.ready then
				frame.time:SetText("")
			else
				frame.time:SetText(format("%.0f", info.remaining))
			end

			frame:Show()
		else
			frame:Hide()
		end
	end
end

local function GetKickBox(guid)
	local box = PK.boxes[guid]
	if box then return box end
	box = CreateFrame("Frame", nil, UIParent)
	box:SetSize(PK.size, PK.size)
	box.border = box:CreateTexture(nil, "BACKGROUND")
	box.border:SetAllPoints(box)
	box.border:SetColorTexture(0, 0, 0, 1)
	box.icon = box:CreateTexture(nil, "ARTWORK")
	box.icon:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
	box.icon:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -1, 1)
	box.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	box.cd = CreateFrame("Cooldown", nil, box, "CooldownFrameTemplate")
	box.cd:SetAllPoints(box.icon)
	if box.cd.SetHideCountdownNumbers then box.cd:SetHideCountdownNumbers(true) end
	if box.cd.SetDrawEdge then box.cd:SetDrawEdge(false) end
	box.overlay = CreateFrame("Frame", nil, box)
	box.overlay:SetAllPoints(box)
	box.time = box.overlay:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	box.time:SetPoint("CENTER", box, "CENTER", 0, 0)
	box.time:SetTextColor(1, 1, 1)
	InterruptTrack:SetFontSize(box.time, 11, "OUTLINE")
	box:Hide()
	PK.boxes[guid] = box
	return box
end

local function SortKickIcons(a, b)
	if a.ready ~= b.ready then return a.ready end
	if a.ready then
		local na = a.guid == PK.next
		local nb = b.guid == PK.next
		if na ~= nb then return na end
	end
	return a.seq < b.seq
end

local function GetPlateAnchor(plate)
	local frame = plate.UnitFrame
	if frame and frame.healthBar and frame.healthBar:IsVisible() then return frame.healthBar end
	return plate
end

local function PaintKickBox(box, icon)
	local entry = icon.entry
	if box.spellID ~= entry.spellID then
		box.spellID = entry.spellID
		local _, _, tex = InterruptTrack:GetSpellInfo(entry.spellID)
		if tex == nil or tex == 0 then tex = FALLBACKICON end
		box.icon:SetTexture(tex)
	end

	if box.class ~= entry.class then
		box.class = entry.class
		local r, g, b = InterruptTrack:GetClassColor(entry.class)
		box.border:SetColorTexture(r or 0, g or 0, b or 0, 1)
	end

	local cd = casted[entry.key]
	if icon.ready == false and cd then
		if box.cdStart ~= cd.start or box.cdDur ~= cd.duration then
			box.cdStart = cd.start
			box.cdDur = cd.duration
			box.cd:SetCooldown(cd.start, cd.duration)
		end

		box.time:SetText(format("%d", math.ceil(entry.remaining)))
	else
		if box.cdStart ~= nil then
			box.cdStart = nil
			box.cdDur = nil
			box.cd:SetCooldown(0, 0)
		end

		box.time:SetText("")
	end
end

function InterruptTrack:UpdatePlateKicks()
	local list = PK.list
	wipe(list)
	if C_NamePlate ~= nil and InterruptTrack:GV(GetDB(), "NAMEPLATEKICKS", true) == true then
		for guid, icon in pairs(PK.icons) do
			icon.entry = nil
			if icon.token then
				for i, entry in ipairs(entries) do
					if entry.key == icon.key then
						icon.entry = entry
						break
					end
				end
			end

			if icon.entry then
				icon.guid = guid
				icon.ready = icon.entry.remaining <= 0
				tinsert(list, icon)
			end
		end
	end

	table.sort(list, SortKickIcons)
	PK.slots = PK.slots or {}
	wipe(PK.slots)
	PK.stamp = (PK.stamp or 0) + 1
	for i, icon in ipairs(list) do
		local plate = C_NamePlate.GetNamePlateForUnit(icon.token)
		if plate then
			local box = GetKickBox(icon.guid)
			local slot = (PK.slots[icon.token] or 0) + 1
			PK.slots[icon.token] = slot
			local anchor = GetPlateAnchor(plate)
			if box:GetParent() ~= plate then
				box:SetParent(plate)
				local level = plate:GetFrameLevel() + 20
				box:SetFrameLevel(level)
				box.cd:SetFrameLevel(level + 1)
				box.overlay:SetFrameLevel(level + 3)
			end

			if box.anchor ~= anchor or box.slot ~= slot then
				box.anchor = anchor
				box.slot = slot
				box:ClearAllPoints()
				box:SetPoint("RIGHT", anchor, "LEFT", -(PK.offset + (slot - 1) * (PK.size + PK.spacing)), 0)
			end

			PaintKickBox(box, icon)
			box.stamp = PK.stamp
			box:Show()
		end
	end

	for guid, box in pairs(PK.boxes) do
		if box.stamp ~= PK.stamp and box:IsShown() then box:Hide() end
	end
end

local PT = {
	["frames"] = {},
	["shield"] = {},
	["canShow"] = nil,
	["cdWakeAt"] = nil,
	["cdGen"] = 0,
	["spellDirty"] = true,
	["spellIDs"] = {},
	["spellNames"] = {},
	["spellHasEntries"] = false,
	["enemyCastSecret"] = nil,
	["probedSecret"] = nil,
	["lastRestricted"] = nil,
	["EXPORT_PREFIX"] = "!IT1!",
	["EXPORT_PLAIN_PREFIX"] = "!IT1P!",
	["B64_CHARS"] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
}

PT.B64_MAP = {}
for i = 1, #PT.B64_CHARS do
	PT.B64_MAP[string.sub(PT.B64_CHARS, i, i)] = i - 1
end

PT.Base64Encode = function(data)
	local chars = PT.B64_CHARS
	local out = {}
	local len = #data
	local i = 1
	while i <= len do
		local b1 = string.byte(data, i) or 0
		local b2 = string.byte(data, i + 1)
		local b3 = string.byte(data, i + 2)
		local n = b1 * 65536 + (b2 or 0) * 256 + (b3 or 0)
		local c1 = math.floor(n / 262144) % 64
		local c2 = math.floor(n / 4096) % 64
		local c3 = math.floor(n / 64) % 64
		local c4 = n % 64
		out[#out + 1] = string.sub(chars, c1 + 1, c1 + 1)
		out[#out + 1] = string.sub(chars, c2 + 1, c2 + 1)
		if b2 ~= nil then
			out[#out + 1] = string.sub(chars, c3 + 1, c3 + 1)
		else
			out[#out + 1] = "="
		end

		if b3 ~= nil then
			out[#out + 1] = string.sub(chars, c4 + 1, c4 + 1)
		else
			out[#out + 1] = "="
		end

		i = i + 3
	end

	return table.concat(out)
end

PT.Base64Decode = function(data)
	if type(data) ~= "string" then return nil end
	local len = #data
	if len == 0 or len % 4 ~= 0 then return nil end
	local map = PT.B64_MAP
	local out = {}
	local i = 1
	while i <= len do
		local s1 = string.sub(data, i, i)
		local s2 = string.sub(data, i + 1, i + 1)
		local s3 = string.sub(data, i + 2, i + 2)
		local s4 = string.sub(data, i + 3, i + 3)
		local v1 = map[s1]
		local v2 = map[s2]
		if v1 == nil or v2 == nil then return nil end
		local pad3 = s3 == "="
		local pad4 = s4 == "="
		if pad3 and not pad4 then return nil end
		local v3 = pad3 and 0 or map[s3]
		local v4 = pad4 and 0 or map[s4]
		if v3 == nil or v4 == nil then return nil end
		local n = v1 * 262144 + v2 * 4096 + v3 * 64 + v4
		out[#out + 1] = string.char(math.floor(n / 65536) % 256)
		if not pad3 then out[#out + 1] = string.char(math.floor(n / 256) % 256) end
		if not pad4 then out[#out + 1] = string.char(n % 256) end
		i = i + 4
	end

	return table.concat(out)
end

PT.CanUseEncodingUtil = function()
	return C_EncodingUtil ~= nil and C_EncodingUtil.SerializeCBOR ~= nil and C_EncodingUtil.DeserializeCBOR ~= nil and C_EncodingUtil.CompressString ~= nil and C_EncodingUtil.DecompressString ~= nil and C_EncodingUtil.EncodeBase64 ~= nil and C_EncodingUtil.DecodeBase64 ~= nil
end

PT.ResolveKnownSpellMeta = function(spellID)
	if type(spellID) ~= "number" or spellID <= 0 then return nil, nil end
	local name, _, icon = InterruptTrack:GetSpellInfo(spellID)
	name = SafeString(name)
	if name == nil and C_Spell and C_Spell.GetSpellName then
		local ok, resolved = pcall(C_Spell.GetSpellName, spellID)
		if ok then name = SafeString(resolved) end
	end

	if IsSecret(icon) or (InterruptTrack.CanAccessValue and InterruptTrack:CanAccessValue(icon) ~= true) then icon = nil end
	if icon == nil and C_Spell and C_Spell.GetSpellTexture then
		local ok, tex = pcall(C_Spell.GetSpellTexture, spellID)
		if ok and IsSecret(tex) == false and (InterruptTrack.CanAccessValue == nil or InterruptTrack:CanAccessValue(tex) == true) then icon = tex end
	end

	return name, icon
end

PT.NormalizeSpellEntry = function(id, name, enabled)
	local numID = tonumber(id)
	if numID ~= nil then
		numID = math.floor(numID)
		if numID <= 0 then numID = nil end
	end

	local cleanName = nil
	if type(name) == "string" then
		cleanName = strtrim(name)
		if cleanName == "" then cleanName = nil end
	end

	if numID ~= nil then
		if cleanName == nil then cleanName = PT.ResolveKnownSpellMeta(numID) end
		return {
			["id"] = numID,
			["name"] = cleanName,
			["enabled"] = enabled ~= false
		}
	end

	if cleanName == nil then return nil end
	return {
		["name"] = cleanName,
		["enabled"] = enabled ~= false
	}
end

PT.SpellEntryKey = function(entry)
	if type(entry) ~= "table" then return nil end
	if type(entry.id) == "number" and entry.id > 0 then return "id:" .. tostring(entry.id) end
	if type(entry.name) == "string" and entry.name ~= "" then return "name:" .. strlower(entry.name) end
	return nil
end

function InterruptTrack:InvalidateSpellFilter()
	PT.spellDirty = true
end

function InterruptTrack:GetKickSpellList()
	local db = GetDB()
	if type(db["NAMEPLATEKICKTEXTSPELLLIST"]) ~= "table" then
		db["NAMEPLATEKICKTEXTSPELLLIST"] = {}
		local legacy = db["NAMEPLATEKICKTEXTSPELLS"]
		if type(legacy) == "string" and strtrim(legacy) ~= "" then
			db["NAMEPLATEKICKTEXTSPELLS"] = nil
			InterruptTrack:AddKickSpellsFromInput(legacy, true)
		end
	end

	return db["NAMEPLATEKICKTEXTSPELLLIST"]
end

function InterruptTrack:GetKickSpellDisplay(entry)
	if type(entry) ~= "table" then return "", FALLBACKICON end
	if type(entry.id) == "number" and entry.id > 0 then
		local liveName, liveIcon = PT.ResolveKnownSpellMeta(entry.id)
		local display = liveName or entry.name or ("#" .. tostring(entry.id))
		if liveName ~= nil and entry.name ~= liveName then entry.name = liveName end
		return display, liveIcon or FALLBACKICON
	end

	return entry.name or "", FALLBACKICON
end

function InterruptTrack:AddKickSpellsFromInput(raw, silent)
	if type(raw) ~= "string" then return 0, 0 end
	local list = InterruptTrack:GetKickSpellList()
	local existing = {}
	for i, entry in ipairs(list) do
		local key = PT.SpellEntryKey(entry)
		if key then existing[key] = true end
	end

	local added = 0
	local skipped = 0
	for token in string.gmatch(raw, "[^,;\r\n]+") do
		token = strtrim(token)
		if token ~= "" then
			local entry = nil
			if strmatch(token, "^%d+$") then
				entry = PT.NormalizeSpellEntry(tonumber(token), nil, true)
			else
				entry = PT.NormalizeSpellEntry(nil, token, true)
			end

			if entry ~= nil then
				local key = PT.SpellEntryKey(entry)
				if key and existing[key] ~= true then
					existing[key] = true
					tinsert(list, entry)
					added = added + 1
				else
					skipped = skipped + 1
				end
			else
				skipped = skipped + 1
			end
		end
	end

	if added > 0 then
		InterruptTrack:InvalidateSpellFilter()
		if silent ~= true then InterruptTrack:UpdatePlateKickText() end
	end

	return added, skipped
end

function InterruptTrack:ToggleKickSpell(index, enabled)
	local list = InterruptTrack:GetKickSpellList()
	local entry = list[index]
	if entry == nil then return false end
	entry.enabled = enabled == true
	InterruptTrack:InvalidateSpellFilter()
	InterruptTrack:UpdatePlateKickText()
	return true
end

function InterruptTrack:RemoveKickSpell(index)
	local list = InterruptTrack:GetKickSpellList()
	if list[index] == nil then return false end
	table.remove(list, index)
	InterruptTrack:InvalidateSpellFilter()
	InterruptTrack:UpdatePlateKickText()
	return true
end

function InterruptTrack:ClearKickSpells()
	local list = InterruptTrack:GetKickSpellList()
	wipe(list)
	InterruptTrack:InvalidateSpellFilter()
	InterruptTrack:UpdatePlateKickText()
end

function InterruptTrack:EncodeSpellListString()
	local list = InterruptTrack:GetKickSpellList()
	local clean = {}
	for i, entry in ipairs(list) do
		local norm = PT.NormalizeSpellEntry(entry.id, entry.name, entry.enabled)
		if norm ~= nil then tinsert(clean, norm) end
	end

	if PT.CanUseEncodingUtil() then
		local ok, result = pcall(function()
			local data = C_EncodingUtil.SerializeCBOR({
				["V"] = 1,
				["SPELLS"] = clean
			})

			return PT.EXPORT_PREFIX .. C_EncodingUtil.EncodeBase64(C_EncodingUtil.CompressString(data))
		end)

		if ok and type(result) == "string" then return result end
	end

	local lines = {"V=1"}
	for i, entry in ipairs(clean) do
		local flag = entry.enabled == false and "0" or "1"
		local idStr = entry.id and tostring(entry.id) or ""
		local nameStr = entry.name and gsub(gsub(entry.name, "|", " "), "[\r\n]", " ") or ""
		lines[#lines + 1] = flag .. "|" .. idStr .. "|" .. nameStr
	end

	return PT.EXPORT_PLAIN_PREFIX .. PT.Base64Encode(table.concat(lines, "\n"))
end

function InterruptTrack:DecodeSpellListString(text)
	if type(text) ~= "string" then return nil end
	text = gsub(text, "%s", "")
	if text == "" then return nil end
	local decoded = nil
	if string.sub(text, 1, #PT.EXPORT_PREFIX) == PT.EXPORT_PREFIX then
		if not PT.CanUseEncodingUtil() then return nil end
		local ok, result = pcall(function()
			local data = C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(string.sub(text, #PT.EXPORT_PREFIX + 1)))
			return C_EncodingUtil.DeserializeCBOR(data)
		end)

		if not ok or type(result) ~= "table" or type(result["SPELLS"]) ~= "table" then return nil end
		decoded = {}
		for i, rawEntry in ipairs(result["SPELLS"]) do
			if type(rawEntry) ~= "table" then return nil end
			local norm = PT.NormalizeSpellEntry(rawEntry.id, rawEntry.name, rawEntry.enabled)
			if norm ~= nil then tinsert(decoded, norm) end
		end

		return decoded
	elseif string.sub(text, 1, #PT.EXPORT_PLAIN_PREFIX) == PT.EXPORT_PLAIN_PREFIX then
		local raw = PT.Base64Decode(string.sub(text, #PT.EXPORT_PLAIN_PREFIX + 1))
		if type(raw) ~= "string" or string.sub(raw, 1, 3) ~= "V=1" then return nil end
		decoded = {}
		local first = true
		for line in string.gmatch(raw, "[^\r\n]+") do
			if first then
				first = false
			else
				local flag, idStr, nameStr = strmatch(line, "^([01])|(%d*)|(.*)$")
				if flag == nil then return nil end
				local norm = PT.NormalizeSpellEntry(idStr ~= "" and tonumber(idStr) or nil, nameStr ~= "" and nameStr or nil, flag == "1")
				if norm ~= nil then tinsert(decoded, norm) end
			end
		end

		return decoded
	end

	return nil
end

function InterruptTrack:ImportSpellListString(text, replace)
	local decoded = InterruptTrack:DecodeSpellListString(text)
	if decoded == nil then return false, 0, 0 end
	local list = InterruptTrack:GetKickSpellList()
	if replace == true then wipe(list) end
	local existing = {}
	for i, entry in ipairs(list) do
		local key = PT.SpellEntryKey(entry)
		if key then existing[key] = true end
	end

	local added = 0
	local skipped = 0
	for i, entry in ipairs(decoded) do
		local key = PT.SpellEntryKey(entry)
		if key and existing[key] ~= true then
			existing[key] = true
			tinsert(list, entry)
			added = added + 1
		else
			skipped = skipped + 1
		end
	end

	InterruptTrack:InvalidateSpellFilter()
	InterruptTrack:UpdatePlateKickText()
	return true, added, skipped
end

PT.ParseSpellFilter = function()
	if PT.spellDirty ~= true then return PT.spellIDs, PT.spellNames, PT.spellHasEntries end
	PT.spellDirty = false
	wipe(PT.spellIDs)
	wipe(PT.spellNames)
	PT.spellHasEntries = false
	local list = InterruptTrack:GetKickSpellList()
	for i, entry in ipairs(list) do
		if type(entry) == "table" and entry.enabled ~= false then
			if type(entry.id) == "number" and entry.id > 0 then
				PT.spellIDs[entry.id] = true
				PT.spellHasEntries = true
			elseif type(entry.name) == "string" and entry.name ~= "" then
				PT.spellNames[strlower(entry.name)] = true
				PT.spellHasEntries = true
			end
		end
	end

	return PT.spellIDs, PT.spellNames, PT.spellHasEntries
end

PT.ExtractReadableCast = function(name, spellID)
	local readableName = SafeString(name)
	local readableID = nil
	if spellID ~= nil and IsSecret(spellID) == false and (InterruptTrack.CanAccessValue == nil or InterruptTrack:CanAccessValue(spellID) == true) and type(spellID) == "number" then readableID = spellID end
	if readableName == nil and spellID ~= nil and C_Spell and C_Spell.GetSpellName then
		local ok, resolved = pcall(C_Spell.GetSpellName, spellID)
		if ok then readableName = SafeString(resolved) end
	end

	return readableID, readableName
end

PT.NotifyRestrictionChange = function()
	local restricted = InterruptTrack:IsSpellListRestricted()
	if PT.lastRestricted ~= restricted then
		PT.lastRestricted = restricted
		if InterruptTrack.UpdateSpellFilterNotice then InterruptTrack:UpdateSpellFilterNotice() end
	end

	return restricted
end

PT.RecordEnemyCastSecrecy = function(isSecret)
	local val = isSecret == true
	if PT.enemyCastSecret == val then return end
	PT.enemyCastSecret = val
	PT.NotifyRestrictionChange()
end

PT.IsHostileUnit = function(unit)
	if type(unit) ~= "string" or IsSecret(unit) then return false end
	if Safe(UnitExists(unit), false) ~= true then return false end
	local ok, hostile = pcall(UnitCanAttack, "player", unit)
	return ok == true and Safe(hostile, false) == true
end

PT.MatchesSpellFilter = function(readableID, readableName)
	if InterruptTrack:GV(GetDB(), "NAMEPLATEKICKTEXTSPELLFILTER", false) ~= true then return true end
	local ids, names, hasEntries = PT.ParseSpellFilter()
	if hasEntries ~= true then return true end
	if readableID == nil and readableName == nil then return true end
	if readableID ~= nil and ids[readableID] == true then return true end
	if readableName ~= nil and names[strlower(readableName)] == true then return true end
	return false
end

function InterruptTrack:IsSpellListRestricted()
	if PT.enemyCastSecret ~= nil then return PT.enemyCastSecret == true end
	if C_Secrets == nil then return false end
	local hasRestrictions = nil
	if C_Secrets.HasSecretRestrictions then
		local ok, res = pcall(C_Secrets.HasSecretRestrictions)
		if ok and res ~= nil and IsSecret(res) == false and (InterruptTrack.CanAccessValue == nil or InterruptTrack:CanAccessValue(res) == true) then hasRestrictions = res == true end
	end

	if hasRestrictions == false then return false end
	if PT.probedSecret ~= nil then return PT.probedSecret == true end
	if hasRestrictions == true then return true end
	return InterruptTrack:IsForever() == true or (InterruptTrack.GetWoWBuild ~= nil and InterruptTrack:GetWoWBuild() == "RETAIL")
end

local function ClampNumber(value, minVal, maxVal, fallback)
	value = tonumber(value)
	if value == nil then return fallback end
	if value < minVal then return minVal end
	if value > maxVal then return maxVal end
	return value
end

local function GetPlateKickTextLabel()
	local custom = InterruptTrack:GV(GetDB(), "NAMEPLATEKICKTEXTCUSTOM", "")
	if type(custom) == "string" then
		custom = strtrim(custom)
		if custom ~= "" then return custom end
	end
	return InterruptTrack:Trans("LID_NAMEPLATEKICKTEXTDEFAULT")
end

local function GetPlateKickTextColor()
	local color = InterruptTrack:GV(GetDB(), "NAMEPLATEKICKTEXTCOLOR", nil)
	if type(color) ~= "table" then return 1, 0.2, 0.2 end
	local r = ClampNumber(color.r or color.R or color[1], 0, 1, 1)
	local g = ClampNumber(color.g or color.G or color[2], 0, 1, 0.2)
	local b = ClampNumber(color.b or color.B or color[3], 0, 1, 0.2)
	return r, g, b
end

local function GetPlateKickTextFrame(unit)
	local frame = PT.frames[unit]
	if frame then return frame end
	frame = CreateFrame("Frame", nil, UIParent)
	frame:SetSize(1, 1)
	frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.text:SetPoint("BOTTOM", frame, "BOTTOM", 0, 0)
	frame.text:SetJustifyH("CENTER")
	frame:Hide()
	PT.frames[unit] = frame
	return frame
end

local function CheckCastInterruptible(isChannel, unit, name, _, _, _, _, _, a7, a8, a9)
	if name == nil then return false, false, nil, nil end
	local notInterruptible = a8
	local spellID = a9
	if isChannel then
		notInterruptible = a7
		spellID = a8
	end

	if IsSecret(notInterruptible) or (InterruptTrack.CanAccessValue and InterruptTrack:CanAccessValue(notInterruptible) ~= true) then return true, PT.shield[unit] ~= true, name, spellID end
	if type(notInterruptible) == "number" then
		if isChannel == false and type(a7) == "boolean" then return true, a7 ~= true, name, notInterruptible end
		return true, true, name, notInterruptible
	end

	return true, notInterruptible ~= true, name, spellID
end

PT.ProbeUnitCastSecret = function(unit)
	if PT.IsHostileUnit(unit) ~= true then return nil end
	if UnitCastingInfo then
		local casting, _, name, spellID = CheckCastInterruptible(false, unit, UnitCastingInfo(unit))
		if casting then
			local readableID, readableName = PT.ExtractReadableCast(name, spellID)
			PT.RecordEnemyCastSecrecy(readableID == nil and readableName == nil)
			return PT.enemyCastSecret
		end
	end

	if UnitChannelInfo then
		local channeling, _, name, spellID = CheckCastInterruptible(true, unit, UnitChannelInfo(unit))
		if channeling then
			local readableID, readableName = PT.ExtractReadableCast(name, spellID)
			PT.RecordEnemyCastSecrecy(readableID == nil and readableName == nil)
			return PT.enemyCastSecret
		end
	end

	if C_Secrets and C_Secrets.ShouldUnitSpellCastingBeSecret then
		local ok, sec = pcall(C_Secrets.ShouldUnitSpellCastingBeSecret, unit)
		if ok and sec ~= nil and IsSecret(sec) == false and (InterruptTrack.CanAccessValue == nil or InterruptTrack:CanAccessValue(sec) == true) then
			local val = sec == true
			if PT.probedSecret ~= val then
				PT.probedSecret = val
				PT.NotifyRestrictionChange()
			end

			return val
		end
	end

	return nil
end

function InterruptTrack:ProbeTargetSpellSecret()
	return PT.ProbeUnitCastSecret("target")
end

function InterruptTrack:ProbeSpellListRestriction()
	local res = PT.ProbeUnitCastSecret("target")
	if res == nil and C_NamePlate then
		for i, plate in pairs(C_NamePlate.GetNamePlates()) do
			local token = GetPlateToken(plate)
			if token and IsSecret(token) == false then
				res = PT.ProbeUnitCastSecret(token)
				if res ~= nil then break end
			end
		end
	end

	return PT.NotifyRestrictionChange()
end

function InterruptTrack:ResetSpellListProbe()
	PT.enemyCastSecret = nil
	PT.probedSecret = nil
	return InterruptTrack:ProbeSpellListRestriction()
end

local function IsUnitCastingInterruptible(unit)
	if type(unit) ~= "string" or IsSecret(unit) then return false end
	if strmatch(unit, "^nameplate%d+$") == nil then return false end
	if Safe(UnitExists(unit), false) ~= true then return false end
	if UnitIsDeadOrGhost and Safe(UnitIsDeadOrGhost(unit), false) == true then return false end
	local ok, hostile = pcall(UnitCanAttack, "player", unit)
	if ok == false or Safe(hostile, false) ~= true then return false end
	if UnitCastingInfo then
		local casting, interruptible, name, spellID = CheckCastInterruptible(false, unit, UnitCastingInfo(unit))
		if casting then
			local readableID, readableName = PT.ExtractReadableCast(name, spellID)
			PT.RecordEnemyCastSecrecy(readableID == nil and readableName == nil)
			if interruptible ~= true then return false end
			return PT.MatchesSpellFilter(readableID, readableName)
		end
	end

	if UnitChannelInfo then
		local channeling, interruptible, name, spellID = CheckCastInterruptible(true, unit, UnitChannelInfo(unit))
		if channeling then
			local readableID, readableName = PT.ExtractReadableCast(name, spellID)
			PT.RecordEnemyCastSecrecy(readableID == nil and readableName == nil)
			if interruptible ~= true then return false end
			return PT.MatchesSpellFilter(readableID, readableName)
		end
	end

	return false
end

local function CanShowPlateKickText(fromBars, knownNext)
	local db = GetDB()
	if InterruptTrack:GV(db, "NAMEPLATEKICKTEXT", false) ~= true then return false, nil end
	if InterruptTrack:GV(db, "NAMEPLATEKICKTEXTONLYNEXT", true) ~= true then return true, nil end
	if UnitIsDeadOrGhost and Safe(UnitIsDeadOrGhost("player"), false) == true then return false, nil end
	local me = Safe(UnitGUID("player"))
	if me == nil then return false, nil end
	local hasReady = false
	local minRem = nil
	for i, entry in ipairs(entries) do
		if fromBars ~= true then entry.remaining, entry.duration = GetRemaining(entry) end
		if entry.guid == me then
			if entry.remaining <= 0 then
				hasReady = true
			elseif minRem == nil or entry.remaining < minRem then
				minRem = entry.remaining
			end
		end
	end

	if hasReady == false then return false, minRem end
	if InterruptTrack:GV(db, "KICKROTATION", true) == true then
		local nextKicker = knownNext
		if fromBars ~= true then
			if IsAnnouncer() == false and syncedNext ~= nil then
				nextKicker = syncedNext
			else
				table.sort(entries, SORTERS["ROTATION"])
				nextKicker = GetNextInRotation()
			end
		end

		return nextKicker == me, nil
	end

	return true, nil
end

local function SchedulePlateKickTextCD(delay)
	if delay == nil or delay <= 0 then return end
	if InterruptTrack.frame and InterruptTrack.frame:IsShown() then return end
	local now = GetTime()
	local wait = delay + 0.05
	local wakeAt = now + wait
	if PT.cdWakeAt ~= nil and PT.cdWakeAt > now and PT.cdWakeAt <= wakeAt then return end
	PT.cdWakeAt = wakeAt
	PT.cdGen = PT.cdGen + 1
	local gen = PT.cdGen
	InterruptTrack:After(wait, function()
		if PT.cdGen ~= gen then return end
		PT.cdWakeAt = nil
		InterruptTrack:UpdatePlateKickText()
	end, "ITPlateKickTextCD")
end

local function EvaluatePlateKickText(unit, canShow, minRem)
	if C_NamePlate == nil or type(unit) ~= "string" or IsSecret(unit) then return end
	if strmatch(unit, "^nameplate%d+$") == nil then return end
	local frame = PT.frames[unit]
	if canShow ~= true then
		if frame and frame:IsShown() then frame:Hide() end
		if minRem ~= nil and minRem > 0 and IsUnitCastingInterruptible(unit) then
			local plate = C_NamePlate.GetNamePlateForUnit(unit)
			if plate ~= nil and not (plate.IsForbidden and plate:IsForbidden()) then SchedulePlateKickTextCD(minRem) end
		end
		return
	end

	if IsUnitCastingInterruptible(unit) ~= true then
		if frame and frame:IsShown() then frame:Hide() end
		return
	end

	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	if plate == nil or (plate.IsForbidden and plate:IsForbidden()) then
		if frame and frame:IsShown() then frame:Hide() end
		return
	end

	frame = frame or GetPlateKickTextFrame(unit)
	local db = GetDB()
	local offset = math.floor(ClampNumber(InterruptTrack:GV(db, "NAMEPLATEKICKTEXTOFFSET", 6), -40, 100, 6) + 0.5)
	local size = math.floor(ClampNumber(InterruptTrack:GV(db, "NAMEPLATEKICKTEXTSIZE", 16), 8, 48, 16) + 0.5)
	local label = GetPlateKickTextLabel()
	local r, g, b = GetPlateKickTextColor()
	if frame:GetParent() ~= plate then frame:SetParent(plate) end
	local level = plate:GetFrameLevel() + 25
	if frame:GetFrameLevel() ~= level then frame:SetFrameLevel(level) end
	if frame.lastPlate ~= plate or frame.lastOffset ~= offset then
		frame.lastPlate = plate
		frame.lastOffset = offset
		frame:ClearAllPoints()
		frame:SetPoint("BOTTOM", plate, "TOP", 0, offset)
	end

	if frame.lastSize ~= size then
		frame.lastSize = size
		InterruptTrack:SetFontSize(frame.text, size, "OUTLINE")
	end

	if frame.lastR ~= r or frame.lastG ~= g or frame.lastB ~= b then
		frame.lastR = r
		frame.lastG = g
		frame.lastB = b
		frame.text:SetTextColor(r, g, b, 1)
	end

	if frame.lastText ~= label then
		frame.lastText = label
		frame.text:SetText(label)
	end

	frame:Show()
end

function InterruptTrack:UpdatePlateKickText(unit)
	local canShow, minRem = CanShowPlateKickText()
	PT.canShow = canShow
	if unit ~= nil then
		EvaluatePlateKickText(unit, canShow, minRem)
		return
	end

	local seen = {}
	if C_NamePlate ~= nil then
		for i, plate in pairs(C_NamePlate.GetNamePlates()) do
			local token = GetPlateToken(plate)
			if token and IsSecret(token) == false then
				seen[token] = true
				EvaluatePlateKickText(token, canShow, minRem)
			end
		end
	end

	for token, frame in pairs(PT.frames) do
		if seen[token] ~= true and frame:IsShown() then frame:Hide() end
	end
end

function InterruptTrack:SyncPlateKickTextState(knownNext)
	local canShow = CanShowPlateKickText(true, knownNext)
	if canShow ~= PT.canShow then InterruptTrack:UpdatePlateKickText() end
end

function InterruptTrack:OnPlateCastEvent(event, unit)
	if event == "PLAYER_ENTERING_WORLD" then
		InterruptTrack:ResetSpellListProbe()
		InterruptTrack:UpdatePlateKickText()
		return
	end

	if event == "PLAYER_DEAD" or event == "PLAYER_UNGHOST" or event == "PLAYER_ALIVE" then
		InterruptTrack:UpdatePlateKickText()
		return
	end

	if type(unit) ~= "string" or IsSecret(unit) or strmatch(unit, "^nameplate%d+$") == nil then return end
	if event == "NAME_PLATE_UNIT_REMOVED" then
		PT.shield[unit] = nil
		local frame = PT.frames[unit]
		if frame and frame:IsShown() then frame:Hide() end
		return
	end

	if event == "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" then
		PT.shield[unit] = true
	elseif event == "UNIT_SPELLCAST_INTERRUPTIBLE" then
		PT.shield[unit] = false
	elseif event == "NAME_PLATE_UNIT_ADDED" or event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_EMPOWER_START" or event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_CHANNEL_STOP" or event == "UNIT_SPELLCAST_EMPOWER_STOP" or event == "UNIT_SPELLCAST_INTERRUPTED" then
		PT.shield[unit] = nil
		if event == "NAME_PLATE_UNIT_ADDED" and PT.enemyCastSecret == nil and PT.probedSecret == nil then PT.ProbeUnitCastSecret(unit) end
	end

	InterruptTrack:UpdatePlateKickText(unit)
end

local function Transmit(msg, channel)
	local ok, ret = pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, channel)
	if ok == false then return false end
	if ret == 0 then
		msgBlocked = false
		return true
	end

	if ret == 11 then msgBlocked = true end
	return false
end

local function GetChannel()
	if IsInInstanceGroup() then return "INSTANCE_CHAT" end
	if HasGroupPeers(IsInRaid, LE_PARTY_CATEGORY_HOME) then return "RAID" end
	if HasGroupPeers(IsInGroup, LE_PARTY_CATEGORY_HOME) then return "PARTY" end
	return nil
end

local function IsRestrictionActive(kind)
	if kind == nil or C_RestrictedActions == nil then return false end
	if type(C_RestrictedActions.GetAddOnRestrictionState) == "function" then
		local ok, state = pcall(C_RestrictedActions.GetAddOnRestrictionState, kind)
		if ok == false or IsSecret(state) or (InterruptTrack.CanAccessValue and InterruptTrack:CanAccessValue(state) ~= true) then return true end
		local inactive = Enum and Enum.AddOnRestrictionState and Enum.AddOnRestrictionState.Inactive or 0
		return state ~= inactive
	end

	if type(C_RestrictedActions.IsAddOnRestrictionActive) == "function" then
		local ok, active = pcall(C_RestrictedActions.IsAddOnRestrictionActive, kind)
		if ok == false or IsSecret(active) or (InterruptTrack.CanAccessValue and InterruptTrack:CanAccessValue(active) ~= true) then return true end
		return active == true
	end

	return false
end

local function DebugRestrictionState(kind)
	if kind == nil then return "n/a" end
	if C_RestrictedActions == nil then return "no-api" end
	if type(C_RestrictedActions.GetAddOnRestrictionState) == "function" then
		local ok, state = pcall(C_RestrictedActions.GetAddOnRestrictionState, kind)
		if ok == false then return "err" end
		return DebugValue(state)
	end

	if type(C_RestrictedActions.IsAddOnRestrictionActive) == "function" then
		local ok, active = pcall(C_RestrictedActions.IsAddOnRestrictionActive, kind)
		if ok == false then return "err" end
		return DebugValue(active)
	end

	return "no-fn"
end

local function IsChatRestricted()
	if C_ChatInfo and type(C_ChatInfo.InChatMessagingLockdown) == "function" then
		local ok, locked = pcall(C_ChatInfo.InChatMessagingLockdown)
		if ok == false or IsSecret(locked) or (InterruptTrack.CanAccessValue and InterruptTrack:CanAccessValue(locked) ~= true) or locked == true then return true end
	end

	if C_RestrictedActions and Enum and Enum.AddOnRestrictionType then
		local types = Enum.AddOnRestrictionType
		if IsRestrictionActive(types.Chat) or IsRestrictionActive(types.Encounter) or IsRestrictionActive(types.ChallengeMode) or IsRestrictionActive(types.PvPMatch) then return true end
	end

	return false
end

local function SafeSpellName(spellID)
	spellID = Safe(spellID)
	if spellID == nil then return nil end
	local ok, name = pcall(InterruptTrack.GetSpellInfo, InterruptTrack, spellID)
	if ok == false then return nil end
	return SafeString(name)
end

local function SendChatSafe(text, channel)
	if IsChatRestricted() then return false end
	text = SafeString(text)
	channel = SafeString(channel)
	if text == nil or channel == nil then return false end
	if channel ~= "PARTY" and channel ~= "RAID" and channel ~= "INSTANCE_CHAT" then return false end
	local sendFunc = nil
	if C_ChatInfo and C_ChatInfo.SendChatMessage then
		sendFunc = C_ChatInfo.SendChatMessage
	elseif SendChatMessage then
		sendFunc = SendChatMessage
	end

	if sendFunc == nil then return false end
	local ok, err = pcall(sendFunc, text, channel)
	if ok == false then
		InterruptTrack:DEBUG("CHAT SEND FAILED", tostring(err))
		return false
	end

	return true
end

local function Send(msg)
	if C_ChatInfo == nil or C_ChatInfo.SendAddonMessage == nil then return end
	local channel = GetChannel()
	if channel == nil then return end
	Transmit(msg, channel)
end

local function GetKnownInterruptMessage()
	local _, class = UnitClass("player")
	class = Safe(class)
	local list = INTERRUPTS[class]
	if list == nil then return "" end
	local known = {}
	for i, tab in ipairs(list) do
		if IsKnownInterrupt(class, tab[1]) then tinsert(known, tab[1]) end
	end
	return table.concat(known, ",")
end

local function ParseKnownInterrupts(value)
	if value == nil then return nil end
	local known = {}
	for spellID in string.gmatch(value, "%d+") do
		spellID = tonumber(spellID)
		if spellID > 0 then known[spellID] = true end
	end
	return known
end

function InterruptTrack:SendMark(active)
	if active then
		Send("M")
	else
		Send("C")
	end
end

function InterruptTrack:SendKick(spellID, duration)
	Send(format("K:%d:%.1f", spellID, duration))
end

local function DoSendHello(force)
	if C_ChatInfo == nil or C_ChatInfo.SendAddonMessage == nil then return end
	local channel = GetChannel()
	if channel == nil then return end
	local now = GetTime()
	if force ~= true and lastHello > 0 and now - lastHello < 5 then return end
	lastHello = now
	local rotation = "0"
	if InterruptTrack:GV(GetDB(), "KICKROTATION", true) == true then rotation = "1" end
	local known = GetKnownInterruptMessage()
	if known == "" then known = "0" end
	Transmit("H:" .. rotation .. ":" .. known, channel)
end

function InterruptTrack:SendHello(force)
	if force == true then
		helloGen = helloGen + 1
		helloPending = false
		DoSendHello(true)
		return
	end

	if GetChannel() == nil then
		helloGen = helloGen + 1
		helloPending = false
		return
	end

	local now = GetTime()
	if lastHello > 0 and now - lastHello < 5 then return end
	if helloPending then return end
	if InterruptTrack.After == nil then
		DoSendHello(false)
		return
	end

	helloPending = true
	helloGen = helloGen + 1
	local gen = helloGen
	InterruptTrack:After(HELLO_DEBOUNCE, function()
		if helloGen ~= gen then return end
		helloPending = false
		DoSendHello(false)
	end, "ITSendHello")
end

local function FindEntryByGUID(guid)
	if SafeString(guid) == nil then return nil end
	for i, entry in ipairs(entries) do
		if entry.guid == guid then return entry end
	end
	return nil
end

local function FindReadyEntryByGUID(guid)
	if SafeString(guid) == nil then return nil end
	local fallback = nil
	for i, entry in ipairs(entries) do
		if entry.guid == guid then
			if entry.remaining <= 0 then return entry end
			if fallback == nil then fallback = entry end
		end
	end
	return fallback
end

local function TruncateUTF8(text, maxBytes)
	if #text <= maxBytes then return text end
	local cut = maxBytes
	local nextByte = string.byte(text, cut + 1)
	if nextByte and nextByte >= 128 and nextByte < 192 then
		while cut > 0 do
			local b = string.byte(text, cut)
			cut = cut - 1
			if b >= 192 or b < 128 then break end
		end
	end

	return string.sub(text, 1, cut)
end

local function FormatChatPart(template, fallback, vars)
	local text = nil
	if type(template) == "string" then
		template = strtrim(template)
		if template ~= "" then text = template end
	end

	if text == nil then text = fallback end
	if type(text) ~= "string" or text == "" then return nil end
	local out = string.gsub(text, "{([%a_]+)}", function(key)
		local val = vars[string.upper(key)]
		if val ~= nil then return val end
		return ""
	end)
	out = string.gsub(out, "[\r\n]", " ")
	out = string.gsub(out, "|[cC]%x%x%x%x%x%x%x%x", "")
	out = string.gsub(out, "|[rRnN]", "")
	out = string.gsub(out, "|([%a|])", "%1")
	out = string.gsub(out, "%(%s*%)", "")
	out = string.gsub(out, "%[%s*%]", "")
	out = string.gsub(out, "%s+", " ")
	out = strtrim(out)
	if out == "" then return nil end
	return out
end

function InterruptTrack:FormatAnnounceChat(kickerName, kickerSpell, nowName, nowSpell, nextName, nextSpell)
	local db = GetDB()
	local vars = {
		["KICKER"] = kickerName,
		["SPELL"] = kickerSpell,
		["NOW"] = nowName,
		["NOW_SPELL"] = nowSpell,
		["NEXT"] = nextName,
		["NEXT_SPELL"] = nextSpell
	}
	local parts = {}
	if kickerName then
		local part = FormatChatPart(InterruptTrack:GV(db, "ANNOUNCEKICKMSG", ""), InterruptTrack:Trans("LID_ANNOUNCEKICKMSG_DEFAULT"), vars)
		if part then tinsert(parts, part) end
	end

	if nowName then
		local part = FormatChatPart(InterruptTrack:GV(db, "ANNOUNCENOWMSG", ""), InterruptTrack:Trans("LID_ANNOUNCENOWMSG_DEFAULT"), vars)
		if part then tinsert(parts, part) end
	end

	if nextName then
		local part = FormatChatPart(InterruptTrack:GV(db, "ANNOUNCENEXTMSG", ""), InterruptTrack:Trans("LID_ANNOUNCENEXTMSG_DEFAULT"), vars)
		if part then tinsert(parts, part) end
	end

	if #parts == 0 then return nil end
	local msg = TruncateUTF8(table.concat(parts, " | "), 255)
	msg = strtrim(msg)
	if msg == "" then return nil end
	return msg
end

function InterruptTrack:AnnounceChat(kickerGUID, kickerSpellID, nowGUID, nextGUID)
	if InterruptTrack:GV(GetDB(), "ANNOUNCEKICKCHAT", false) ~= true then return false end
	if IsChatRestricted() then
		InterruptTrack:DEBUG("CHAT ANNOUNCE SKIPPED: chat restricted")
		return "locked"
	end

	local channel = GetChannel()
	if channel == nil then
		InterruptTrack:DEBUG("CHAT ANNOUNCE SKIPPED: no group channel")
		return false
	end

	kickerGUID = SafeString(kickerGUID)
	nowGUID = SafeString(nowGUID)
	nextGUID = SafeString(nextGUID)
	local throttleKey = kickerGUID or nowGUID
	if throttleKey == nil then return false end
	local now = GetTime()
	if lastChatAnnounce[throttleKey] ~= nil and now - lastChatAnnounce[throttleKey] < CHATANNOUNCECD then return false end
	local kickerEntry = FindEntryByGUID(kickerGUID)
	local kickerName = kickerEntry and SafeString(kickerEntry.name) or nil
	local kickerSpell = nil
	if kickerName then
		local spellID = Safe(kickerSpellID)
		if spellID == nil and kickerEntry then spellID = kickerEntry.spellID end
		kickerSpell = SafeSpellName(spellID)
	end

	local nowEntry = FindReadyEntryByGUID(nowGUID)
	local nowName = nowEntry and SafeString(nowEntry.name) or nil
	local nowSpell = nowName and SafeSpellName(nowEntry.spellID) or nil
	local nextEntry = FindReadyEntryByGUID(nextGUID)
	local nextName = nextEntry and SafeString(nextEntry.name) or nil
	local nextSpell = nextName and SafeSpellName(nextEntry.spellID) or nil
	local msg = InterruptTrack:FormatAnnounceChat(kickerName, kickerSpell, nowName, nowSpell, nextName, nextSpell)
	if msg == nil then
		InterruptTrack:DEBUG("CHAT ANNOUNCE SKIPPED: empty message")
		return false
	end

	if SendChatSafe(msg, channel) then
		lastChatAnnounce[throttleKey] = now
		InterruptTrack:DEBUG("CHAT ANNOUNCE", msg)
		return true
	end

	return false
end

function InterruptTrack:AnnounceNext(guid, secondGuid)
	if guid ~= nil then Send("N:" .. guid) end
	return InterruptTrack:AnnounceChat(lastKicker, lastKickSpell, guid, secondGuid)
end

function InterruptTrack:HasAddon(name)
	return hasAddon[name] == true
end

function InterruptTrack:SetMark(active)
	if InterruptTrack.NAMEPLATEFEATURE ~= true then return end
	local me = Safe(UnitName("player"))
	if me == nil then return end
	if active then
		markers[me] = true
	else
		markers[me] = nil
	end

	InterruptTrack:SendMark(active)
	InterruptTrack:UpdatePlates()
end

function InterruptTrack:IsMarking()
	local me = Safe(UnitName("player"))
	return me ~= nil and markers[me] ~= nil
end

function InterruptTrack:OnSpecMessage(msg, sender)
	if msg == nil or sender == nil then return end
	local spec = tonumber(strmatch(msg, "^(%d+),"))
	if spec == nil then return end
	local name = strsplit("-", sender)
	if specs[name] == spec then return end
	specs[name] = spec
	InterruptTrack:DEBUG("SPEC detected", name, spec)
	InterruptTrack:UpdateRoster()
end

function InterruptTrack:OnBliZziMessage(sender)
	if sender == nil then return end
	local name = strsplit("-", sender)
	if hasBliZzi[name] then return end
	hasBliZzi[name] = true
	InterruptTrack:DEBUG("BLIZZI detected", name)
	InterruptTrack:UpdateBars()
end

function InterruptTrack:OnAddonMessage(msg, sender)
	if msg == nil or sender == nil then return end
	local name = strsplit("-", sender)
	if name == Safe(UnitName("player")) then return end
	hasAddon[name] = true
	local cmd, a, b = strsplit(":", msg)
	if cmd == "H" then
		local rotation = a == "1"
		local available = ParseKnownInterrupts(b)
		local availabilityChanged = available ~= nil
		if available then knownInterrupts[name] = available end
		if hasRotation[name] ~= rotation or availabilityChanged then
			hasRotation[name] = rotation
			InterruptTrack:RefreshAnnouncer()
			InterruptTrack:UpdateRoster()
		end
		return
	end

	if cmd == "N" then
		local unit = GetUnitByName(name)
		if unit == nil then return end
		local guid = Safe(UnitGUID(unit))
		if guid == nil or guid ~= announcer then return end
		syncedNext = a
		InterruptTrack:DEBUG("NEXT from", name, tostring(a))
		InterruptTrack:UpdateBars()
		return
	end

	if cmd == "K" then
		local spellID = tonumber(a)
		local duration = tonumber(b)
		if spellID == nil or duration == nil then return end
		local unit = GetUnitByName(name)
		if unit == nil then return end
		local guid = Safe(UnitGUID(unit))
		if guid == nil then return end
		local key = GetKey(guid, spellID)
		local isNew = casted[key] == nil
		local now = GetTime()
		casted[key] = {
			["start"] = now,
			["duration"] = duration
		}

		if pending.time ~= nil and now - pending.time <= GetWindow(spellID) then
			casted[key].success = true
			casted[key].kicked = pending.kicked
			casted[key].hasKicked = pending.hasKicked
			AddPlateKick(pending.plate, key)
			pending.time = nil
		end

		SetLastKicker(guid, spellID)
		InterruptTrack:DEBUG("KICK from", name, spellID, duration)
		if isNew then
			InterruptTrack:UpdateRoster()
		else
			InterruptTrack:UpdateBars()
		end
		return
	end

	if cmd == "C" then
		markers[name] = nil
	elseif cmd == "M" then
		markers[name] = true
	else
		return
	end

	InterruptTrack:UpdatePlates()
end

local markButton = CreateFrame("Button", "ITMarkButton", UIParent)
markButton:SetSize(1, 1)
markButton:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -200, 200)
markButton:SetAlpha(0)
markButton:RegisterForClicks("AnyDown")
markButton:SetScript("OnClick", function() InterruptTrack:MarkTarget() end)
function InterruptTrack:ApplyKeybind()
	if InterruptTrack.NAMEPLATEFEATURE ~= true then return end
	if InCombatLockdown() then return end
	ClearOverrideBindings(markButton)
	local key = InterruptTrack:GV(GetDB(), "MARKKEY", nil)
	if key == nil or key == "" then return end
	SetOverrideBindingClick(markButton, true, key, "ITMarkButton")
end

function InterruptTrack:MarkTarget()
	if InterruptTrack.NAMEPLATEFEATURE ~= true then return end
	if InterruptTrack:IsMarking() then
		InterruptTrack:SetMark(false)
		InterruptTrack:MSG(InterruptTrack:Trans("LID_MARKTARGETCLEARED"))
		return
	end

	if Safe(UnitExists("target"), true) ~= true then
		InterruptTrack:MSG(InterruptTrack:Trans("LID_MARKNOTARGET"))
		return
	end

	InterruptTrack:SetMark(true)
	InterruptTrack:MSG(InterruptTrack:Trans("LID_MARKTARGETSET"), Safe(UnitName("target"), ""))
end

function InterruptTrack:CheckSecrets()
	InterruptTrack:MSG("target exists", DebugValue(UnitExists("target")), "guid", DebugValue(UnitGUID("target")))
	if C_NamePlate == nil then
		InterruptTrack:MSG("C_NamePlate missing")
		return
	end

	local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, "target")
	InterruptTrack:MSG("GetNamePlateForUnit(target)", tostring(ok), tostring(plate))
	if ok and plate then InterruptTrack:MSG("  token", tostring(plate.namePlateUnitToken)) end
	local ok2, plate2 = pcall(C_NamePlate.GetNamePlateForUnit, "target", true)
	InterruptTrack:MSG("GetNamePlateForUnit(target, true)", tostring(ok2), tostring(plate2))
	if ok2 and plate2 then InterruptTrack:MSG("  token", tostring(plate2.namePlateUnitToken)) end
	local count = 0
	for i, p in pairs(C_NamePlate.GetNamePlates()) do
		count = count + 1
		local token = GetPlateToken(p)
		local highlight = "?"
		if p.UnitFrame and p.UnitFrame.selectionHighlight then highlight = tostring(p.UnitFrame.selectionHighlight:IsShown()) end
		InterruptTrack:MSG("plate", tostring(token), DebugValue(UnitName(token)), "guid", DebugValue(UnitGUID(token)), "isTarget", DebugValue(UnitIsUnit(token, "target")), "highlight", highlight)
	end

	InterruptTrack:MSG("plate count", count)
	InterruptTrack:MSG("group", tostring(Safe(IsInGroup(), false)), "| instance group", tostring(IsInInstanceGroup()), "| messages blocked", tostring(msgBlocked))
	local lockdownState = "no-api"
	if C_ChatInfo and type(C_ChatInfo.InChatMessagingLockdown) == "function" then
		local lockOk, locked = pcall(C_ChatInfo.InChatMessagingLockdown)
		if lockOk then
			lockdownState = DebugValue(locked)
		else
			lockdownState = "err"
		end
	end

	local rTypes = Enum and Enum.AddOnRestrictionType or nil
	InterruptTrack:MSG("chat announce", tostring(InterruptTrack:GV(GetDB(), "ANNOUNCEKICKCHAT", false) == true), "| channel", tostring(GetChannel()), "| rotation", tostring(InterruptTrack:GV(GetDB(), "KICKROTATION", true) == true), "| isAnnouncer", tostring(IsAnnouncer()), "| announcer", DebugValue(announcer))
	InterruptTrack:MSG("chat restricted", tostring(IsChatRestricted()), "| lockdown", lockdownState, "| Chat", DebugRestrictionState(rTypes and rTypes.Chat), "| Encounter", DebugRestrictionState(rTypes and rTypes.Encounter), "| ChallengeMode", DebugRestrictionState(rTypes and rTypes.ChallengeMode), "| PvPMatch", DebugRestrictionState(rTypes and rTypes.PvPMatch))
	InterruptTrack:MSG("spell list restricted", tostring(InterruptTrack:IsSpellListRestricted()), "| observed", tostring(PT.enemyCastSecret), "| probed", tostring(PT.probedSecret))
	for i, unit in ipairs(UNITS) do
		if Safe(UnitExists(unit), false) then
			local name = Safe(UnitName(unit), unit)
			local mine = unit == "player" or hasAddon[name] == true
			InterruptTrack:MSG("member", name, "| InterruptTrack", tostring(mine), "| BliZzi", tostring(hasBliZzi[name] == true), "| spec", tostring(specs[name]))
		end
	end

	for token, n in pairs(castStats) do
		InterruptTrack:MSG("cast events", token, n)
	end
end

local markedPlates = {}
local function BuildMarkedPlates()
	wipe(markedPlates)
	if C_NamePlate == nil then return end
	for i, plate in pairs(C_NamePlate.GetNamePlates()) do
		local token = GetPlateToken(plate)
		if token then
			local index = Safe(GetRaidTargetIndex(token))
			if index then
				tinsert(markedPlates, {
					["token"] = token,
					["index"] = index
				})
			end
		end
	end
end

local function GetTargetMark(unit)
	if #markedPlates == 0 then return nil end
	local target = "target"
	if unit ~= "player" then target = unit .. "target" end
	if Safe(UnitExists(target), true) ~= true then return nil end
	for i, tab in ipairs(markedPlates) do
		if Safe(UnitIsUnit(tab.token, target), false) == true then return tab.index end
	end
	return nil
end

function InterruptTrack:UpdateMarks()
	if self.frame == nil then return end
	local show = InterruptTrack:GV(GetDB(), "SHOWRAIDMARK", true)
	if show then BuildMarkedPlates() end
	for i, entry in ipairs(entries) do
		local bar = bars[i]
		if bar then
			local index = nil
			if show then index = GetTargetMark(entry.unit) end
			if index ~= bar.markIndex then
				bar.markIndex = index
				if index then
					bar.mark:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. index)
					bar.mark:Show()
				else
					bar.mark:Hide()
				end
			end
		end
	end
end

function InterruptTrack:SavePosition()
	local p1, _, p3, p4, p5 = self.frame:GetPoint()
	p4 = InterruptTrack:Grid(p4)
	p5 = InterruptTrack:Grid(p5)
	InterruptTrack:SV(GetDB(), "ITFrame", {p1, "UIParent", p3, p4, p5})
	self.frame:ClearAllPoints()
	self.frame:SetPoint(p1, "UIParent", p3, p4, p5)
end

function InterruptTrack:CreateMainFrame()
	if self.frame then return end
	self.frame = CreateFrame("Frame", "ITFrame", UIParent)
	self.frame:SetSize(200, 24)
	self.frame.empty = self.frame:CreateTexture(nil, "BACKGROUND")
	self.frame.empty:SetAllPoints(self.frame)
	self.frame.empty:SetColorTexture(0, 0, 0, 0.5)
	self.frame.empty:Hide()
	self.frame.emptyText = self.frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	self.frame.emptyText:SetPoint("CENTER", self.frame, "CENTER", 0, 0)
	self.frame.emptyText:SetText("Interrupts")
	self.frame.emptyText:SetTextColor(1, 1, 1)
	self.frame.emptyText:Hide()
	self.frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	InterruptTrack:SetClampedToScreen(self.frame, true)
	self.frame:SetMovable(true)
	self.frame:EnableMouse(true)
	self.frame:RegisterForDrag("LeftButton")
	self.frame:SetScript("OnDragStart", function(sel)
		if InCombatLockdown() then
			InterruptTrack:MSG(InterruptTrack:Trans("LID_CANTBEMOVEDINCOMBAT"))
			return
		end

		InterruptTrack:ShowGrid(sel)
		sel:StartMoving()
	end)

	self.frame:SetScript("OnDragStop", function(sel)
		InterruptTrack:HideGrid(sel)
		sel:StopMovingOrSizing()
		InterruptTrack:SavePosition()
		InterruptTrack:MSG(InterruptTrack:Trans("LID_SAVEDNEWPOSITION"))
	end)

	local p1, p2, p3, p4, p5 = unpack(InterruptTrack:GV(GetDB(), "ITFrame", {}))
	if p1 then
		self.frame:ClearAllPoints()
		self.frame:SetPoint(p1, p2, p3, p4, p5)
	end

	self.frame:SetScript("OnUpdate", function(sel, ela)
		elapsed = elapsed + ela
		if elapsed >= 0.05 then
			elapsed = 0
			InterruptTrack:UpdateBars()
			InterruptTrack:UpdatePlateKicks()
		end

		markElapsed = markElapsed + ela
		if markElapsed >= 0.25 then
			markElapsed = 0
			InterruptTrack:UpdateMarks()
			InterruptTrack:UpdatePlates()
		end
	end)

	InterruptTrack:UpdateRoster()
end

local castFrames = {}
local function OnCastEvent(sel, event, unit, castGUID, spellID)
	local key = "secret-unit"
	if IsSecret(unit) == false then
		key = unit
		if IsSecret(spellID) then
			key = unit .. " (secret id"
			if C_Spell and C_Spell.GetSpellName then
				local ok, name = pcall(C_Spell.GetSpellName, spellID)
				if ok and name and IsSecret(name) == false then
					key = key .. ", NAME OK)"
				else
					key = key .. ", name secret)"
				end
			else
				key = key .. ")"
			end
		end
	end

	castStats[key] = (castStats[key] or 0) + 1
	InterruptTrack:OnCast(unit, spellID)
end

for i, unit in ipairs(UNITS) do
	local frame = CreateFrame("Frame")
	frame:SetScript("OnEvent", OnCastEvent)
	if C_EventUtils == nil or C_EventUtils.IsEventValid("UNIT_SPELLCAST_SUCCEEDED") then frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", unit, PETUNITS[i]) end
	castFrames[i] = frame
end

local eventFrame = CreateFrame("Frame")
InterruptTrack:RegisterEvent(eventFrame, "PLAYER_ENTERING_WORLD")
InterruptTrack:RegisterEvent(eventFrame, "GROUP_ROSTER_UPDATE")
InterruptTrack:RegisterEvent(eventFrame, "PLAYER_ROLES_ASSIGNED")
InterruptTrack:RegisterEvent(eventFrame, "PLAYER_SPECIALIZATION_CHANGED")
InterruptTrack:RegisterEvent(eventFrame, "SPELLS_CHANGED")
InterruptTrack:RegisterEvent(eventFrame, "UNIT_SPELLCAST_INTERRUPTED")
InterruptTrack:RegisterEvent(eventFrame, "UNIT_SPELLCAST_CHANNEL_STOP")
InterruptTrack:RegisterEvent(eventFrame, "NAME_PLATE_UNIT_ADDED")
InterruptTrack:RegisterEvent(eventFrame, "NAME_PLATE_UNIT_REMOVED")
InterruptTrack:RegisterEvent(eventFrame, "CHAT_MSG_ADDON")
InterruptTrack:RegisterEvent(eventFrame, "PLAYER_TARGET_CHANGED")
InterruptTrack:RegisterEvent(eventFrame, "ZONE_CHANGED_NEW_AREA")
InterruptTrack:RegisterEvent(eventFrame, "PLAYER_REGEN_DISABLED")
InterruptTrack:RegisterEvent(eventFrame, "PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(sel, event, ...)
	if event == "ZONE_CHANGED_NEW_AREA" then
		InterruptTrack:ResetSpellListProbe()
		InterruptTrack:UpdateVisibility()
	elseif event == "PLAYER_REGEN_DISABLED" then
		InterruptTrack:UpdateVisibility(true)
	elseif event == "PLAYER_REGEN_ENABLED" then
		InterruptTrack:UpdateVisibility(false)
	elseif event == "UNIT_SPELLCAST_INTERRUPTED" then
		local unit, castGUID, spellID = ...
		InterruptTrack:DEBUG("EVENT INTERRUPTED", DebugValue(unit), DebugValue(castGUID), DebugValue(spellID))
		InterruptTrack:OnInterrupted(unit, spellID)
	elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
		local unit, _, spellID, interruptedBy = ...
		if interruptedBy ~= nil then
			InterruptTrack:DEBUG("EVENT CHANNEL STOP", DebugValue(unit), DebugValue(spellID))
			InterruptTrack:OnInterrupted(unit, spellID)
		end
	elseif event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
		if event == "NAME_PLATE_UNIT_ADDED" then
			InterruptTrack:OnPlateAdded(...)
		else
			InterruptTrack:OnPlateRemoved(...)
		end

		InterruptTrack:UpdatePlates()
	elseif event == "PLAYER_TARGET_CHANGED" then
		InterruptTrack:OnTargetChanged()
	elseif event == "CHAT_MSG_ADDON" then
		local prefix, msg, _, sender = ...
		if InterruptTrack.CanAccessValues and InterruptTrack:CanAccessValues(prefix, msg, sender) ~= true then return end
		if IsSecret(prefix) or IsSecret(msg) or IsSecret(sender) then return end
		if prefix == PREFIX then
			InterruptTrack:OnAddonMessage(msg, sender)
		elseif prefix == BLIZZIPREFIX then
			InterruptTrack:OnBliZziMessage(sender)
		elseif prefix == SPECPREFIX then
			InterruptTrack:OnSpecMessage(msg, sender)
		end
	else
		InterruptTrack:UpdateRoster()
	end
end)

local plateCastFrame = CreateFrame("Frame")
for i, ev in ipairs({
	"PLAYER_ENTERING_WORLD",
	"PLAYER_DEAD",
	"PLAYER_UNGHOST",
	"PLAYER_ALIVE",
	"NAME_PLATE_UNIT_ADDED",
	"NAME_PLATE_UNIT_REMOVED",
	"UNIT_SPELLCAST_START",
	"UNIT_SPELLCAST_STOP",
	"UNIT_SPELLCAST_DELAYED",
	"UNIT_SPELLCAST_FAILED",
	"UNIT_SPELLCAST_SUCCEEDED",
	"UNIT_SPELLCAST_INTERRUPTED",
	"UNIT_SPELLCAST_CHANNEL_START",
	"UNIT_SPELLCAST_CHANNEL_STOP",
	"UNIT_SPELLCAST_INTERRUPTIBLE",
	"UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
	"UNIT_SPELLCAST_EMPOWER_START",
	"UNIT_SPELLCAST_EMPOWER_STOP"
}) do
	InterruptTrack:RegisterEvent(plateCastFrame, ev)
end

plateCastFrame:SetScript("OnEvent", function(sel, event, unit) InterruptTrack:OnPlateCastEvent(event, unit) end)

function InterruptTrack:ToggleDebug()
	debug = not debug
	local valid = C_EventUtils ~= nil and C_EventUtils.IsEventValid("UNIT_SPELLCAST_INTERRUPTED")
	InterruptTrack:MSG("DEBUG", tostring(debug), "| EVENT VALID", tostring(valid), "| REGISTERED", tostring(eventFrame:IsEventRegistered("UNIT_SPELLCAST_INTERRUPTED")), "| MY GUID", DebugValue(UnitGUID("player")))
end
