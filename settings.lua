-- By D4KiR
local _, InterruptTrack = ...
InterruptTrack:SetAddonOutput()
local itset = nil
local spellFilterNotice = nil
local spellListCat = nil
local spellListTable = nil
local spellListToolbar = nil
local spellImportWindow = nil
local designDropdown = nil
local whatsNew = nil
local whatsNewPending = false
local DEFAULT_WIDTH = 700
local DEFAULT_HEIGHT = 540
local MIN_WIDTH = 580
local MIN_HEIGHT = 300
local VALID_DESIGNS = {
	["modern"] = true,
	["materialdark"] = true,
	["materiallight"] = true,
	["forever"] = true
}
local SL = {
	["ROW_HEIGHT"] = 24,
	["HEADER_HEIGHT"] = 22,
	["MAX_ROWS"] = 8,
	["sortKey"] = "name",
	["ascending"] = true,
	["scrollOffset"] = 0,
	["confirmClearGen"] = 0,
	["confirmClear"] = false,
	["sorted"] = {}
}
function InterruptTrack:ToggleSettings()
	if itset == nil then return end
	itset:Toggle()
end

function InterruptTrack:IsSettingsOpen()
	return itset ~= nil and itset:IsShown() == true
end

function InterruptTrack:UpdateSpellFilterNotice()
	if itset == nil or spellFilterNotice == nil then return end
	local restricted = InterruptTrack.IsSpellListRestricted ~= nil and InterruptTrack:IsSpellListRestricted() == true
	if spellFilterNotice.UpdateLabel then spellFilterNotice:UpdateLabel() end
	itset:SetElementShown(spellFilterNotice, restricted)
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

