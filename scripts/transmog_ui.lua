local _, addon_table = ...
local transmog = addon_table.use("transmog_ui")
local item_db = addon_table.use("item_client_db")
local utils = addon_table.use("utils")
local ui = addon_table.use("panel_ui_adapter").bind("transmog-ui")
local runtime = addon_table.use("translation_runtime")
local resolver = addon_table.use("translation_resolver")
local wording = addon_table.forever_surface_ui.transmog

local tabs = { "ItemsFrame", "SetsFrame", "CustomSetsFrame", "SituationsFrame" }
local outfit_rows = setmetatable({}, { __mode = "k" })
local custom_situations = setmetatable({}, { __mode = "k" })
local situation_data = setmetatable({}, { __mode = "kv" })

-- The live 71139 Transmog XML/Lua supplies the field paths below.
local function skip_region(region)
    local ok, skip = pcall(function ()
        local parent = region:GetParent()
        if not parent then return false end
        if parent.Name == region or parent.name == region then return true end
        return parent:GetObjectType() == "EditBox" and parent.Instructions ~= region
    end)
    return not ok or runtime.is_secret_value(skip) or skip == true
end

local function label(region, template, ...)
    if ui.visible(region) and not skip_region(region) then
        return ui.label(region, template, ...)
    end
end

local function watch(region)
    ui.watch(region, label, label)
end

local function widget_written(frame)
    if not ui.visible(frame) then return end
    local ok, regions = pcall(function () return { frame:GetRegions() } end)
    if ok then
        for _, region in ipairs(regions) do
            local kind_ok, kind = pcall(function () return region:GetObjectType() end)
            if kind_ok and not runtime.is_secret_value(kind) and kind == "FontString" then
                watch(region)
            end
        end
    end
    if type(frame.GetFontString) == "function" then
        local font_ok, region = pcall(frame.GetFontString, frame)
        if font_ok then watch(region) end
    end
end

local function widget(frame, seen)
    if not frame then return end
    -- watch_frame registers writers on hidden controls, but its label callback
    -- uses IsVisible before translation. Protected text uses runtime's guarded
    -- write path instead of excluding the entire Transmog tree from discovery.
    ui.watch_frame(frame, skip_region, nil, seen)
    local ok, kind = pcall(function () return frame:GetObjectType() end)
    if ok and not runtime.is_secret_value(kind) and kind ~= "EditBox" then
        ui.hooks.region(frame, "SetText", widget_written)
        ui.hooks.region(frame, "SetDefaultText", widget_written)
    end
end

local function title(frame)
    if not frame or type(frame.GetTitleText) ~= "function" then return end
    local ok, region = pcall(frame.GetTitleText, frame)
    if ok then watch(region) end
end

local function active_slot(region)
    if not ui.visible(region) or runtime.is_applying(region) then return end
    local source = ui.text(region)
    local translated = source and wording.slot_title(source, resolver.find_ui)
    if translated then return ui.apply(region, translated) end
    return label(region)
end

local function display_type_button(button)
    local ok, region = pcall(function () return button.Text or button:GetFontString() end)
    if ok and not runtime.is_secret_value(region) then label(region) end
end

local function display_types(frame)
    local controls = frame.DisplayTypes
    if controls then
        display_type_button(controls.DisplayTypeUnassignedButton)
        display_type_button(controls.DisplayTypeEquippedButton)
    end
end

local function common_collection(frame, seen)
    if not frame then return end
    widget(frame.FilterButton, seen)
    widget(frame.SearchBox, seen)
    local content = frame.PagedContent
    widget(content and content.PagingControls, seen)
    local empty = content and content.NoEntriesText
    watch(empty)
    ui.hooks.region(empty, "Show", label)
    ui.hooks.region(empty, "SetShown", function (region, shown)
        if not runtime.is_secret_value(shown) and shown then label(region) end
    end)
end

local function items(frame, seen)
    if not frame then return end
    common_collection(frame, seen)
    ui.watch(frame.ActiveSlotTitle, active_slot)
    ui.hooks.region(frame, "RefreshDisplayTypeButtons", display_types)
    display_types(frame)
    widget(frame.WeaponDropdown, seen)
    widget(frame.WeaponSheatheDropdown, seen)
    widget(frame.SecondaryAppearanceToggle, seen)
end

local function situation_option_data(description)
    local ok, situation_id, loadout_id, equipment_set_id, equipment_set = pcall(function ()
        local data = description:GetData()
        if runtime.is_secret_value(data) or type(data) ~= "table" then return end
        return data.situationID, data.loadoutID, data.equipmentSetID, custom_situations[data]
    end)
    if not ok or runtime.is_secret_value(situation_id) or runtime.is_secret_value(loadout_id)
        or runtime.is_secret_value(equipment_set_id) then return end
    if type(situation_id) ~= "number" then return end
    return situation_id, equipment_set or (type(loadout_id) == "number" and loadout_id > 0)
        or (type(equipment_set_id) == "number" and equipment_set_id > 0)
