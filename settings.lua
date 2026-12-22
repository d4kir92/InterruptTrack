-- By D4KiR
local _, InterruptTrack = ...
InterruptTrack:SetAddonOutput()
local itset = nil
local whatsNew = nil
local whatsNewPending = false
local DEFAULT_WIDTH = 580
local DEFAULT_HEIGHT = 520
local MIN_WIDTH = 510
local MIN_HEIGHT = 240
function InterruptTrack:ToggleSettings()
	if itset == nil then return end
	itset:Toggle()
end

function InterruptTrack:IsSettingsOpen()
	return itset ~= nil and itset:IsShown() == true
end

local function OnSlash(msg)
	local cmd = ""
	if msg then cmd = strlower(strtrim(msg)) end
	if cmd == "debug" then
		InterruptTrack:ToggleDebug()
		return
	end

	if cmd == "check" then
		InterruptTrack:CheckSecrets()
		return
	end

	InterruptTrack:ToggleSettings()
end

local function GetCollapsed(key)
	if key == nil then return nil end
	if type(InterruptTrackG) ~= "table" then return nil end
	if type(InterruptTrackG["COLLAPSED"]) ~= "table" then return nil end
	return InterruptTrackG["COLLAPSED"][key]
end

local function SetCollapsed(key, collapsed)
	if key == nil then return end
	if type(InterruptTrackG) ~= "table" then return end
	if type(InterruptTrackG["COLLAPSED"]) ~= "table" then InterruptTrackG["COLLAPSED"] = {} end
	if collapsed then
		InterruptTrackG["COLLAPSED"][key] = true
	else
		InterruptTrackG["COLLAPSED"][key] = nil
	end
end

local function GetConfig(key, default)
	local value = InterruptTrack:GV(InterruptTrackG, key, default)
	InterruptTrack:SV(InterruptTrackG, key, value)
	return value
end

local function AddCategory(key, level)
	itset:AddCategory({
		["label"] = "LID_" .. key,
		["key"] = key,
		["search"] = key,
		["level"] = level
	})
end

local function AddCheckbox(key, default, func, tooltip, added)
	return itset:AddCheckbox({
		["label"] = "LID_" .. key,
		["search"] = key,
		["value"] = GetConfig(key, default),
		["tooltip"] = tooltip,
		["added"] = added,
		["func"] = function(value)
			InterruptTrack:SV(InterruptTrackG, key, value)
			if func then func(value) end
		end
	})
end

local function AddSlider(key, default, min, max, step, decimals, func, added)
	return itset:AddSlider({
		["label"] = "LID_" .. key,
		["search"] = key,
		["value"] = GetConfig(key, default),
		["min"] = min,
		["max"] = max,
		["step"] = step,
		["decimals"] = decimals,
		["added"] = added,
		["func"] = function(value)
			InterruptTrack:SV(InterruptTrackG, key, value)
			if func then func(value) end
		end
	})
end

local function AddEditbox(key, default, placeholder, maxLetters, func, tooltip, added)
	return itset:AddEditbox({
		["label"] = "LID_" .. key,
		["search"] = key,
		["value"] = GetConfig(key, default),
		["placeholder"] = placeholder,
		["maxLetters"] = maxLetters,
		["tooltip"] = tooltip,
		["added"] = added,
		["func"] = function(value)
			InterruptTrack:SV(InterruptTrackG, key, value)
			if func then func(value) end
		end
	})
end

local function AddColorPicker(key, default, hasOpacity, func, added)
	return itset:AddColorPicker({
		["label"] = "LID_" .. key,
		["search"] = key,
		["value"] = GetConfig(key, default),
		["hasOpacity"] = hasOpacity,
		["added"] = added,
		["func"] = function(r, g, b, a)
			InterruptTrack:SV(InterruptTrackG, key, {
				["r"] = r,
				["g"] = g,
				["b"] = b,
				["a"] = a
			})

			if func then func(r, g, b, a) end
		end
	})
end

local function AddKeybind(key, default, func)
	itset:AddKeybind({
		["label"] = "LID_" .. key,
		["search"] = key,
		["value"] = GetConfig(key, default),
		["func"] = function(value)
			InterruptTrack:SV(InterruptTrackG, key, value)
			if func then func(value) end
		end
	})