local function AddCategory(key, level, collapsed, hideInNav, desc, navIcon, navSection)
	return itset:AddCategory({
		["label"] = "LID_" .. key,
		["key"] = key,
		["search"] = key,
		["level"] = level,
		["collapsed"] = collapsed,
		["hideInNav"] = hideInNav,
		["desc"] = desc,
		["navIcon"] = navIcon,
		["navSection"] = navSection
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
	return itset:AddDropdown({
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

local function SetSolidTexture(texture, r, g, b, a)
	if InterruptTrack.UI and InterruptTrack.UI.SetSolidColor then
		InterruptTrack.UI:SetSolidColor(texture, r, g, b, a)
	elseif texture.SetColorTexture then
		texture:SetColorTexture(r, g, b, a)
	else
		texture:SetTexture("Interface\\Buttons\\WHITE8X8")
		texture:SetVertexColor(r, g, b, a)
	end
end

function InterruptTrack:GetDesign()
	local value = GetConfig("DESIGN", "modern")
	if type(value) ~= "string" or VALID_DESIGNS[value] ~= true then value = "modern" end
	return value
end

local function ApplyCustomControlsTheme()
	local design = InterruptTrack:GetDesign()
	local p = InterruptTrack.GetUIPalette and InterruptTrack:GetUIPalette(design) or nil
	local isLight = design == "materiallight"
	if spellFilterNotice ~= nil then
		if isLight then
			SetSolidTexture(spellFilterNotice.bg, 0.36, 0.25, 0.06, 0.92)
			SetSolidTexture(spellFilterNotice.bar, 0.95, 0.68, 0.12, 1)
			spellFilterNotice.text:SetTextColor(1, 0.95, 0.8, 1)
		else
			SetSolidTexture(spellFilterNotice.bg, 0.22, 0.14, 0.02, 0.78)
			SetSolidTexture(spellFilterNotice.bar, 0.95, 0.7, 0.15, 1)
			spellFilterNotice.text:SetTextColor(1, 0.9, 0.6, 1)
		end
	end

	if spellListTable ~= nil then
		local bgCol = p and p.cardBg or {0.05, 0.06, 0.08, 0.55}
		local borderCol = p and p.cardBorder or {0.35, 0.35, 0.38, 0.65}
		local headCol = p and p.cardHead or {0.12, 0.13, 0.16, 0.85}
		local headTxt = p and (p.sectionText or p.labelText) or {1, 0.82, 0}
		local rowEven = p and p.rowEven or {1, 1, 1, 0.03}
		local rowOdd = p and p.rowOdd or {0, 0, 0, 0.08}
		local rowHover = p and p.rowHover or {1, 1, 1, 0.07}
		local txtCol = p and p.text or {1, 1, 1}
		local mutedCol = p and p.muted or {0.65, 0.65, 0.65}
		local trackCol = p and p.trackBg or {0.15, 0.16, 0.2, 0.6}
		local thumbCol = p and p.scrollThumb or {0.65, 0.68, 0.75, 0.85}
		if spellListTable.bg then SetSolidTexture(spellListTable.bg, bgCol[1], bgCol[2], bgCol[3], bgCol[4] or 0.85) end
		if spellListTable.topBorder then SetSolidTexture(spellListTable.topBorder, borderCol[1], borderCol[2], borderCol[3], borderCol[4] or 0.85) end
		if spellListTable.botBorder then SetSolidTexture(spellListTable.botBorder, borderCol[1], borderCol[2], borderCol[3], borderCol[4] or 0.85) end
		if spellListTable.headBg then SetSolidTexture(spellListTable.headBg, headCol[1], headCol[2], headCol[3], headCol[4] or 0.95) end
		if spellListTable.scrollTrackBg then SetSolidTexture(spellListTable.scrollTrackBg, trackCol[1], trackCol[2], trackCol[3], trackCol[4] or 0.8) end
		if spellListTable.scrollThumb then SetSolidTexture(spellListTable.scrollThumb, thumbCol[1], thumbCol[2], thumbCol[3], thumbCol[4] or 0.9) end
		if spellListTable.emptyText then spellListTable.emptyText:SetTextColor(mutedCol[1], mutedCol[2], mutedCol[3], 1) end
		for i, btn in ipairs(spellListTable.headers or {}) do
			btn.label:SetTextColor(headTxt[1], headTxt[2], headTxt[3], 1)
		end

		for i, row in ipairs(spellListTable.rows or {}) do
			local rc = (i % 2 == 0) and rowEven or rowOdd
			if row.rBg then SetSolidTexture(row.rBg, rc[1], rc[2], rc[3], rc[4] or 0.6) end
			if row.rHl then SetSolidTexture(row.rHl, rowHover[1], rowHover[2], rowHover[3], rowHover[4] or 0.35) end
			row.idText:SetTextColor(txtCol[1], txtCol[2], txtCol[3], 1)
			row.nameText:SetTextColor(txtCol[1], txtCol[2], txtCol[3], 1)
		end
	end
end

function InterruptTrack:SetDesign(value)
	if type(value) ~= "string" or VALID_DESIGNS[value] ~= true then value = "modern" end
	InterruptTrackG = InterruptTrackG or {}
	InterruptTrack:SV(InterruptTrackG, "DESIGN", value)
	if InterruptTrack.SetUIDesign ~= nil then InterruptTrack:SetUIDesign(value) end
	if itset ~= nil and itset.SetDesign ~= nil then itset:SetDesign(value) end
	if designDropdown ~= nil and designDropdown.SetValue ~= nil and designDropdown.value ~= value then designDropdown:SetValue(value) end
	ApplyCustomControlsTheme()
end

local function AddNotice(key, search)
	local frame = CreateFrame("Frame", nil, itset.content)
	frame:SetSize(math.max(1, itset.contentWidth - 8), 44)
	local bg = frame:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(frame)
	SetSolidTexture(bg, 0.22, 0.14, 0.02, 0.78)
	local bar = frame:CreateTexture(nil, "BORDER")
	bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
	bar:SetWidth(3)
	SetSolidTexture(bar, 0.95, 0.7, 0.15, 1)
	local icon = frame:CreateTexture(nil, "ARTWORK")
	icon:SetSize(16, 16)
	icon:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -8)
	icon:SetTexture("Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew")
	local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	text:SetPoint("TOPLEFT", frame, "TOPLEFT", 28, -7)
	text:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -7)
	text:SetJustifyH("LEFT")
	text:SetWordWrap(true)
	text:SetTextColor(1, 0.9, 0.6, 1)
	local initialText = InterruptTrack:Trans(key)
	text:SetText(initialText)
	frame.bg = bg
	frame.bar = bar
	frame.icon = icon
	frame.text = text
	function frame:OnLayout(width)
		local textW = math.max(80, (width or 300) - 36)
		self.text:SetWidth(textW)
		local h = math.max(36, math.ceil((self.text:GetStringHeight() or 24) + 14))
		self:SetHeight(h)
		return h
	end

	local element = InterruptTrack.UI:Add(itset, frame, 44, initialText, true, search)
	function frame:UpdateLabel()
		local newText = InterruptTrack:Trans(key)
		self.text:SetText(newText)
		if InterruptTrack.UI and InterruptTrack.UI.SetLabel then InterruptTrack.UI:SetLabel(element, newText) end
	end

	return frame
end

local function UpdateSpellListHeader()
	if spellListCat == nil or spellListCat.Label == nil then return end
	local count = #InterruptTrack:GetKickSpellList()
	local label = format("%s (%d)", InterruptTrack:Trans("LID_SPELLLIST"), count)
	spellListCat.Label:SetText(label)
	if InterruptTrack.UI and InterruptTrack.UI.SetLabel and spellListCat.element then InterruptTrack.UI:SetLabel(spellListCat.element, label) end
end

local function CreateImportExportWindow()
	local win = InterruptTrack:CreateUIWindowFrame("InterruptTrackSpellImportExport", UIParent, InterruptTrack:GetWoWBuild() ~= "RETAIL" and "BasicFrameTemplateWithInset" or nil)
	win:SetSize(480, 340)
	win:SetPoint("CENTER")
	win:SetFrameStrata("DIALOG")
	win:SetToplevel(true)
	win:SetMovable(true)
	win:EnableMouse(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	if win.CloseButton then win.CloseButton:SetScript("OnClick", function() win:Hide() end) end
	if win.TitleText then win.TitleText:SetText(InterruptTrack:Trans("LID_SPELLLIST_IMPORTEXPORT_TITLE")) end
	local sf = CreateFrame("ScrollFrame", "InterruptTrackSpellImportExportScroll", win, "UIPanelScrollFrameTemplate")
	sf:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -30)
	sf:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -34, 62)
	local bg = sf:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(sf)
	SetSolidTexture(bg, 0.04, 0.04, 0.06, 0.7)
	local eb = CreateFrame("EditBox", "InterruptTrackSpellImportExportEditBox", sf)
	eb:SetMultiLine(true)
	eb:SetAutoFocus(false)
	eb:SetMaxLetters(0)
	eb:SetFontObject(ChatFontNormal)
	eb:SetSize(420, 230)
	eb:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
	sf:SetScrollChild(eb)
	sf:SetScript("OnMouseDown", function() eb:SetFocus() end)
	local status = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	status:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 16, 40)
	status:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -16, 40)
	status:SetJustifyH("LEFT")
	status:SetText("")
	local exportBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	exportBtn:SetSize(120, 24)
	exportBtn:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 14, 10)
	exportBtn:SetText(InterruptTrack:Trans("LID_EXPORT"))
	exportBtn:SetScript("OnClick", function()
		local text = InterruptTrack:EncodeSpellListString()
		if text == nil then return end
		eb:SetText(text)
		eb:SetFocus()
		eb:HighlightText()
		status:SetTextColor(0.6, 0.9, 1, 1)
		status:SetText(format(InterruptTrack:Trans("LID_SPELLLIST_EXPORTED"), #InterruptTrack:GetKickSpellList()))
	end)

	local mergeBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	mergeBtn:SetSize(145, 24)
	mergeBtn:SetPoint("BOTTOM", win, "BOTTOM", 10, 10)
	mergeBtn:SetText(InterruptTrack:Trans("LID_IMPORTMERGE"))
	mergeBtn:SetScript("OnClick", function()
		local ok, added, skipped = InterruptTrack:ImportSpellListString(eb:GetText(), false)
		if ok ~= true then
			status:SetTextColor(1, 0.45, 0.45, 1)
			status:SetText(InterruptTrack:Trans("LID_IMPORTINVALID"))
			return
		end

		InterruptTrack:RefreshSpellListUI()
		status:SetTextColor(0.55, 0.95, 0.85, 1)
		status:SetText(format(InterruptTrack:Trans("LID_SPELLLIST_IMPORTED"), added, skipped))
	end)

	local replaceBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	replaceBtn:SetSize(145, 24)
	replaceBtn:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -14, 10)
	replaceBtn:SetText(InterruptTrack:Trans("LID_IMPORTREPLACE"))
	replaceBtn:SetScript("OnClick", function()
		local ok, added, skipped = InterruptTrack:ImportSpellListString(eb:GetText(), true)
		if ok ~= true then
			status:SetTextColor(1, 0.45, 0.45, 1)
			status:SetText(InterruptTrack:Trans("LID_IMPORTINVALID"))
			return
		end

		InterruptTrack:RefreshSpellListUI()
		status:SetTextColor(0.55, 0.95, 0.85, 1)
		status:SetText(format(InterruptTrack:Trans("LID_SPELLLIST_IMPORTED"), added, skipped))
	end)

	win.EditBox = eb
	win.Status = status
	win.ExportBtn = exportBtn
	win.MergeBtn = mergeBtn
	win.ReplaceBtn = replaceBtn
	if not InterruptTrack:IsGamepadUI() and UISpecialFrames and not tContains(UISpecialFrames, "InterruptTrackSpellImportExport") then tinsert(UISpecialFrames, "InterruptTrackSpellImportExport") end
	win:Hide()
	return win
end

function InterruptTrack:ToggleSpellListImportExport()
	if spellImportWindow == nil then spellImportWindow = CreateImportExportWindow() end
	if spellImportWindow:IsShown() then
		spellImportWindow:Hide()
		return
	end

	if spellImportWindow.TitleText then spellImportWindow.TitleText:SetText(InterruptTrack:Trans("LID_SPELLLIST_IMPORTEXPORT_TITLE")) end
	spellImportWindow.ExportBtn:SetText(InterruptTrack:Trans("LID_EXPORT"))
	spellImportWindow.MergeBtn:SetText(InterruptTrack:Trans("LID_IMPORTMERGE"))
	spellImportWindow.ReplaceBtn:SetText(InterruptTrack:Trans("LID_IMPORTREPLACE"))
	local list = InterruptTrack:GetKickSpellList()
	if #list > 0 then
		local encoded = InterruptTrack:EncodeSpellListString() or ""
		spellImportWindow.EditBox:SetText(encoded)
		spellImportWindow.Status:SetTextColor(0.6, 0.9, 1, 1)
		spellImportWindow.Status:SetText(format(InterruptTrack:Trans("LID_SPELLLIST_EXPORTED"), #list))
	else
		spellImportWindow.EditBox:SetText("")
		spellImportWindow.Status:SetText("")
	end

	spellImportWindow:Show()
	spellImportWindow:Raise()
	if #list > 0 then
		spellImportWindow.EditBox:SetFocus()
		spellImportWindow.EditBox:HighlightText()
	end
end

local function BuildSortedSpellRows()
	wipe(SL.sorted)
	local list = InterruptTrack:GetKickSpellList()
	for index, entry in ipairs(list) do
		local displayName, icon = InterruptTrack:GetKickSpellDisplay(entry)
		tinsert(SL.sorted, {
			["index"] = index,
			["entry"] = entry,
			["id"] = type(entry.id) == "number" and entry.id or 0,
			["name"] = displayName,
			["nameLower"] = strlower(displayName or ""),
			["icon"] = icon,
			["enabled"] = entry.enabled ~= false
		})
	end

	table.sort(SL.sorted, function(a, b)
		local av, bv
		if SL.sortKey == "enabled" then
			av = a.enabled and 1 or 0
			bv = b.enabled and 1 or 0
		elseif SL.sortKey == "id" then
			av = a.id
			bv = b.id
		else
			av = a.nameLower
			bv = b.nameLower
		end

		if av ~= bv then
			if SL.ascending then return av < bv end
			return av > bv
		end

		if a.nameLower ~= b.nameLower then return a.nameLower < b.nameLower end
		if a.id ~= b.id then return a.id < b.id end
		return a.index < b.index
	end)

	return SL.sorted
end

local function AddSpellListToolbar()
	local holder = CreateFrame("Frame", nil, itset.content)
	holder:SetSize(math.max(1, itset.contentWidth - 8), 28)
	local box = CreateFrame("EditBox", nil, holder, "InputBoxTemplate")
	box:SetHeight(22)
	box:SetAutoFocus(false)
	box:SetMaxLetters(500)
	local hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	hint:SetPoint("LEFT", box, "LEFT", 4, 0)
	hint:SetPoint("RIGHT", box, "RIGHT", -4, 0)
	hint:SetJustifyH("LEFT")
	hint:SetText(InterruptTrack:Trans("LID_NAMEPLATEKICKTEXTSPELLS_PLACEHOLDER"))
	local function UpdateHint()
		if box:GetText() == "" then
			hint:Show()
		else
			hint:Hide()
		end
	end

	UpdateHint()
	box:SetScript("OnTextChanged", UpdateHint)
	box:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
	local addBtn = CreateFrame("Button", nil, holder, "UIPanelButtonTemplate")
	addBtn:SetHeight(22)
	addBtn:SetText(InterruptTrack:Trans("LID_ADD"))
	local ioBtn = CreateFrame("Button", nil, holder, "UIPanelButtonTemplate")
	ioBtn:SetHeight(22)
	ioBtn:SetText(InterruptTrack:Trans("LID_IMPORTEXPORT"))
	local clearBtn = CreateFrame("Button", nil, holder, "UIPanelButtonTemplate")
	clearBtn:SetHeight(22)
	clearBtn:SetText(InterruptTrack:Trans("LID_CLEAR"))
	local function DoAdd()
		local added = InterruptTrack:AddKickSpellsFromInput(box:GetText())
		if added > 0 then
			box:SetText("")
			UpdateHint()
			InterruptTrack:RefreshSpellListUI()
		end

		box:ClearFocus()
	end

	addBtn:SetScript("OnClick", DoAdd)
	box:SetScript("OnEnterPressed", DoAdd)
	ioBtn:SetScript("OnClick", function() InterruptTrack:ToggleSpellListImportExport() end)
	clearBtn:SetScript("OnClick", function()
		if #InterruptTrack:GetKickSpellList() == 0 then return end
		if SL.confirmClear ~= true then
			SL.confirmClear = true
			SL.confirmClearGen = SL.confirmClearGen + 1
			local gen = SL.confirmClearGen
			clearBtn:SetText(InterruptTrack:Trans("LID_CONFIRM"))
			InterruptTrack:After(3, function()
				if SL.confirmClearGen ~= gen then return end
				SL.confirmClear = false
				clearBtn:SetText(InterruptTrack:Trans("LID_CLEAR"))
			end, "ITClearSpellConfirm")
			return
		end

		SL.confirmClear = false
		SL.confirmClearGen = SL.confirmClearGen + 1
		clearBtn:SetText(InterruptTrack:Trans("LID_CLEAR"))
		InterruptTrack:ClearKickSpells()
		InterruptTrack:RefreshSpellListUI()
	end)

	box:HookScript("OnEnter", function(sel)
		GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
		GameTooltip:SetText(InterruptTrack:Trans("LID_NAMEPLATEKICKTEXTSPELLS_TOOLTIP"), 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	box:HookScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
	if itset.SkinEditBox then itset:SkinEditBox(box, false) end
	if itset.SkinButton then
		itset:SkinButton(addBtn)
		itset:SkinButton(ioBtn)
		itset:SkinButton(clearBtn)
	end

	holder.box = box
	holder.hint = hint
	holder.addBtn = addBtn
	holder.ioBtn = ioBtn
	holder.clearBtn = clearBtn
	function holder:OnLayout(width)
		local totalW = math.max(200, width or 340)
		local clearW = 64
		local ioW = 104
		local addW = 54
		local gap = 6
		local boxW = math.max(70, totalW - clearW - ioW - addW - gap * 3 - 6)
		box:ClearAllPoints()
		box:SetPoint("LEFT", holder, "LEFT", 4, 0)
		box:SetWidth(boxW)
		addBtn:ClearAllPoints()
		addBtn:SetPoint("LEFT", box, "RIGHT", gap, 0)
		addBtn:SetWidth(addW)
		ioBtn:ClearAllPoints()
		ioBtn:SetPoint("LEFT", addBtn, "RIGHT", gap, 0)
		ioBtn:SetWidth(ioW)
		clearBtn:ClearAllPoints()
		clearBtn:SetPoint("LEFT", ioBtn, "RIGHT", gap, 0)
		clearBtn:SetWidth(clearW)
		return 28
	end

	function holder:SetEnabled(value)
		local enabled = value == true
		if box.SetEnabled then
			box:SetEnabled(enabled)
		elseif enabled then
			box:Enable()
		else
			box:Disable()
		end

		box:EnableMouse(enabled)
		if not enabled then box:ClearFocus() end
		addBtn:SetEnabled(enabled)
		ioBtn:SetEnabled(enabled)
		clearBtn:SetEnabled(enabled)
	end

	local element = InterruptTrack.UI:Add(itset, holder, 28, InterruptTrack:Trans("LID_NAMEPLATEKICKTEXTSPELLS"), true, "NAMEPLATEKICKTEXTSPELLS SPELLLIST EXPORT IMPORT")
	function holder:UpdateLabel()
		hint:SetText(InterruptTrack:Trans("LID_NAMEPLATEKICKTEXTSPELLS_PLACEHOLDER"))
		addBtn:SetText(InterruptTrack:Trans("LID_ADD"))
		ioBtn:SetText(InterruptTrack:Trans("LID_IMPORTEXPORT"))
		clearBtn:SetText(SL.confirmClear and InterruptTrack:Trans("LID_CONFIRM") or InterruptTrack:Trans("LID_CLEAR"))
		if InterruptTrack.UI and InterruptTrack.UI.SetLabel then InterruptTrack.UI:SetLabel(element, InterruptTrack:Trans("LID_NAMEPLATEKICKTEXTSPELLS")) end
	end

	return holder
end

local function AddSpellListTable()
	local frame = CreateFrame("Frame", nil, itset.content)
	frame:SetSize(math.max(1, itset.contentWidth - 8), 60)
	local bg = frame:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(frame)
	SetSolidTexture(bg, 0.05, 0.06, 0.08, 0.55)
	local topBorder = frame:CreateTexture(nil, "BORDER")
	topBorder:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	topBorder:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	topBorder:SetHeight(1)
	SetSolidTexture(topBorder, 0.35, 0.35, 0.38, 0.65)
	local botBorder = frame:CreateTexture(nil, "BORDER")
	botBorder:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
	botBorder:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
	botBorder:SetHeight(1)
	SetSolidTexture(botBorder, 0.35, 0.35, 0.38, 0.65)
	local header = CreateFrame("Frame", nil, frame)
	header:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
	header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
	header:SetHeight(SL.HEADER_HEIGHT)
	local headBg = header:CreateTexture(nil, "BACKGROUND")
	headBg:SetAllPoints(header)
	SetSolidTexture(headBg, 0.12, 0.13, 0.16, 0.85)
	local function MakeHeaderBtn(key, labelKey, justify)
		local btn = CreateFrame("Button", nil, header)
		btn:SetHeight(SL.HEADER_HEIGHT)
		btn.label = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		btn.label:SetPoint("LEFT", btn, "LEFT", 4, 0)
		btn.label:SetPoint("RIGHT", btn, "RIGHT", -4, 0)
		btn.label:SetJustifyH(justify or "LEFT")
		local hl = btn:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints(btn)
		SetSolidTexture(hl, 1, 1, 1, 0.08)
		btn.sortKey = key
		btn.labelKey = labelKey
		btn:SetScript("OnClick", function()
			if SL.sortKey == key then
				SL.ascending = not SL.ascending
			else
				SL.sortKey = key
				SL.ascending = key ~= "enabled"
			end

			InterruptTrack:RefreshSpellListUI()
		end)

		return btn
	end

	local hActive = MakeHeaderBtn("enabled", "LID_SPELLLIST_ACTIVE", "CENTER")
	local hID = MakeHeaderBtn("id", "LID_SPELLLIST_ID", "LEFT")
	local hSpell = MakeHeaderBtn("name", "LID_SPELLLIST_SPELL", "LEFT")
	local scrollTrack = CreateFrame("Frame", nil, frame)
	scrollTrack:SetWidth(6)
	local scrollTrackBg = scrollTrack:CreateTexture(nil, "BACKGROUND")
	scrollTrackBg:SetAllPoints(scrollTrack)
	SetSolidTexture(scrollTrackBg, 0.15, 0.16, 0.2, 0.6)
	local scrollThumb = scrollTrack:CreateTexture(nil, "OVERLAY")
	SetSolidTexture(scrollThumb, 0.65, 0.68, 0.75, 0.85)
	scrollTrack:Hide()
	local emptyText = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	emptyText:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -(SL.HEADER_HEIGHT + 8))
	emptyText:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -(SL.HEADER_HEIGHT + 8))
	emptyText:SetJustifyH("CENTER")
	emptyText:SetText(InterruptTrack:Trans("LID_SPELLLIST_EMPTY"))
	local rows = {}
	for i = 1, SL.MAX_ROWS do
		local row = CreateFrame("Frame", nil, frame)
		row:SetHeight(SL.ROW_HEIGHT)
		row:EnableMouse(true)
		local rBg = row:CreateTexture(nil, "BACKGROUND")
		rBg:SetAllPoints(row)
		if i % 2 == 0 then
			SetSolidTexture(rBg, 1, 1, 1, 0.03)
		else
			SetSolidTexture(rBg, 0, 0, 0, 0.08)
		end

		local rHl = row:CreateTexture(nil, "ARTWORK")
		rHl:SetAllPoints(row)
		SetSolidTexture(rHl, 1, 1, 1, 0.07)
		rHl:Hide()
		local cb = InterruptTrack:CreateCheckButton(nil, row)
		cb:SetSize(18, 18)
		cb:SetPoint("LEFT", row, "LEFT", 8, 0)
		if itset.SkinCheckButton then itset:SkinCheckButton(cb) end
		cb:SetScript("OnClick", function(sel)
			if row.realIndex == nil then return end
			InterruptTrack:ToggleKickSpell(row.realIndex, sel:GetChecked() and true or false)
			InterruptTrack:RefreshSpellListUI()
		end)

		local idText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		idText:SetJustifyH("LEFT")
		idText:SetWordWrap(false)
		local icon = row:CreateTexture(nil, "ARTWORK")
		icon:SetSize(16, 16)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		nameText:SetJustifyH("LEFT")
		nameText:SetWordWrap(false)
		local delBtn = CreateFrame("Button", nil, row)
		delBtn:SetSize(20, 20)
		delBtn.text = delBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		delBtn.text:SetPoint("CENTER", delBtn, "CENTER", 0, 0)
		delBtn.text:SetText("x")
		delBtn.text:SetTextColor(1, 0.45, 0.45, 1)
		local delHl = delBtn:CreateTexture(nil, "HIGHLIGHT")
		delHl:SetAllPoints(delBtn)
		SetSolidTexture(delHl, 1, 0.3, 0.3, 0.2)
		delBtn:SetScript("OnClick", function()
			if row.realIndex == nil then return end
			InterruptTrack:RemoveKickSpell(row.realIndex)
			InterruptTrack:RefreshSpellListUI()
		end)

		delBtn:SetScript("OnEnter", function(sel)
			GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
			GameTooltip:SetText(InterruptTrack:Trans("LID_REMOVE"), 1, 1, 1)
			GameTooltip:Show()
		end)
		delBtn:SetScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
		row:SetScript("OnEnter", function(sel)
			rHl:Show()
			if sel.entry == nil then return end
			GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
			if type(sel.entry.id) == "number" and sel.entry.id > 0 and GameTooltip.SetSpellByID then
				GameTooltip:SetSpellByID(sel.entry.id)
			else
				GameTooltip:SetText(sel.displayName or "", 1, 1, 1)
			end

			GameTooltip:Show()
		end)
		row:SetScript("OnLeave", function(sel)
			rHl:Hide()
			if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end
		end)
		row.rBg = rBg
		row.rHl = rHl
		row.check = cb
		row.idText = idText
		row.icon = icon
		row.nameText = nameText
		row.delBtn = delBtn
		row:Hide()
		rows[i] = row
	end

	frame:EnableMouseWheel(true)
	frame:SetScript("OnMouseWheel", function(sel, delta)
		if sel.isDisabled then return end
		local total = #SL.sorted
		local maxOffset = math.max(0, total - SL.MAX_ROWS)
		if maxOffset <= 0 then return end
		local nextOffset = SL.scrollOffset - (delta > 0 and 1 or -1)
		if nextOffset < 0 then nextOffset = 0 end
		if nextOffset > maxOffset then nextOffset = maxOffset end
		if nextOffset ~= SL.scrollOffset then
			SL.scrollOffset = nextOffset
			frame:RenderRows()
		end
	end)

	frame.bg = bg
	frame.topBorder = topBorder
	frame.botBorder = botBorder
	frame.headBg = headBg
	frame.scrollTrackBg = scrollTrackBg
	frame.headers = {hActive, hID, hSpell}
	frame.rows = rows
	frame.emptyText = emptyText
	frame.scrollTrack = scrollTrack
	frame.scrollThumb = scrollThumb
	frame.lastWidth = 340
	function frame:UpdateHeaderLabels()
		for i, btn in ipairs(self.headers) do
			local base = InterruptTrack:Trans(btn.labelKey)
			if SL.sortKey == btn.sortKey then
				local arrow = SL.ascending and " ^" or " v"
				btn.label:SetText(base .. arrow)
			else
				btn.label:SetText(base)
			end
		end
	end

	function frame:LayoutColumns(width)
		local w = math.max(200, width or self.lastWidth or 340)
		self.lastWidth = w
		local needScroll = #SL.sorted > SL.MAX_ROWS
		local scrollW = needScroll and 10 or 0
		local activeW = 36
		local idW = 64
		local delW = 24
		local spellW = math.max(60, w - activeW - idW - delW - scrollW - 8)
		hActive:ClearAllPoints()
		hActive:SetPoint("LEFT", header, "LEFT", 0, 0)
		hActive:SetWidth(activeW)
		hID:ClearAllPoints()
		hID:SetPoint("LEFT", hActive, "RIGHT", 0, 0)
		hID:SetWidth(idW)
		hSpell:ClearAllPoints()
		hSpell:SetPoint("LEFT", hID, "RIGHT", 0, 0)
		hSpell:SetWidth(spellW)
		for i, row in ipairs(rows) do
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -(SL.HEADER_HEIGHT + 1 + (i - 1) * SL.ROW_HEIGHT))
			row:SetWidth(math.max(100, w - scrollW - 2))
			row.idText:ClearAllPoints()
			row.idText:SetPoint("LEFT", row, "LEFT", activeW + 4, 0)
			row.idText:SetWidth(idW - 8)
			row.icon:ClearAllPoints()
			row.icon:SetPoint("LEFT", row, "LEFT", activeW + idW + 4, 0)
			row.nameText:ClearAllPoints()
			row.nameText:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
			row.nameText:SetWidth(math.max(40, spellW - 26))
			row.delBtn:ClearAllPoints()
			row.delBtn:SetPoint("RIGHT", row, "RIGHT", -2, 0)
		end

		if needScroll then
			local bodyH = SL.MAX_ROWS * SL.ROW_HEIGHT
			scrollTrack:ClearAllPoints()
			scrollTrack:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, -(SL.HEADER_HEIGHT + 2))
			scrollTrack:SetHeight(math.max(20, bodyH - 2))
			scrollTrack:Show()
		else
			scrollTrack:Hide()
		end
	end

	function frame:RenderRows()
		local sorted = BuildSortedSpellRows()
		local total = #sorted
		local maxOffset = math.max(0, total - SL.MAX_ROWS)
		if SL.scrollOffset > maxOffset then SL.scrollOffset = maxOffset end
		if SL.scrollOffset < 0 then SL.scrollOffset = 0 end
		self:UpdateHeaderLabels()
		self:LayoutColumns(self.lastWidth)
		if total == 0 then
			emptyText:SetText(InterruptTrack:Trans("LID_SPELLLIST_EMPTY"))
			emptyText:Show()
		else
			emptyText:Hide()
		end

		local visible = math.min(total, SL.MAX_ROWS)
		for i = 1, SL.MAX_ROWS do
			local row = rows[i]
			local item = sorted[SL.scrollOffset + i]
			if item ~= nil then
				row.realIndex = item.index
				row.entry = item.entry
				row.displayName = item.name
				row.check:SetChecked(item.enabled)
				row.idText:SetText(item.id > 0 and tostring(item.id) or "-")
				row.icon:SetTexture(item.icon)
				row.nameText:SetText(item.name)
				local alpha = item.enabled and 1 or 0.45
				row.idText:SetAlpha(alpha)
				row.icon:SetAlpha(alpha)
				row.nameText:SetAlpha(alpha)
				row:Show()
			else
				row.realIndex = nil
				row.entry = nil
				row.displayName = nil
				row:Hide()
			end
		end

		if total > SL.MAX_ROWS then
			local trackH = math.max(20, SL.MAX_ROWS * SL.ROW_HEIGHT - 2)
			local thumbH = math.max(18, math.floor(trackH * (SL.MAX_ROWS / total)))
			local travel = math.max(0, trackH - thumbH)
			local ratio = maxOffset > 0 and (SL.scrollOffset / maxOffset) or 0
			scrollThumb:ClearAllPoints()
			scrollThumb:SetPoint("TOPLEFT", scrollTrack, "TOPLEFT", 0, -math.floor(travel * ratio))
			scrollThumb:SetSize(6, thumbH)
		end

		local bodyH = total == 0 and 30 or (visible * SL.ROW_HEIGHT)
		local totalH = SL.HEADER_HEIGHT + bodyH + 4
		self:SetHeight(totalH)
		return totalH
	end

	function frame:OnLayout(width)
		self.lastWidth = width
		return self:RenderRows()
	end

	function frame:SetEnabled(value)
		local enabled = value == true
		self.isDisabled = not enabled
		for i, row in ipairs(rows) do
			row.check:SetEnabled(enabled)
			row.delBtn:SetEnabled(enabled)
		end

		for i, btn in ipairs(self.headers) do
			btn:SetEnabled(enabled)
		end
	end

	local element = InterruptTrack.UI:Add(itset, frame, 56, InterruptTrack:Trans("LID_SPELLLIST"), true, "NAMEPLATEKICKTEXTSPELLFILTER NAMEPLATEKICKTEXTSPELLS SPELLLIST")
	function frame:UpdateLabel()
		self:RenderRows()
		if InterruptTrack.UI and InterruptTrack.UI.SetLabel then InterruptTrack.UI:SetLabel(element, InterruptTrack:Trans("LID_SPELLLIST")) end
	end

	return frame
end

function InterruptTrack:RefreshSpellListUI()
	UpdateSpellListHeader()
	if spellListTable ~= nil then
		local h = spellListTable:RenderRows()
		if spellListTable.uiElement and spellListTable.uiElement.height ~= h then
			spellListTable.uiElement.height = h
			if itset then itset:Layout() end
		end
	end
end

function InterruptTrack:InitSettings()
	local title = format("|T%s:16:16:0:0|t InterruptTrack v%s", InterruptTrack:GetAddonIcon(), InterruptTrack:GetVersion())
	local design = InterruptTrack:GetDesign()
	itset = InterruptTrack:CreateUIWindow({
		["name"] = "InterruptTrackSettings",
		["pTab"] = {"CENTER"},
		["width"] = math.max(MIN_WIDTH, GetConfig("WINDOWWIDTH", DEFAULT_WIDTH)),
		["height"] = math.max(MIN_HEIGHT, GetConfig("WINDOWHEIGHT", DEFAULT_HEIGHT)),
		["minWidth"] = MIN_WIDTH,
		["minHeight"] = MIN_HEIGHT,
		["navigation"] = "pages",
		["navWidth"] = 192,
		["design"] = design,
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

	AddCategory("DISPLAY", 1, nil, nil, "LID_DISPLAY_DESC", "Interface\\Icons\\Ability_Kick", "LID_NAV_TRACKER")
	AddDropdown("SORTBY", "ROLE", InterruptTrack:GetSortModes(), function() InterruptTrack:UpdateBars() end)
	AddCheckbox("SHOWRAIDMARK", true, function() InterruptTrack:UpdateMarks() end)
	if InterruptTrack.NAMEPLATEFEATURE == true then AddKeybind("MARKKEY", nil, function() InterruptTrack:ApplyKeybind() end) end
	AddCategory("BAR", 2)
	AddDropdown("BARTEXTURE", "BLIZZARD", InterruptTrack:GetBarTextures(), function()
		InterruptTrack:ApplyLayout()
		InterruptTrack:UpdateBars()
	end, "2026-12-21")
	AddSlider("BARWIDTH", 200, 100, 400, 5, 0, function() InterruptTrack:ApplyLayout() end)
	AddSlider("BARHEIGHT", 24, 10, 60, 1, 0, function() InterruptTrack:ApplyLayout() end)
	AddSlider("BARSPACING", 2, 0, 20, 1, 0, function() InterruptTrack:ApplyLayout() end)
	AddSlider("FONTSIZE", math.max(8, math.min(32, math.floor(GetConfig("BARHEIGHT", 24) * 0.5))), 8, 32, 1, 0, function() InterruptTrack:ApplyLayout() end, "2026-12-21")

	AddCategory("VISIBILITY", 1, nil, nil, "LID_VISIBILITY_DESC", "Interface\\Icons\\Ability_Stealth", "LID_NAV_TRACKER")
	AddCheckbox("SHOWSOLO", false, function() InterruptTrack:UpdateVisibility() end, nil, "2026-12-21")
	AddCheckbox("SHOWPARTY", true, function() InterruptTrack:UpdateVisibility() end, nil, "2026-12-21")
	AddCheckbox("SHOWRAID", true, function() InterruptTrack:UpdateVisibility() end, nil, "2026-12-21")
	AddCheckbox("SHOWDUNGEON", true, function() InterruptTrack:UpdateVisibility() end, nil, "2026-12-21")
	AddCheckbox("SHOWPVP", true, function() InterruptTrack:UpdateVisibility() end, nil, "2026-12-21")
	AddCheckbox("ONLYINCOMBAT", false, function() InterruptTrack:UpdateVisibility() end, nil, "2026-12-21")

	AddCategory("ROTATION", 1, nil, nil, "LID_ROTATION_DESC", "Interface\\Icons\\Ability_Warrior_BattleShout", "LID_NAV_TRACKER")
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

	AddCategory("NAMEPLATE", 1, nil, nil, "LID_NAMEPLATE_DESC", "Interface\\Icons\\Ability_Warrior_ShieldBash", "LID_NAV_NAMEPLATES")
	AddCheckbox("NAMEPLATEKICKS", true, function() InterruptTrack:UpdatePlateKicks() end, "LID_NAMEPLATEKICKS_TOOLTIP")
	AddCategory("KICKTEXT", 2)
	local function IsPlateKickTextEnabled()
		return InterruptTrack:GV(InterruptTrackG, "NAMEPLATEKICKTEXT", false) == true
	end

	local function IsPlateKickSpellFilterEnabled()
		return IsPlateKickTextEnabled() and InterruptTrack:GV(InterruptTrackG, "NAMEPLATEKICKTEXTSPELLFILTER", false) == true
	end

	local plateKickTextCb = AddCheckbox("NAMEPLATEKICKTEXT", false, function()
		itset:UpdateDependencies()
		InterruptTrack:UpdatePlateKickText()
	end, "LID_NAMEPLATEKICKTEXT_TOOLTIP", "2026-12-22")
	local onlyNextCb = AddCheckbox("NAMEPLATEKICKTEXTONLYNEXT", true, function() InterruptTrack:UpdatePlateKickText() end, "LID_NAMEPLATEKICKTEXTONLYNEXT_TOOLTIP", "2026-12-22")
	local customTextEdit = AddEditbox("NAMEPLATEKICKTEXTCUSTOM", "", "LID_NAMEPLATEKICKTEXTDEFAULT", 40, function() InterruptTrack:UpdatePlateKickText() end, "LID_NAMEPLATEKICKTEXTCUSTOM_TOOLTIP", "2026-12-22")
	local offsetSlider = AddSlider("NAMEPLATEKICKTEXTOFFSET", 6, -40, 100, 1, 0, function() InterruptTrack:UpdatePlateKickText() end, "2026-12-22")
	local sizeSlider = AddSlider("NAMEPLATEKICKTEXTSIZE", 16, 8, 48, 1, 0, function() InterruptTrack:UpdatePlateKickText() end, "2026-12-22")
	local colorPicker = AddColorPicker("NAMEPLATEKICKTEXTCOLOR", {
		["r"] = 1,
		["g"] = 0.2,
		["b"] = 0.2,
		["a"] = 1
	}, false, function() InterruptTrack:UpdatePlateKickText() end, "2026-12-22")
	local spellFilterCb = AddCheckbox("NAMEPLATEKICKTEXTSPELLFILTER", false, function()
		itset:UpdateDependencies()
		InterruptTrack:UpdatePlateKickText()
	end, "LID_NAMEPLATEKICKTEXTSPELLFILTER_TOOLTIP", "2026-12-28")
	spellFilterNotice = AddNotice("LID_NAMEPLATEKICKTEXTSPELLFILTER_SECRET", "NAMEPLATEKICKTEXTSPELLFILTER NAMEPLATEKICKTEXTSPELLS")
	if spellFilterNotice.uiElement then spellFilterNotice.uiElement.depth = (spellFilterNotice.uiElement.depth or 0) + 2 end
	itset:AddRequirement(spellFilterNotice, plateKickTextCb)
	itset:AddRequirement(spellFilterNotice, spellFilterCb)
	local plateKickTextChildren = {onlyNextCb, customTextEdit, offsetSlider, sizeSlider, colorPicker, spellFilterCb}
	for _, child in ipairs(plateKickTextChildren) do
		itset:AddDependency(child, IsPlateKickTextEnabled)
		itset:AddRequirement(child, plateKickTextCb)
	end

	spellListCat = AddCategory("SPELLLIST", 3, true, true)
	function spellListCat:UpdateLabel()
		UpdateSpellListHeader()
	end

	itset:AddDependency(spellListCat, IsPlateKickSpellFilterEnabled, 2)
	itset:AddRequirement(spellListCat, plateKickTextCb)
	itset:AddRequirement(spellListCat, spellFilterCb)
	spellListToolbar = AddSpellListToolbar()
	spellListTable = AddSpellListTable()
	for _, child in ipairs({spellListToolbar, spellListTable}) do
		itset:AddDependency(child, IsPlateKickSpellFilterEnabled, 0)
		itset:AddRequirement(child, plateKickTextCb)
		itset:AddRequirement(child, spellFilterCb)
	end

	AddCategory("GENERAL", 1, nil, nil, "LID_GENERAL_DESC", "Interface\\Icons\\Trade_Engineering", "LID_NAV_ADDON")
	designDropdown = AddDropdown("DESIGN", "modern", {
		{["value"] = "modern", ["label"] = "LID_DESIGNMODERN"},
		{["value"] = "materialdark", ["label"] = "LID_DESIGNMATERIALDARK"},
		{["value"] = "materiallight", ["label"] = "LID_DESIGNMATERIALLIGHT"},
		{["value"] = "forever", ["label"] = "LID_DESIGNFOREVER"}
	}, function(value) InterruptTrack:SetDesign(value) end, "2026-12-28")
	AddCheckbox("MMBTN", true, function(value)
		if value then
			InterruptTrack:ShowMMBtn("InterruptTrack")
		else
			InterruptTrack:HideMMBtn("InterruptTrack")
		end
	end)

	if whatsNew then whatsNew:AddSettingsCheckbox(itset, "2026-12-21") end

	itset:UpdateDependencies()
	InterruptTrack:UpdateSpellFilterNotice()
	InterruptTrack:RefreshSpellListUI()
	if InterruptTrack.SetUIDesign ~= nil then InterruptTrack:SetUIDesign(design) end
	if itset.ApplyDesign ~= nil then itset:ApplyDesign() end
	ApplyCustomControlsTheme()
	itset:ResumeLayout()
	if itset.HookScript then
		itset:HookScript("OnShow", function()
			InterruptTrack:UpdateVisibility()
			if InterruptTrack.ProbeSpellListRestriction then InterruptTrack:ProbeSpellListRestriction() end
			InterruptTrack:UpdateSpellFilterNotice()
			InterruptTrack:RefreshSpellListUI()
			ApplyCustomControlsTheme()
		end)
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