end

transmog.situation_option = function (description, source)
    local id, custom = situation_option_data(description)
    if custom or not id then return nil, true end
    if source then return wording.situation_options[source] or resolver.find_ui(source) end
end

local function situation_selection(dropdown, description, selections)
    local region = dropdown.Text
    if not ui.visible(region) then return end
    local ok, translated, native_only = pcall(function ()
        local util = _G.MenuUtil
        if runtime.is_secret_value(selections) or runtime.is_secret_value(description) then return end
        selections = selections or description and util.GetSelections(description)
        if runtime.is_secret_value(selections) then return end
        local labels = {}
        local changed = false
        for _, selection in ipairs(selections or {}) do
            if not selection:IsSelectionIgnored() then
                local source = runtime.safe_string_or_nil(util.GetElementText(selection))
                if not source then return end
                local text = transmog.situation_option(selection, source)
                labels[#labels + 1] = text or source
                changed = changed or text ~= nil and text ~= source
                if dropdown.dontConcatenateText then break end
            end
        end
        if #labels == 0 then
            return resolver.find_ui(runtime.safe_string_or_nil(dropdown:GetDefaultText()))
        end
        local separator = runtime.safe_string_or_nil(_G.LIST_DELIMITER)
        if changed and separator then return table.concat(labels, separator) end
        if not changed then return nil, true end
    end)
    if not ok then return end
    if native_only == true then
        runtime.invalidate(region)
    elseif translated then
        local source = ui.text(region)
        local color, reset
        if source then color, reset = source:match("^(|c%x%x%x%x%x%x%x%x).-(|r)$") end
        if color then translated = color .. translated .. reset end
        ui.apply(region, translated)
    end
end

local function situation_row(row)
    local data = row.elementData
    if not runtime.is_secret_value(data) and type(data) == "table" and situation_data[row] ~= data then
        situation_data[row] = data
        -- Group 10 contains individual equipment sets, including set ID 0.
        -- Menu descriptions keep the exact option table passed by the row.
        for _, group in ipairs(data.groupData) do
            if group.groupID == 10 then
                for _, option in ipairs(group.optionData) do
                    if not runtime.is_secret_value(option.option) and type(option.option) == "table" then
                        custom_situations[option.option] = true
                    end
                end
            end
        end
    end
    watch(row.Title)
    local dropdown = row.Dropdown
    ui.hooks.region(dropdown, "UpdateToMenuSelections", situation_selection)
    ui.hooks.region_script(row, "OnShow", function (frame) label(frame.Title) end)
end

local function situation_rows(frame)
    local pool = frame.SituationFramePool
    if not pool then return end
    for row in pool:EnumerateActive() do situation_row(row) end
end

local function situations(frame, seen)
    if not frame then return end
    watch(frame.DescriptionText)
    widget(frame.DefaultsButton, seen)
    widget(frame.EnabledToggle, seen)
    widget(frame.ApplyButton, seen)
    ui.hooks.region(frame, "Init", situation_rows)
    situation_rows(frame)
end

local function outfit_name(info, source, default)
    local index = info.playerFacingOutfitIndex
    if runtime.is_secret_value(index) or type(index) ~= "number"
        or runtime.safe_string_or_nil(info.name) ~= source
        or source ~= default .. " " .. index then return end
    return wording.outfit_name(index)
end

local function outfit_row(row)
    if not ui.visible(row) then return end
    local data = row:GetElementData()
    local icon = row.OutfitIcon
    local content = row.OutfitButton and row.OutfitButton.TextContent
    if not icon or not content then return end
    if runtime.is_secret_value(data) or type(data) ~= "table" then
        outfit_rows[icon] = nil
        return
    end
    local name = runtime.safe_string_or_nil(data.name)
    local id = data.outfitID
    if runtime.is_secret_value(id) or type(id) ~= "number" then
        outfit_rows[icon] = nil
        return
    end
    local previous = outfit_rows[icon]
    if previous and (previous.id ~= id or previous.source ~= name) then
        runtime.invalidate(content.Name)
        runtime.invalidate(content.SituationInfo)
    end
    local translated
    local default = runtime.safe_string_or_nil(_G.TRANSMOG_OUTFIT_NAME_DEFAULT)
    if name and default and name:sub(1, #default + 1) == default .. " " then
        local api = _G.C_TransmogOutfitInfo
        local ok, info = pcall(api and api.GetOutfitInfo, id)
        if ok and not runtime.is_secret_value(info) and type(info) == "table" then
            translated = outfit_name(info, name, default)
        end
    end
    outfit_rows[icon] = { id = id, source = name, translated = translated, preserve_title = true }
    if translated then ui.apply(content.Name, translated) end
    local source = ui.text(content.SituationInfo)
    if not source or source == "" then return end
    local categories = data.situationCategories
    if runtime.is_secret_value(categories) or type(categories) ~= "table" then return end
    local labels = {}
    for _, category in ipairs(categories) do
        category = runtime.safe_string_or_nil(category)
        if not category then return end
        labels[#labels + 1] = resolver.find_ui(category) or category
    end
    local separator = runtime.safe_string_or_nil(_G.TRANSMOG_SITUATION_CATEGORY_LIST_SEPARATOR)
    if separator and #labels > 0 then
        ui.apply(content.SituationInfo, table.concat(labels, separator))
    end
end

local function register_outfit_row(row)
    outfit_row(row)
    ui.hooks.region(row, "SetSelected", function (frame)
        local translated = outfit_rows[frame.OutfitIcon]
        if not translated or not translated.translated or not ui.visible(frame) then return end
        local data = frame:GetElementData()
        if runtime.is_secret_value(data) or type(data) ~= "table"
            or runtime.is_secret_value(data.outfitID) or data.outfitID ~= translated.id
            or runtime.safe_string_or_nil(data.name) ~= translated.source then return end
        local region = frame.OutfitButton.TextContent.Name
        local source = ui.text(region)
        if source == translated.source or source == translated.translated then
            ui.apply(region, translated.translated)
        end
    end)
end

local collection_set = { item_lines = true, progress = wording.set_progress }
local custom_set = { item_lines = true, preserve_title = true }
local purchase_outfit = { label = wording.purchase_limit }

transmog.appearance_names = function (sources, primary_id, selected_index, artifact)
    if runtime.is_secret_value(sources) or type(sources) ~= "table"
        or runtime.is_secret_value(primary_id) or runtime.is_secret_value(selected_index)
        or runtime.is_secret_value(artifact) then return end
    local wardrobe = _G.CollectionWardrobeUtil
    if not wardrobe or #sources == 0 then return end
    local ok, header_index = pcall(function ()
        if selected_index then
            return wardrobe.GetValidIndexForNumSources(selected_index, #sources)
        end
        return wardrobe.GetDefaultSourceIndex(sources, primary_id)
    end)
    if not ok or runtime.is_secret_value(header_index) then return end

    local names = {}
    local header, header_translation
    for index, info in ipairs(sources) do
        if not runtime.is_secret_value(info) and type(info) == "table" then
            local name = runtime.safe_string_or_nil(info.name)
            local item_id = info.itemID
            local translated = not runtime.is_secret_value(item_id) and type(item_id) == "number"
                and item_db.get_name(item_id)
            if artifact then
                local source_id = info.sourceID
                if not runtime.is_secret_value(source_id) and type(source_id) == "number" then
                    local api = _G.C_TransmogCollection
                    local read, label = pcall(api and api.GetArtifactAppearanceStrings, source_id)
                    label = read and runtime.safe_string_or_nil(label)
                    if label and label ~= name then name, translated = label, nil end
                end
            end
            translated = translated or (name and item_db.get_name_by_english(name))
            if name and translated then
                translated = utils.cap(translated)
                if names[name] == nil then names[name] = translated
                elseif names[name] ~= translated then names[name] = false end
                if index == header_index then header, header_translation = name, translated end
            end
        end
    end
    return { names = names, header = header, translated = header_translation }
end

transmog.appearance_line = function (appearance, source, index)
    if index == 1 then
        return source == appearance.header and appearance.translated or appearance.names[source]
    end
    -- Alternate sources keep their native cycle arrow and tracking mark.
    local arrow = runtime.safe_string_or_nil(_G.WARDROBE_TOOLTIP_CYCLE_ARROW_ICON)
    local spacer = runtime.safe_string_or_nil(_G.WARDROBE_TOOLTIP_CYCLE_SPACER_ICON)
    local prefix = arrow and arrow ~= "" and source:sub(1, #arrow) == arrow and arrow
        or spacer and spacer ~= "" and source:sub(1, #spacer) == spacer and spacer
    if not prefix then return nil end
    local label = source:sub(#prefix + 1)
    local name, suffix = label:match("^(.-)(|Acheckmark%-minimal:[^|]*|a)$")
    local translated = appearance.names[name or label]
    if translated then return prefix .. translated .. (suffix or "") end
end

transmog.tooltip_context = function (tooltip)
    local frame = _G.TransmogFrame
    if tooltip ~= _G.GameTooltip or not ui.visible(frame) then return end
    local ok, owner = pcall(function () return tooltip:GetOwner() end)
    if not ok or runtime.is_secret_value(owner) or not owner then return end
    if outfit_rows[owner] then return outfit_rows[owner] end
    if frame.OutfitCollection and owner == frame.OutfitCollection.PurchaseOutfitButton then
        return purchase_outfit
    end
    local content = frame.WardrobeCollection and frame.WardrobeCollection.TabContent
    if not content then return end
    local data = owner.elementData
    if runtime.is_secret_value(data) or type(data) ~= "table" then return end
    local collection = data.collectionFrame
    if not collection or runtime.is_secret_value(collection) then return end
    if collection == content.SetsFrame then return collection_set end
    if collection == content.CustomSetsFrame then return custom_set end
end

transmog.help_tip = function (frame)
    local info = frame.info
    if runtime.is_secret_value(info) or type(info) ~= "table" then return end
    local system = runtime.safe_string_or_nil(info.system)
    if system == "TransmogOutfitCollection" or system == "TransmogCharacter"
        or system == "TransmogWardrobe" then
        ui.label(frame.Text)
        return true
    end
end

local function help_plate_text(region)
    local frame, help = _G.TransmogFrame, _G.HelpPlate
    if runtime.is_applying(region) or not ui.visible(frame) or not help then return end
    local ok, owned = pcall(help.IsShowingHelpInfo, frame.HELP_PLATE_INFO)
    if ok and not runtime.is_secret_value(owned) and owned then ui.label(region) end
end

local function popup(frame)
    if not frame then return end
    title(frame)
    local border = frame.BorderBox
    if not border then return end
    local seen = {}
    widget(border.OkayButton, seen)
    widget(border.CancelButton, seen)
    widget(border.SelectedIconArea, seen)
    watch(border.IconSelectorEditBox and border.IconSelectorEditBox.Instructions)
end

local function refresh_wardrobe(wardrobe)
    if not wardrobe then return end
    local seen = {}
    widget(wardrobe.TabHeaders, seen)
    local content = wardrobe.TabContent
    if not content then return end
    -- The callbacks check ancestor visibility on every write.
    for _, name in ipairs(tabs) do
        local frame = content[name]
        if frame and ui.visible(frame) then
            if name == "ItemsFrame" then items(frame, seen)
            elseif name == "SituationsFrame" then situations(frame, seen)
            else
                common_collection(frame, seen)
                widget(frame.NewCustomSetButton, seen)
            end
        end
    end
end

local function refresh()
    local frame = _G.TransmogFrame
    if not frame or not ui.visible(frame) then return end
    title(frame)
    local seen = {}
    local collection = frame.OutfitCollection
    if collection then
        widget(collection.ShowEquippedGearSpellFrame, seen)
        widget(collection.PurchaseOutfitButton, seen)
        widget(collection.SaveOutfitButton, seen)
        watch(collection.UsableDiscountText)
    end
    widget(frame.CharacterPreview and frame.CharacterPreview.ToggleOptions, seen)
    refresh_wardrobe(frame.WardrobeCollection)
    if ui.visible(frame.OutfitPopup) then popup(frame.OutfitPopup) end
end

transmog.prepare = function ()
    ui.prepare({ "TransmogFrame" }, "Blizzard_Transmog", {}, {}, refresh)
    local frame = _G.TransmogFrame
    if not frame then return end
    ui.hooks.region(frame, "SetTitle", title)
    local seen = {}
    title(frame)
    local collection = frame.OutfitCollection
    if collection then
        widget(collection.ShowEquippedGearSpellFrame, seen)
        widget(collection.PurchaseOutfitButton, seen)
        widget(collection.SaveOutfitButton, seen)
        watch(collection.UsableDiscountText)
        ui.watch_scroll(collection.OutfitList and collection.OutfitList.ScrollBox, register_outfit_row)
    end
    widget(frame.CharacterPreview and frame.CharacterPreview.ToggleOptions, seen)
    local wardrobe = frame.WardrobeCollection
    if wardrobe then
        widget(wardrobe.TabHeaders, seen)
        local content = wardrobe.TabContent
        if content then
            items(content.ItemsFrame, seen)
            common_collection(content.SetsFrame, seen)
            common_collection(content.CustomSetsFrame, seen)
            widget(content.CustomSetsFrame and content.CustomSetsFrame.NewCustomSetButton, seen)
            situations(content.SituationsFrame, seen)
            for _, name in ipairs(tabs) do
                ui.hooks.region_script(content[name], "OnShow", function () refresh_wardrobe(wardrobe) end)
            end
        end
    end
    popup(frame.OutfitPopup)
    ui.hooks.region_script(frame.OutfitPopup, "OnShow", popup)
    local help_plate = _G.HelpPlateTooltip
    ui.hooks.region(help_plate and help_plate.Text, "SetText", help_plate_text)
end