end

local function AddDropdown(key, default, choices, func, added)
	itset:AddDropdown({
		["label"] = "LID_" .. key,
		["search"] = key,
		["value"] = GetConfig(key, default),
		["choices"] = choices,
		["added"] = added,
		["func"] = function(value)
			InterruptTrack:SV(InterruptTrackG, key, value)
			if func then func(value) end
		end
	})
end

function InterruptTrack:InitSettings()
	local title = format("|T%s:16:16:0:0|t InterruptTrack v%s", InterruptTrack:GetAddonIcon(), InterruptTrack:GetVersion())
	itset = InterruptTrack:CreateUIWindow({
		["name"] = "InterruptTrackSettings",
		["pTab"] = {"CENTER"},
		["width"] = math.max(MIN_WIDTH, GetConfig("WINDOWWIDTH", DEFAULT_WIDTH)),
		["height"] = math.max(MIN_HEIGHT, GetConfig("WINDOWHEIGHT", DEFAULT_HEIGHT)),
		["minWidth"] = MIN_WIDTH,
		["minHeight"] = MIN_HEIGHT,
		["navigation"] = true,
		["onResize"] = function(width, height)
			InterruptTrack:SV(InterruptTrackG, "WINDOWWIDTH", width)
			InterruptTrack:SV(InterruptTrackG, "WINDOWHEIGHT", height)
		end,
		["getCollapsed"] = function(key) return GetCollapsed(key) end,
		["setCollapsed"] = function(key, collapsed) SetCollapsed(key, collapsed) end,
		["title"] = title
	})

	InterruptTrackG["WHATSNEW"] = InterruptTrackG["WHATSNEW"] or {}
	if InterruptTrack.CreateUIWhatsNew then
		whatsNew = InterruptTrack:CreateUIWhatsNew({
			["name"] = "InterruptTrackWhatsNew",
			["title"] = title,
			["db"] = InterruptTrackG["WHATSNEW"],
			["since"] = "2026-12-21",
			["getSettings"] = function() return itset end
		})
	end

	itset:SuspendLayout()
	itset:AddSearch()
	itset:AddDiscordFooter("https://discord.gg/qFurNgNqgm")
	AddCategory("GENERAL")
	AddCheckbox("MMBTN", true, function(value)
		if value then
			InterruptTrack:ShowMMBtn("InterruptTrack")
		else
			InterruptTrack:HideMMBtn("InterruptTrack")
		end
	end)

	if whatsNew then whatsNew:AddSettingsCheckbox(itset, "2026-12-21") end

	if InterruptTrack.NAMEPLATEFEATURE == true then AddKeybind("MARKKEY", nil, function() InterruptTrack:ApplyKeybind() end) end
	AddCategory("DISPLAY")
	AddDropdown("SORTBY", "ROLE", InterruptTrack:GetSortModes(), function() InterruptTrack:UpdateBars() end)
	AddCheckbox("SHOWRAIDMARK", true, function() InterruptTrack:UpdateMarks() end)
	AddCategory("BAR", 2)
	AddDropdown("BARTEXTURE", "BLIZZARD", InterruptTrack:GetBarTextures(), function()
		InterruptTrack:ApplyLayout()
		InterruptTrack:UpdateBars()
	end, "2026-12-21")
	AddSlider("BARWIDTH", 200, 100, 400, 5, 0, function() InterruptTrack:ApplyLayout() end)
	AddSlider("BARHEIGHT", 24, 10, 60, 1, 0, function() InterruptTrack:ApplyLayout() end)
	AddSlider("BARSPACING", 2, 0, 20, 1, 0, function() InterruptTrack:ApplyLayout() end)
	AddSlider("FONTSIZE", math.max(8, math.min(32, math.floor(GetConfig("BARHEIGHT", 24) * 0.5))), 8, 32, 1, 0, function() InterruptTrack:ApplyLayout() end, "2026-12-21")
	AddCategory("VISIBILITY", 2)
	AddCheckbox("SHOWSOLO", false, function() InterruptTrack:UpdateVisibility() end, nil, "2026-12-21")
	AddCheckbox("SHOWPARTY", true, function() InterruptTrack:UpdateVisibility() end, nil, "2026-12-21")
	AddCheckbox("SHOWRAID", true, function() InterruptTrack:UpdateVisibility() end, nil, "2026-12-21")
	AddCheckbox("SHOWDUNGEON", true, function() InterruptTrack:UpdateVisibility() end, nil, "2026-12-21")
	AddCheckbox("SHOWPVP", true, function() InterruptTrack:UpdateVisibility() end, nil, "2026-12-21")
	AddCheckbox("ONLYINCOMBAT", false, function() InterruptTrack:UpdateVisibility() end, nil, "2026-12-21")
	AddCategory("ROTATION")
	local function IsKickRotationEnabled()
		return InterruptTrack:GV(InterruptTrackG, "KICKROTATION", true) == true
	end

	local kickRotationCb = AddCheckbox("KICKROTATION", true, function()
		itset:UpdateDependencies()
		InterruptTrack:SendHello(true)
		InterruptTrack:RefreshAnnouncer()
		InterruptTrack:UpdateBars()
		InterruptTrack:UpdatePlateKickText()
	end)
	local skipHealerCb = itset:AddDependency(AddCheckbox("ROTATIONSKIPHEALER", true, function()
		InterruptTrack:UpdateBars()
		InterruptTrack:UpdatePlateKickText()
	end), IsKickRotationEnabled)
	itset:AddRequirement(skipHealerCb, kickRotationCb)
	AddCategory("CHATANNOUNCE", 2)
	local function IsAnnounceChatEnabled()
		return InterruptTrack:GV(InterruptTrackG, "ANNOUNCEKICKCHAT", false) == true
	end

	local announceChatCb = AddCheckbox("ANNOUNCEKICKCHAT", false, function() itset:UpdateDependencies() end, "LID_ANNOUNCEKICKCHAT_TOOLTIP", "2026-12-21")
	local announceChatChildren = {
		AddEditbox("ANNOUNCEKICKMSG", "", "LID_ANNOUNCEKICKMSG_DEFAULT", 120, nil, "LID_ANNOUNCEKICKMSG_TOOLTIP", "2026-12-22"),
		AddEditbox("ANNOUNCENOWMSG", "", "LID_ANNOUNCENOWMSG_DEFAULT", 120, nil, "LID_ANNOUNCENOWMSG_TOOLTIP", "2026-12-22"),
		AddEditbox("ANNOUNCENEXTMSG", "", "LID_ANNOUNCENEXTMSG_DEFAULT", 120, nil, "LID_ANNOUNCENEXTMSG_TOOLTIP", "2026-12-22")
	}
	for _, child in ipairs(announceChatChildren) do
		itset:AddDependency(child, IsAnnounceChatEnabled)
		itset:AddRequirement(child, announceChatCb)
	end
	AddCategory("NAMEPLATE")
	AddCheckbox("NAMEPLATEKICKS", true, function() InterruptTrack:UpdatePlateKicks() end, "LID_NAMEPLATEKICKS_TOOLTIP")
	AddCategory("KICKTEXT", 2)
	local function IsPlateKickTextEnabled()
		return InterruptTrack:GV(InterruptTrackG, "NAMEPLATEKICKTEXT", false) == true
	end

	local plateKickTextCb = AddCheckbox("NAMEPLATEKICKTEXT", false, function()
		itset:UpdateDependencies()
		InterruptTrack:UpdatePlateKickText()
	end, "LID_NAMEPLATEKICKTEXT_TOOLTIP", "2026-12-22")
	local plateKickTextChildren = {
		AddCheckbox("NAMEPLATEKICKTEXTONLYNEXT", true, function() InterruptTrack:UpdatePlateKickText() end, "LID_NAMEPLATEKICKTEXTONLYNEXT_TOOLTIP", "2026-12-22"),
		AddEditbox("NAMEPLATEKICKTEXTCUSTOM", "", "LID_NAMEPLATEKICKTEXTDEFAULT", 40, function() InterruptTrack:UpdatePlateKickText() end, "LID_NAMEPLATEKICKTEXTCUSTOM_TOOLTIP", "2026-12-22"),
		AddSlider("NAMEPLATEKICKTEXTOFFSET", 6, -40, 100, 1, 0, function() InterruptTrack:UpdatePlateKickText() end, "2026-12-22"),
		AddSlider("NAMEPLATEKICKTEXTSIZE", 16, 8, 48, 1, 0, function() InterruptTrack:UpdatePlateKickText() end, "2026-12-22"),
		AddColorPicker("NAMEPLATEKICKTEXTCOLOR", {
			["r"] = 1,
			["g"] = 0.2,
			["b"] = 0.2,
			["a"] = 1
		}, false, function() InterruptTrack:UpdatePlateKickText() end, "2026-12-22")
	}
	for _, child in ipairs(plateKickTextChildren) do
		itset:AddDependency(child, IsPlateKickTextEnabled)
		itset:AddRequirement(child, plateKickTextCb)
	end
	itset:UpdateDependencies()
	itset:ResumeLayout()
	if itset.HookScript then
		itset:HookScript("OnShow", function() InterruptTrack:UpdateVisibility() end)
		itset:HookScript("OnHide", function() InterruptTrack:UpdateVisibility() end)
	end
end

local eventFrame = CreateFrame("Frame")
local function TryShowWhatsNew()
	if whatsNew == nil then return end
	if InCombatLockdown and InterruptTrack:CanAccessValue(InCombatLockdown()) and InCombatLockdown() == true then
		whatsNewPending = true
		eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end

	whatsNewPending = false
	whatsNew:ShowIfNew()
end

eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:SetScript("OnEvent", function(self, event, ...)
	if event == "PLAYER_LOGIN" then
		InterruptTrackG = InterruptTrackG or {}
		InterruptTrack:SetVersion()
		InterruptTrack:InitSettings()
		InterruptTrack:CreateMainFrame()
		InterruptTrack:ApplyKeybind()
		if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
			C_ChatInfo.RegisterAddonMessagePrefix("InterruptTrack")
			C_ChatInfo.RegisterAddonMessagePrefix("BliZziIT")
			C_ChatInfo.RegisterAddonMessagePrefix("LibSpec")
		end

		InterruptTrack:AddSlash("interrupttrack", OnSlash)
		InterruptTrack:CreateMinimapButton({
			["name"] = "InterruptTrack",
			["icon"] = InterruptTrack:GetAddonIcon(),
			["var"] = nil,
			["dbtab"] = InterruptTrackG,
			["vTT"] = {{format("|T%s:16:16:0:0|t InterruptTrack", InterruptTrack:GetAddonIcon()),"v" .. InterruptTrack:GetVersion()}, {InterruptTrack:Trans("LID_LEFTCLICK"), InterruptTrack:Trans("LID_OPENSETTINGS")}, {InterruptTrack:Trans("LID_RIGHTCLICK"), InterruptTrack:Trans("LID_OPENSETTINGS")}, {InterruptTrack:Trans("LID_SHIFTRIGHTCLICK"), InterruptTrack:Trans("LID_HIDEMINIMAPBUTTON")}},
			["funcL"] = function() InterruptTrack:ToggleSettings() end,
			["funcR"] = function() InterruptTrack:ToggleSettings() end,
			["funcSR"] = function()
				InterruptTrack:SV(InterruptTrackG, "MMBTN", false)
				InterruptTrack:MSG(InterruptTrack:Trans("LID_MINIMAPBUTTONISNOWHIDDEN"))
				InterruptTrack:HideMMBtn("InterruptTrack")
			end,
			["dbkey"] = "MMBTN"
		})
	elseif event == "PLAYER_ENTERING_WORLD" then
		self:UnregisterEvent("PLAYER_ENTERING_WORLD")
		InterruptTrack:After(2, TryShowWhatsNew, "InterruptTrackWhatsNew")
	elseif event == "PLAYER_REGEN_ENABLED" then
		self:UnregisterEvent("PLAYER_REGEN_ENABLED")
		if whatsNewPending then TryShowWhatsNew() end
	end
end)
