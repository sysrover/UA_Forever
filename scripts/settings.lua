local _, addon_table = ...
local profiler = addon_table.use("performance_profile")
local CreateFrame = profiler.frame_factory and profiler.frame_factory("settings") or _G.CreateFrame
local profile_callback = profiler.wrap or function (_, callback) return callback end

local options = addon_table.use("options")
local auto_scan = addon_table.use("auto_scan")
local items = addon_table.use("items")
local settings_ui = addon_table.use("settings_ui")
local strings = addon_table.use("strings")
local registry = addon_table.use("translation_registry")
local runtime = addon_table.use("translation_runtime")
local layout = addon_table.use("translation_layout")
local resolver = addon_table.use("translation_resolver")
local scheduler = addon_table.use("translation_scheduler")
local tooltips = addon_table.use("tooltips")
local map_labels = addon_table.use("map_labels")
local hooks = addon_table.use("translation_hooks").bind("settings")
local addon_locale = assert(addon_table.addon_locale_uk,
    "UA Forever addon locale is not loaded").settings
local surface_text = assert(addon_table.forever_surface_ui,
    "UA Forever surface UI catalog is not loaded").settings

local tooltip_mode_buttons = {}
local original_modifier_buttons = {}
local scope_buttons = {}
local name_buttons = {}
local group_buttons = {}
local custom_controls
local custom_scroll
local shift_button
local auto_scan_button
local auto_scan_diagnostics_button
local export_window
local form_link_window
local FORM_URL = "https://forms.gle/b2oGGebJGTxZsnfn8"
local SETTINGS_DROPDOWN_WIDTH = 220
local SETTINGS_BUTTON_WIDTH = 200
local SETTINGS_BUTTON_TEXT_PADDING = 40
local SETTINGS_CHROME_BUTTON_WIDTH = 96
local MINIMAL_TAB_PADDING = 40

local function show_form_link()
    if not form_link_window then
        local window = CreateFrame("Frame", "UA_ForeverFormLinkWindow", UIParent,
            "BasicFrameTemplateWithInset")
        window:SetSize(530, 170)
        window:SetPoint("CENTER")
        window:SetFrameStrata("FULLSCREEN_DIALOG")
        if window.TitleText then
            runtime.set_fallback_text(window.TitleText, addon_locale.form_title)
        end

        local help = window:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        help:SetPoint("TOPLEFT", 20, -42)
        help:SetWidth(480)
        help:SetJustifyH("LEFT")
        runtime.set_fallback_text(help, addon_locale.form_help)

        local edit = CreateFrame("EditBox", nil, window, "InputBoxTemplate")
        edit:SetSize(475, 28)
        edit:SetPoint("TOP", 0, -83)
        edit:SetAutoFocus(false)
        edit:SetText(FORM_URL)
        edit:SetScript("OnEscapePressed", function () window:Hide() end)

        local select_button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
        select_button:SetSize(215, 25)
        select_button:SetPoint("BOTTOM", 0, 17)
        runtime.set_fallback_text(select_button, addon_locale.select_for_copy)
        select_button:SetScript("OnClick", function ()
            edit:SetFocus()
            edit:HighlightText()
        end)
        window.edit = edit
        form_link_window = window
    end
    form_link_window:Show()
    form_link_window.edit:SetText(FORM_URL)
    form_link_window.edit:SetFocus()
    form_link_window.edit:HighlightText()
end

local function show_export_window()
    if not export_window then
        local window = CreateFrame("Frame", "UA_ForeverExportWindow", UIParent,
            "BasicFrameTemplateWithInset")
        local full_width, full_height = 690, 510
        local collapsed_width, collapsed_height = 330, 34
        window:SetSize(full_width, full_height)
        window:SetPoint("CENTER")
        window:SetFrameStrata("DIALOG")
        window:EnableMouse(true)
        window:SetMovable(true)
        window:RegisterForDrag("LeftButton")
        window:SetScript("OnDragStart", window.StartMoving)
        window:SetScript("OnDragStop", window.StopMovingOrSizing)
        if window.TitleText then
            runtime.set_fallback_text(window.TitleText, addon_locale.scan_data_title)
        end

        local content_frame = CreateFrame("Frame", nil, window)
        content_frame:SetAllPoints(window)

        local help = content_frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        help:SetPoint("TOPLEFT", 18, -38)
        help:SetWidth(475)
        help:SetJustifyH("LEFT")
        runtime.set_fallback_text(help, addon_locale.export_help)

        local performance_text = content_frame:CreateFontString(nil, "ARTWORK",
            "GameFontHighlightSmall")
        performance_text:SetPoint("TOPLEFT", 20, -63)
        performance_text:SetWidth(640)
        performance_text:SetJustifyH("LEFT")

        local form_button = CreateFrame("Button", nil, content_frame,
            "UIPanelButtonTemplate")
        form_button:SetSize(135, 24)
        form_button:SetPoint("TOPRIGHT", -28, -37)
        runtime.set_fallback_text(form_button, addon_locale.form_address)
        form_button:SetScript("OnClick", show_form_link)

        local scroll = CreateFrame("ScrollFrame", nil, content_frame,
            "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 20, -85)
        scroll:SetPoint("BOTTOMRIGHT", -42, 48)
        local edit = CreateFrame("EditBox", nil, scroll)
        edit:SetMultiLine(true)
        edit:SetAutoFocus(false)
        edit:SetMaxLetters(0)
        edit:SetFontObject("ChatFontNormal")
        edit:SetWidth(610)
        edit:SetHeight(380)
        edit:SetScript("OnEscapePressed", function () window:Hide() end)
        scroll:SetScrollChild(edit)

        local clear = CreateFrame("Button", nil, content_frame,
            "UIPanelButtonTemplate")
        clear:SetSize(135, 24)
        clear:SetPoint("BOTTOMLEFT", 20, 14)
        runtime.set_fallback_text(clear, addon_locale.clear_data)

        local copy = CreateFrame("Button", nil, content_frame,
            "UIPanelButtonTemplate")
        copy:SetSize(190, 24)
        copy:SetPoint("BOTTOMRIGHT", -20, 14)
        runtime.set_fallback_text(copy, addon_locale.select_for_copy)

        local function performance_summary(snapshot)
            if type(snapshot) ~= "table" or not snapshot.available
                or not snapshot.enabled then
                return addon_locale.performance_unavailable
            end
            local current = snapshot.Current or {}
            local average = snapshot.Average or {}
            local peak = snapshot.Peak or {}
            local function value(row, field)
                return type(row[field]) == "string" and row[field] or "—"
            end
            return string.format(addon_locale.performance_addon,
                value(current, "addonCPU"), value(average, "addonCPU"),
                value(peak, "addonCPU"))
        end

        local function refresh(update_report)
            local snapshot
            if type(auto_scan.performance_snapshot) == "function" then
                snapshot = auto_scan.performance_snapshot()
            end
            runtime.set_fallback_text(performance_text,
                performance_summary(snapshot))
            if update_report == false then return end
            local scan_content = auto_scan.export_text()
            local has_data = scan_content ~= ""
            local content = has_data and scan_content or addon_locale.no_export_data
            edit:SetHeight(math.max(380, math.ceil(#content / 65) * 16))
            edit:SetText(content)
            edit:SetCursorPosition(0)
            clear:SetEnabled(has_data or auto_scan.has_saved_data())
            copy:SetEnabled(has_data)
            scroll:SetVerticalScroll(0)
        end
        clear:SetScript("OnClick", function ()
            StaticPopupDialogs["UA_FOREVER_CLEAR_AUTO_SCAN"] = {
                text = addon_locale.clear_confirmation,
                button1 = addon_locale.clear,
                button2 = addon_locale.cancel,
                OnAccept = profile_callback("settings.clear-confirmation", function ()
                    auto_scan.clear()
                    -- WoW writes SavedVariables during reload. Reload also
                    -- cancels pending manual captures from the old session.
                    ReloadUI()
                end),
                timeout = 0,
                whileDead = true,
                hideOnEscape = true,
            }
            StaticPopup_Show("UA_FOREVER_CLEAR_AUTO_SCAN")
        end)
        copy:SetScript("OnClick", function ()
            refresh()
            edit:SetFocus()
            edit:HighlightText()
        end)

        local collapse = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
        collapse:SetSize(24, 20)
        collapse:SetPoint("TOPRIGHT", -30, -4)

        local function set_collapsed(collapsed)
            local left, top = window:GetLeft(), window:GetTop()
            if left and top then
                window:ClearAllPoints()
                window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
            end
            window.collapsed = collapsed == true
            if window.collapsed then
                content_frame:Hide()
                window:SetSize(collapsed_width, collapsed_height)
                runtime.set_fallback_text(collapse, "+")
            else
                window:SetSize(full_width, full_height)
                content_frame:Show()
                runtime.set_fallback_text(collapse, "-")
            end
        end
        collapse:SetScript("OnClick", function ()
            set_collapsed(not window.collapsed)
        end)
        collapse:SetScript("OnEnter", function (self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:SetText(window.collapsed and addon_locale.expand
                or addon_locale.collapse)
            GameTooltip:Show()
        end)
        collapse:SetScript("OnLeave", function () GameTooltip:Hide() end)
        set_collapsed(false)

        local performance_elapsed = 0
        window:SetScript("OnUpdate", function (_, elapsed)
            if window.collapsed then return end
            performance_elapsed = performance_elapsed + elapsed
            if performance_elapsed < 1 then return end
            performance_elapsed = 0
            refresh(false)
        end)

        window.refresh = refresh
        export_window = window
    end
    export_window.refresh()
    export_window:Show()
end

settings_ui.show_export_window = show_export_window

local function refresh_open_text()
    runtime.refresh_policy(true)
    if options.refresh_activity then options.refresh_activity() end
    local fonts = addon_table.use("fonts")
    if fonts.refresh_damage_text_font then fonts.refresh_damage_text_font() end
    if strings.refresh_combat_text_globals then
        strings.refresh_combat_text_globals()
    end
    if items.refresh_quest_rewards then items.refresh_quest_rewards() end
    registry.refresh_open()
    if tooltips.refresh_active then tooltips.refresh_active() end
    if map_labels.refresh then map_labels.refresh() end
    local professions = addon_table.use("profession_frame_adapter")
    if professions.refresh then professions.refresh() end
end

local function refresh_tooltip_mode_controls()
    local mode = options.account and options.account.tooltip_language_mode or "ukrainian"
    for value, button in pairs(tooltip_mode_buttons) do
        button:SetChecked(value == mode)
    end
    local scope = options.account and options.account.translation_scope or "full"
    for value, button in pairs(scope_buttons) do button:SetChecked(value == scope) end
    for key, button in pairs(name_buttons) do
        button:SetChecked(options.account and options.account[key] ~= false)
        if scope == "custom" then button:Show() else button:Hide() end
    end
    for _, group in ipairs(options.section_groups) do
        local checked = true
        for _, id in ipairs(group.sections) do
            if options.account[options.section_key(id)] == false then checked = false end
        end
        if group_buttons[group.id] then group_buttons[group.id]:SetChecked(checked) end
    end
    if custom_controls then custom_controls:SetShown(scope == "custom") end
    if shift_button then
        shift_button:SetChecked(options.account and options.account.shift_original_tooltip ~= false)
    end
    local modifier = options.original_tooltip_modifier()
    for value, button in pairs(original_modifier_buttons) do
        button:SetChecked(value == modifier)
        button:SetEnabled(options.account and options.account.shift_original_tooltip ~= false)
    end
    if auto_scan_button then
        auto_scan_button:SetChecked(options.account
            and options.account.auto_scan_content == true)
    end
    if auto_scan_diagnostics_button then
        auto_scan_diagnostics_button:SetChecked(options.account
            and options.account.auto_scan_diagnostics == true)
    end
end

local function create_tooltip_mode_button(parent, value, label, relative_to, offset_y)
    local button = CreateFrame("CheckButton", nil, parent, "UIRadioButtonTemplate")
    button:SetPoint("TOPLEFT", relative_to, "BOTTOMLEFT", 2, offset_y)
    button.text:SetFontObject("GameFontHighlight")
    runtime.set_fallback_text(button.text, label)
    button:SetScript("OnClick", function ()
        options.account.tooltip_language_mode = value
        refresh_tooltip_mode_controls()
        refresh_open_text()
    end)
    tooltip_mode_buttons[value] = button
    return button
end

local function register_addon_settings()
    if settings_ui.category or not Settings
        or type(Settings.RegisterCanvasLayoutCategory) ~= "function"
        or type(Settings.RegisterAddOnCategory) ~= "function" then return end

    -- ClassicUA owns a large legacy options page. Forever intentionally uses a
    -- small native canvas category because this client ships the modern
    -- Settings API and addon categories receive safe ordering from that API.
    local page = CreateFrame("Frame", "UA_ForeverSettingsPanel")
    page:SetSize(700, 600)

    local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 20, -20)
    runtime.set_fallback_text(title, "UA Forever")

    local description = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    description:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12)
    description:SetWidth(620)
    description:SetJustifyH("LEFT")
    runtime.set_fallback_text(description, addon_locale.description)

    local heading = page:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    heading:SetPoint("TOPLEFT", description, "BOTTOMLEFT", 0, -24)
    runtime.set_fallback_text(heading, addon_locale.tooltip_format)

    local ukrainian = create_tooltip_mode_button(page, "ukrainian",
        addon_locale.ukrainian_only, heading, -14)
    create_tooltip_mode_button(page, "bilingual",
        addon_locale.bilingual, ukrainian, -12)

    local scope_heading = page:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    scope_heading:SetPoint("TOPLEFT", ukrainian, "BOTTOMLEFT", -2, -48)
    runtime.set_fallback_text(scope_heading, addon_locale.translation_scope)

    local function scope_button(value, label, anchor, offset)
        local button = CreateFrame("CheckButton", nil, page, "UIRadioButtonTemplate")
        button:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 2, offset)
        button.text:SetFontObject("GameFontHighlight")
        runtime.set_fallback_text(button.text, label)
        button:SetScript("OnClick", function ()
            options.account.translation_scope = value
            refresh_tooltip_mode_controls()
            refresh_open_text()
        end)
        scope_buttons[value] = button
        return button
    end
    local full = scope_button("full", addon_locale.full, scope_heading, -14)
    local custom = scope_button("custom", addon_locale.custom, full, -12)

    custom_controls = CreateFrame("Frame", nil, page)
    custom_controls:SetPoint("TOPLEFT", custom, "BOTTOMLEFT", 0, -12)
    custom_controls:SetPoint("BOTTOMRIGHT", page, "BOTTOMLEFT", 338, 100)

    local function update_sections()
        refresh_tooltip_mode_controls()
        refresh_open_text()
    end
    local function set_sections(sections, checked)
        for _, id in ipairs(sections) do options.account[options.section_key(id)] = checked end
        update_sections()
    end
    for index, enabled in ipairs({ true, false }) do
        local button = CreateFrame("Button", nil, custom_controls, "UIPanelButtonTemplate")
        button:SetSize(146, 24)
        button:SetPoint("TOPLEFT", (index - 1) * 151, 0)
        runtime.set_fallback_text(button, enabled and addon_locale.enable_all or addon_locale.disable_all)
        button:SetScript("OnClick", function ()
            for _, group in ipairs(options.section_groups) do
                for _, id in ipairs(group.sections) do
                    options.account[options.section_key(id)] = enabled
                end
            end
            update_sections()
        end)
    end
    custom_scroll = CreateFrame("ScrollFrame", nil, custom_controls, "UIPanelScrollFrameTemplate")
    custom_scroll:SetPoint("TOPLEFT", 0, -32)
    custom_scroll:SetPoint("BOTTOMRIGHT", -26, 0)
    local content = CreateFrame("Frame", nil, custom_scroll)
    content:SetWidth(290)
    custom_scroll:SetScrollChild(content)
    local y = 0
    for _, group in ipairs(options.section_groups) do
        local definition = group
        local header = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
        header:SetPoint("TOPLEFT", 0, -y)
        header.text:SetFontObject("GameFontNormal")
        header.text:SetWidth(260)
        header.text:SetJustifyH("LEFT")
        runtime.set_fallback_text(header.text, addon_locale.section_groups[group.id])
        header:SetScript("OnClick", function (self)
            set_sections(definition.sections, self:GetChecked() == true)
        end)
        group_buttons[group.id] = header
        y = y + 42
        for _, id in ipairs(group.sections) do
            local key = options.section_key(id)
            local button = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
            button:SetPoint("TOPLEFT", 16, -y)
            button.text:SetFontObject("GameFontHighlightSmall")
            button.text:SetWidth(240)
            button.text:SetJustifyH("LEFT")
            runtime.set_fallback_text(button.text, addon_locale.sections[id])
            button:SetScript("OnClick", function (self)
                options.account[key] = self:GetChecked() == true
                update_sections()
            end)
            name_buttons[key] = button
            y = y + 40
        end
        y = y + 12
    end
    content:SetHeight(y)

    shift_button = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    shift_button:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 20, 54)
    shift_button.text:SetWidth(310)
    shift_button.text:SetJustifyH("LEFT")
    shift_button.text:SetFontObject("GameFontHighlight")
    runtime.set_fallback_text(shift_button.text, addon_locale.original_tooltip)
    shift_button:SetScript("OnClick", function (self)
        options.account.shift_original_tooltip = self:GetChecked() == true
        refresh_tooltip_mode_controls()
        refresh_open_text()
    end)

    for index, modifier in ipairs({ "SHIFT", "ALT", "CTRL" }) do
        local value = modifier
        local button = CreateFrame("CheckButton", nil, page, "UIRadioButtonTemplate")
        button:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 44 + (index - 1) * 96, 22)
        button.text:SetFontObject("GameFontHighlight")
        runtime.set_fallback_text(button.text, addon_locale.original_tooltip_modifiers[value])
        button:SetScript("OnClick", function ()
            options.account.original_tooltip_modifier = value
            refresh_tooltip_mode_controls()
            if tooltips.refresh_active then tooltips.refresh_active() end
        end)
        original_modifier_buttons[value] = button
    end

    local scan_heading = page:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    scan_heading:SetPoint("TOPLEFT", 365, -112)
    runtime.set_fallback_text(scan_heading, addon_locale.scan_heading)

    auto_scan_button = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    auto_scan_button:SetPoint("TOPLEFT", scan_heading, "BOTTOMLEFT", 0, -12)
    auto_scan_button.text:SetFontObject("GameFontHighlight")
    runtime.set_fallback_text(auto_scan_button.text, addon_locale.auto_scan)
    auto_scan_button:SetScript("OnClick", function (self)
        options.account.auto_scan_content = self:GetChecked() == true
        if options.refresh_activity then options.refresh_activity() end
    end)

    auto_scan_diagnostics_button = CreateFrame("CheckButton", nil, page,
        "UICheckButtonTemplate")
    auto_scan_diagnostics_button:SetPoint("TOPLEFT", auto_scan_button,
        "BOTTOMLEFT", 20, -6)
    auto_scan_diagnostics_button.text:SetFontObject("GameFontHighlight")
    runtime.set_fallback_text(auto_scan_diagnostics_button.text,
        addon_locale.auto_scan_diagnostics)
    auto_scan_diagnostics_button:SetScript("OnClick", function (self)
        options.account.auto_scan_diagnostics = self:GetChecked() == true
        if not options.account.auto_scan_diagnostics
            and type(auto_scan.clear_diagnostics) == "function" then
            auto_scan.clear_diagnostics()
        end
    end)

    local scan_help = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    scan_help:SetPoint("TOPLEFT", auto_scan_diagnostics_button, "BOTTOMLEFT", -18, -10)
    scan_help:SetWidth(270)
    scan_help:SetJustifyH("LEFT")
    runtime.set_fallback_text(scan_help, addon_locale.scan_help)

    local export_button = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    export_button:SetSize(210, 27)
    export_button:SetPoint("TOPLEFT", scan_help, "BOTTOMLEFT", 0, -15)
    runtime.set_fallback_text(export_button, addon_locale.show_export)
    export_button:SetScript("OnClick", show_export_window)

    local form_button = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    form_button:SetSize(210, 27)
    form_button:SetPoint("TOPLEFT", export_button, "BOTTOMLEFT", 0, -10)
    runtime.set_fallback_text(form_button, addon_locale.submit_form)
    form_button:SetScript("OnClick", show_form_link)

    local fojji = addon_table.use("fojji")
    local fojji_controls = type(fojji.add_settings) == "function"
        and fojji.add_settings(page, custom)
    local spoken = addon_table.use("spoken")
    local questie = addon_table.use("questie")
    local function add_integration_checkbox(option, text)
        local check = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        check.text:SetFontObject("GameFontHighlight")
        runtime.set_fallback_text(check.text, text.checkbox)
        runtime.ensure_font(check.text)
        check:SetScript("OnClick", function (self)
            options.account[option] = self:GetChecked() == true
        end)
        check:SetScript("OnEnter", function (self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(text.checkbox_tip, 1, 1, 1, 1, true)
            runtime.ensure_font(_G.GameTooltipTextLeft1)
            GameTooltip:Show()
        end)
        check:SetScript("OnLeave", GameTooltip_Hide)
        return check
    end

    local spoken_check = add_integration_checkbox("translate_spoken", addon_table.spoken_locale_uk)
    local questie_check = add_integration_checkbox("translate_questie", addon_table.questie_settings_uk)

    local function refresh_integration_controls()
        local fojji_available = fojji_controls and type(fojji.available) == "function"
            and fojji.available()
        local anchor = fojji_available and fojji_controls or custom
        local spoken_available = spoken.available()

        spoken_check:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
        spoken_check:SetShown(spoken_available)
        spoken_check:SetChecked(options.account.translate_spoken ~= false)
        if spoken_available then anchor = spoken_check end

        local questie_available = questie.available()
        questie_check:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
        questie_check:SetShown(questie_available)
        questie_check:SetChecked(options.account.translate_questie ~= false)
        if questie_available then anchor = questie_check end

        custom_controls:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
    end
    page.OnRefresh = refresh_tooltip_mode_controls
    page:SetScript("OnShow", refresh_tooltip_mode_controls)
    page:HookScript("OnShow", refresh_integration_controls)
    refresh_integration_controls()

    local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, page, "UA Forever")
    if not ok or not category then return end
    if not pcall(Settings.RegisterAddOnCategory, category) then return end

    settings_ui.page = page
    settings_ui.category = category
    refresh_tooltip_mode_controls()
end

local settings_generation_sequence = 0
local settings_scroll_boxes = setmetatable({}, { __mode = "k" })
local action_measurements = setmetatable({}, { __mode = "k" })
local action_fit_depth = setmetatable({}, { __mode = "k" })
local settings_text_pass

local function settings_surface()
    return registry.get("settings")
end

local function begin_settings_generation(panel)
    local surface = settings_surface()
    if not surface then return nil end
    settings_generation_sequence = settings_generation_sequence + 1
    runtime.begin_generation(surface,
        "settings-category:" .. settings_generation_sequence .. ":" .. tostring(panel))
    return surface
end

local function ensure_settings_generation()
    local surface = settings_surface()
    if surface and runtime.generation(surface) <= 0 then
        runtime.begin_generation(surface, "settings-initial")
    end
    return surface
end

local function translate_region(region, slot, instance)
    if not region then return false end
    if settings_text_pass then
        if settings_text_pass[region] then return false end
        settings_text_pass[region] = true
    end
    local surface = ensure_settings_generation()
    if not surface then return false end
    return strings.translate_region(region, nil, slot or "ui.text", surface,
        "dynamic", tostring(instance or region))
end

local function safe_method(owner, method, ...)
    if not owner then return nil end
    local ok_method, callback = pcall(function () return owner[method] end)
    if not ok_method or type(callback) ~= "function" then return nil end
    local ok, value = pcall(callback, owner, ...)
    local secret = type(runtime.is_secret_value) == "function"
        and runtime.is_secret_value(value)
    if ok and not secret then return value end
end

local function safe_source(value)
    if type(runtime.safe_string_or_nil) == "function" then
        return runtime.safe_string_or_nil(value)
    end
    return type(value) == "string" and value ~= "" and value or nil
end

local function frame_initializer(frame, supplied)
    local supplied_type = type(supplied)
    if supplied_type == "table" or supplied_type == "userdata" then
        return supplied
    end
    return safe_method(frame, "GetElementData")
end

local function initializer_data(initializer)
    local data = safe_method(initializer, "GetData")
    if data ~= nil then return data end
    local ok, direct = pcall(function () return initializer and initializer.data end)
    return ok and direct or nil
end

local function initializer_name(frame, supplied)
    return safe_method(frame_initializer(frame, supplied), "GetName")
end

local function fit_row_label(frame)
    local region = frame and frame.Text
    local claim = region and runtime.get(region)
    if not claim or claim.visible_original or runtime.combat_locked()
        or not runtime.can_write_text(region) then return end
    -- Only change the display FontString. The native Settings view, extent
    -- calculator and pooled control geometry must remain Blizzard-owned.
    if type(region.SetMaxLines) == "function" and safe_method(region, "GetMaxLines") ~= 0 then
        pcall(region.SetMaxLines, region, 0)
    end
    if type(region.SetWordWrap) == "function" and safe_method(region, "CanWordWrap") ~= true then
        pcall(region.SetWordWrap, region, true)
    end
    if type(region.SetHeight) == "function" then pcall(region.SetHeight, region, 0) end
end

local function fit_action_region(region)
    local button = safe_method(region, "GetParent")
    if button and not action_fit_depth[button] then
        layout.fit_settings_action_button(button, region)
    end
end

local function translate_source_region(region, source, slot, instance, override)
    if not region then return false end
    if settings_text_pass and settings_text_pass[region] and not override then return false end
    source = safe_source(source)
    if not source then return translate_region(region, slot, instance) end

    local translated, _, source_kind, category, inferred_slot,
        inferred_option, provenance
    if type(override) == "string" and override ~= "" then
        translated = override
        source_kind = "context"
    elseif type(resolver.find_ui) ~= "function" then
        return translate_region(region, slot, instance)
    else
        translated, _, source_kind, category, inferred_slot,
            inferred_option, provenance = resolver.find_ui(source, region, {
                slot = slot or "ui.text",
            })
    end
    if not translated or translated == source then
        -- The supplied native source was already looked up. A fallback is
        -- useful only if the visible region actually contains another value.
        if safe_source(safe_method(region, "GetText")) == source
            and not source:find("[\208\209]") then
            if settings_text_pass then settings_text_pass[region] = true end
            return false
        end
        return translate_region(region, slot, instance)
    end

    if settings_text_pass then settings_text_pass[region] = true end
    local surface = ensure_settings_generation()
    return runtime.apply(region, {
        owner = "settings", slot = slot or inferred_slot or "ui.text",
        source = source, translated = translated,
        category = category, option = inferred_option,
        lookup_tier = source_kind,
        catalog_source = provenance and provenance.source,
        surface = surface, phase = "dynamic",
        generation = surface and runtime.generation(surface) or nil,
        instance = tostring(instance or region),
        priority = type(runtime.priority_for_source) == "function"
            and runtime.priority_for_source(source_kind)
            or runtime.PRIORITY.STATIC_UI or runtime.PRIORITY.CONTEXT,
        -- This callback runs after both an initial write and an original/text
        -- mode change. Registering it as after_apply as well repeats the work.
        after_visibility = slot == "ui.action" and fit_action_region or nil,
    })
end

local function set_width(frame, width)
    if frame and type(frame.SetWidth) == "function" then
        if runtime.combat_locked and runtime.combat_locked() then return end
        local current = safe_method(frame, "GetWidth")
        if type(current) == "number" and math.abs(current - width) <= 0.5 then return end
        pcall(frame.SetWidth, frame, width)
    end
end

local function action_signature(button, region)
    local font, size, flags = region:GetFont()
    local text_scale, enabled, visible = 1, nil, nil
    if type(region.GetTextScale) == "function" then text_scale = region:GetTextScale() end
    if type(button.IsEnabled) == "function" then enabled = button:IsEnabled() end
    if type(button.IsVisible) == "function" then visible = button:IsVisible() end
    return region:GetText(), font, size, flags, region:GetEffectiveScale(),
        button:GetEffectiveScale(), text_scale, enabled, visible
end

local function action_secret(value)
    if type(runtime.is_secret_value) == "function" then return runtime.is_secret_value(value) end
    if type(_G.issecretvalue) ~= "function" then return false end
    local ok, secret = pcall(_G.issecretvalue, value)
    return not ok or secret == true
end

local function fit_settings_button(button, region)
    if action_fit_depth[button] then return end
    if runtime.combat_locked() then return end
    if not region then region = safe_method(button, "GetFontString") end
    if not region then return end
    local width = layout.safe_dimension(button, "GetWidth")
    if not width then return end
    local ok, text, font, size, flags, region_scale, button_scale, text_scale, enabled, visible =
        pcall(action_signature, button, region)
    local cacheable = ok and not action_secret(text) and not action_secret(font)
        and not action_secret(size) and not action_secret(flags)
        and not action_secret(region_scale) and not action_secret(button_scale)
        and not action_secret(text_scale) and not action_secret(enabled) and not action_secret(visible)
        and type(text) == "string" and type(font) == "string"
        and type(size) == "number" and type(region_scale) == "number"
        and type(button_scale) == "number" and type(text_scale) == "number"
        and (flags == nil or type(flags) == "string")
        and (enabled == nil or type(enabled) == "boolean")
        and (visible == nil or type(visible) == "boolean")
        and size > 0 and region_scale > 0 and button_scale > 0 and text_scale > 0
    local cached = cacheable and action_measurements[region] or nil
    local required
    if cached and cached.text == text and cached.font == font and cached.size == size
        and cached.flags == flags and cached.region_scale == region_scale
        and cached.button_scale == button_scale and cached.text_scale == text_scale
        and cached.enabled == enabled and cached.visible == visible then
        required = cached.width
    else
        action_measurements[region] = nil
        local text_width = layout.safe_dimension(region, "GetUnboundedStringWidth")
            or layout.safe_dimension(region, "GetStringWidth")
        local measured_text = text_width and text_width > 0
        local button_text_width = layout.safe_dimension(button, "GetTextWidth")
        if button_text_width then text_width = math.max(text_width or 0, button_text_width) end
        if not text_width or text_width <= 0 then return end
        required = math.max(SETTINGS_BUTTON_WIDTH,
            math.ceil(text_width + SETTINGS_BUTTON_TEXT_PADDING))
        if cacheable and measured_text then
            action_measurements[region] = { text = text, font = font, size = size,
                flags = flags, region_scale = region_scale, button_scale = button_scale,
                text_scale = text_scale, enabled = enabled, visible = visible, width = required }
        end
    end
    -- Native width resets replay the measured width without measuring text.
    -- Write permissions are checked for every actual mutation, never cached.
    if math.abs(width - required) > 0.5 and runtime.can_write_text(button) then
        pcall(button.SetWidth, button, required)
    end
end

settings_ui.fit_action_button = fit_settings_button

local function translate_action_source(button, region, source, instance)
    local depth = action_fit_depth[button] or 0
    action_fit_depth[button] = depth + 1
    local ok, err = pcall(translate_source_region, region, source, "ui.action", instance)
    action_fit_depth[button] = depth > 0 and depth or nil
    if not ok then error(err, 0) end
    if depth == 0 then fit_settings_button(button, region) end
end

local function hook_native_region(region, slot, instance)
    if not region then return end
    hooks.region(region, "SetText", function (self, source)
        if type(runtime.is_applying) == "function"
            and runtime.is_applying(self) then return end
        translate_source_region(self, source, slot, instance)
    end)
end

local function translate_dropdown(frame, dropdown)
    if not dropdown then return end
    set_width(dropdown, SETTINGS_DROPDOWN_WIDTH)
    local source_ok, source = pcall(function () return dropdown.text end)
    local function translate_value(region, native_source)
        if not region then return end
        if runtime.is_applying and runtime.is_applying(region) then return end
        -- Rows are pooled: resolve the current setting on every native write.
        -- Never replace dropdown.text or optionData; both also feed the menu.
        local current_setting = safe_method(frame, "GetSetting")
        local current_variable = safe_method(current_setting, "GetVariable")
        local current_source = safe_source(native_source)
        if not current_source then return end
        local is_nameplate = type(current_variable) == "string"
            and current_variable:find("UNIT_NAMEPLATES_", 1, true) == 1
        -- This proxy uses the native display global as its variable key in 70888.
        local toast_variable = safe_source(_G.OPTIONS_MENU_INTERFACE_TOASTS_TEXT)
        local is_toast = toast_variable and current_variable == toast_variable
        local toast_none = safe_source(_G.NONE)
        local cast_none = safe_source(_G.UNIT_NAMEPLATES_CAST_BAR_DISPLAY_NONE)
        -- The native formatter joins selected checkbox labels with ", ".
        -- Single toast/cast-bar selections can also have long full labels.
        local summarize_toasts = is_toast and toast_none and current_source ~= toast_none
        local summarize_nameplates = is_nameplate and (current_source:find(", ", 1, true)
            or current_variable == "UNIT_NAMEPLATES_CAST_BAR_DISPLAY"
                and cast_none and current_source ~= cast_none)
        if summarize_toasts or summarize_nameplates then
            local count = 1
            for _ in current_source:gmatch(", ") do count = count + 1 end
            local surface = ensure_settings_generation()
            runtime.apply(region, {
                owner = is_toast and "settings-toasts" or "settings-nameplates",
                slot = is_toast and "ui.selection" or "nameplate.selection",
                source = current_source, translated = surface_text.selected(count),
                surface = surface, phase = "dynamic",
                generation = surface and runtime.generation(surface) or nil,
                instance = tostring(frame),
                priority = runtime.PRIORITY.CONTEXT,
            })
            return
        end
        local values = type(current_variable) == "string" and surface_text.short_values
            and surface_text.short_values[current_variable]
        translate_source_region(region, current_source, "ui.value", frame,
            values and current_source and values[current_source])
    end
    translate_value(dropdown.Text, source_ok and source or nil)
    hooks.region(dropdown.Text, "SetText", translate_value)
end

local function translate_row(frame, supplied_initializer)
    if not frame then return end
    local initializer = frame_initializer(frame, supplied_initializer)
    local label_source = safe_source(initializer_name(frame, initializer))
    translate_source_region(frame.Text, label_source, "ui.label", frame,
        surface_text.short_labels and label_source and surface_text.short_labels[label_source])
    fit_row_label(frame)
    translate_region(frame.Title, "ui.title", frame)
    translate_region(frame.Label, "ui.label", frame)
    translate_region(frame.text, "ui.text", frame)
    local control = frame.Control
    translate_region(control and control.Label, "ui.label", frame)
    local dropdown = control and control.Dropdown
    translate_dropdown(frame, dropdown)
    if dropdown and type(dropdown.GetFontString) == "function" then
        local ok, region = pcall(dropdown.GetFontString, dropdown)
        if ok and region ~= dropdown.Text then
            translate_region(region, "ui.value", frame)
        end
    end
    if dropdown then
        hooks.region(dropdown, "UpdateText", function (self)
            translate_dropdown(frame, self)
        end)
    end
    local button = frame.Button
    if button and type(button.GetFontString) == "function" then
        local ok, region = pcall(button.GetFontString, button)
        if ok and region then
            -- Blizzard has already evaluated the button label. Calling its
            -- evaluator again from addon code can reach restricted APIs
            -- (for example C_Discord.IsUserOAuthed).
            local source = safe_method(region, "GetText")
            translate_action_source(button, region, source, frame)
            hooks.region(region, "SetText", function (self, native_source)
                if runtime.is_applying and runtime.is_applying(self) then return end
                translate_action_source(button, self, native_source, frame)
            end)
            hooks.region(button, "SetText", function (self, native_source)
                local font_string = safe_method(self, "GetFontString")
                translate_action_source(self, font_string, native_source, frame)
            end)
            local function fit_current_button(self)
                fit_settings_button(self, safe_method(self, "GetFontString"))
            end
            -- Checkbox action rows call SetEnabled after SetText, which can
            -- select another font. Hook the actual pooled button as well as
            -- the row's mixin, including late registration on an existing row.
            hooks.region(button, "SetEnabled", fit_current_button)
            hooks.region_script(button, "OnShow", fit_current_button,
                "settings-action-width")
        end
    end

    local sub_text = frame.SubTextContainer and frame.SubTextContainer.SubText
    translate_region(sub_text, "ui.text", frame)
    translate_region(frame.PreviewFontString, "ui.label", frame)
    translate_region(frame.PreviewFrame and frame.PreviewFrame.PreviewFontString,
        "ui.label", frame)
    local binding_button = frame.PushToTalkKeybindButton
    local binding_text = safe_method(binding_button, "GetFontString")
    translate_region(binding_text, "ui.keybinding", frame)
    hook_native_region(binding_text, "ui.keybinding", frame)
    if binding_button then
        hooks.region(binding_button, "SetText", function (self, source)
            translate_source_region(safe_method(self, "GetFontString"),
                source, "ui.keybinding", frame)
        end)
    end
    local new_feature = frame.NewFeature
    translate_region(new_feature and new_feature.Label, "ui.label", frame)
    translate_region(new_feature and new_feature.BGLabel, "ui.label", frame)
    for _, color_frame in ipairs(frame.colorOverrideFrames or {}) do
        translate_region(color_frame and color_frame.Text, "ui.label", color_frame)
    end
end

local function translate_category_button(frame, supplied_initializer)
    if not frame then return end
    local initializer = frame_initializer(frame, supplied_initializer)
    local data = initializer_data(initializer)
    local category = data and data.category
    translate_source_region(frame.Label, safe_method(category, "GetName"),
        "ui.category", frame)
    if type(runtime.ensure_font) == "function" then
        runtime.ensure_font(frame.Label)
    end
end

local function translate_category_header(frame, supplied_initializer)
    if not frame then return end
    local data = initializer_data(frame_initializer(frame, supplied_initializer))
    translate_source_region(frame.Label, data and data.label,
        "ui.category-header", frame)
end

local function translate_search_category(frame, supplied_initializer)
    if not frame then return end
    local data = initializer_data(frame_initializer(frame, supplied_initializer))
    translate_source_region(frame.Title,
        safe_method(data and data.category, "GetQualifiedName"),
        "ui.search-category", frame)
end

local function translate_section_header(frame, supplied_initializer)
    if not frame then return end
    translate_source_region(frame.Title,
        initializer_name(frame, supplied_initializer), "ui.section", frame)
    if frame.Title and type(frame.Title.SetTextToFit) == "function" then
        local text = safe_method(frame.Title, "GetText")
        if text then pcall(frame.Title.SetTextToFit, frame.Title, text) end
    end
end

local function translate_list_element(frame, supplied_initializer)
    if not frame then return end
    translate_source_region(frame.Text,
        initializer_name(frame, supplied_initializer), "ui.label", frame)
    fit_row_label(frame)
end

local function translate_expandable_section(frame, supplied_initializer)
    if not frame then return end
    translate_source_region(frame.Button and frame.Button.Text,
        initializer_name(frame, supplied_initializer), "ui.section", frame)
end

local function translate_keybinding_buttons(frame)
    if not frame then return end
    local unbound = safe_source(_G.NOT_BOUND)
    if not unbound then return end
    for _, key in ipairs({ "Button1", "Button2", "CustomButton" }) do
        local button = frame[key]
        local region = safe_method(button, "GetFontString")
        local source = safe_source(safe_method(region, "GetText"))
        if source then
            local claim = runtime.get(region)
            local owned = claim and claim.owner == "settings"
                and claim.slot == "ui.keybinding"
            if owned and source == claim.translated then source = claim.source end
            local color, body, reset = source:match("^(|c%x%x%x%x%x%x%x%x)(.*)(|r)$")
            if not color then
                color, body, reset = source:match("^(|cn[%w_]+:)(.*)(|r)$")
            end
            if (body or source) == unbound then
                local translated = resolver.find_ui(unbound, region)
                if translated and translated ~= unbound then
                    translate_source_region(region, source, "ui.keybinding", button,
                        color and color .. translated .. reset or translated)
                end
            elseif owned then
                -- A real key replaced this pooled button's old status. Drop
                -- only our stale claim so later restoration cannot revive it.
                runtime.release(region, "settings", "ui.keybinding")
            end
        end
    end
end

local function translate_keybinding(frame, supplied_initializer)
    if not frame then return end
    local initializer = frame_initializer(frame, supplied_initializer)
    local data = initializer_data(initializer)
    local source
    if data and type(data.bindingIndex) == "number"
        and type(_G.GetBinding) == "function"
        and type(_G.GetBindingName) == "function" then
        local ok, action = pcall(_G.GetBinding, data.bindingIndex)
        if ok and action then
            local name_ok, name = pcall(_G.GetBindingName, action)
            if name_ok then source = name end
        end
    end
    translate_source_region(frame.Label, source, "ui.label", frame)
    translate_keybinding_buttons(frame)
end

local function translate_keybinding_preface(frame, source_key)
    if not frame then return end
    local source = type(source_key) == "string" and _G[source_key] or nil
    translate_source_region(frame.text, source, "ui.text", frame)
end

local function translate_minimal_tab(tab, slot, instance, override, source_override)
    if not tab then return end
    local region = tab.Text
    translate_source_region(region, source_override or tab.tabText,
        slot, instance or tab, override)
    if region then
        if type(runtime.ensure_font) == "function" then runtime.ensure_font(region) end
        local width = safe_method(region, "GetStringWidth")
        if type(width) == "number" then set_width(tab, width + MINIMAL_TAB_PADDING) end
    end
    for _, method in ipairs({ "OnSelected", "OnEnter", "OnLeave" }) do
        hooks.region(tab, method, function (self)
            translate_minimal_tab(self, slot, instance or self,
                override, source_override)
        end)
    end
end

local function translate_advanced_quality_section(section)
    if not section then return end
    -- This graphics section is one pooled Settings row with its own XML
    -- controls, so the ordinary SettingsListElement hooks never see its labels.
    local regions_ok, regions = pcall(function () return { section:GetRegions() } end)
    if regions_ok then
        for _, region in ipairs(regions) do
            translate_region(region, "ui.label", section)
        end
    end
    local base_tab = section.BaseTab
    local raid_tab = section.RaidTab
    translate_minimal_tab(base_tab, "graphics.base-tab", section,
        surface_text.base_tab, "Base")
    translate_minimal_tab(raid_tab, "graphics.raid-tab", section)

    for _, controls in ipairs({ section.BaseQualityControls,
        section.RaidQualityControls }) do
        if controls then
            for _, control in ipairs(controls.Controls or {}) do
                translate_region(control and control.Text, "ui.label", control)
                local dropdown = control and control.Control and control.Control.Dropdown
                if dropdown then
                    translate_dropdown(control, dropdown)
                    hooks.region(dropdown, "UpdateText", function (self)
                        translate_dropdown(control, self)
                    end)
                end
            end
        end
    end
end

local function translate_panel_chrome(panel)
    if not panel then return end
    translate_source_region(panel.NineSlice and panel.NineSlice.Text,
        _G.SETTINGS_TITLE, "ui.title", panel)
    set_width(panel.CloseButton, SETTINGS_CHROME_BUTTON_WIDTH)
    set_width(panel.ApplyButton, SETTINGS_CHROME_BUTTON_WIDTH)
    translate_source_region(panel.CloseButton and panel.CloseButton.Text,
        _G.SETTINGS_CLOSE, "ui.action", panel)
    translate_source_region(panel.ApplyButton and panel.ApplyButton.Text,
        _G.SETTINGS_APPLY, "ui.action", panel)
    translate_minimal_tab(panel.GameTab, "ui.tab", panel)
    translate_minimal_tab(panel.AddOnsTab, "ui.tab", panel)
    local instructions = panel.SearchBox and panel.SearchBox.Instructions
    translate_source_region(instructions,
        panel.SearchBox and panel.SearchBox.instructionText,
        "ui.search-placeholder", panel)

    local container = panel.Container
    local list = container and container.SettingsList
    local header = list and list.Header
    translate_region(header and header.Title, "ui.title", panel)
    hook_native_region(header and header.Title, "ui.title", panel)
    local defaults = header and header.DefaultsButton
    set_width(defaults, SETTINGS_CHROME_BUTTON_WIDTH)
    translate_source_region(defaults and defaults.Text,
        _G.SETTINGS_DEFAULTS, "ui.action", panel)
end

local function settings_objects(frame, method)
    if not frame then return {} end
    local ok, objects = pcall(function ()
        local callback = frame[method]
        if type(callback) ~= "function" then return {} end
        return { callback(frame) }
    end)
    return ok and objects or {}
end

-- Only walk a completed row, never the whole panel from a text-write hook.
-- This also covers Forever-specific templates and nested controls that do
-- not use one of the named Blizzard mixins below.
local function pin_settings_row(frame, root, depth, seen)
    if not frame or depth < 0 or seen[frame] then return end
    seen[frame] = true
    local kind = safe_method(frame, "GetObjectType")
    if kind == "GameTooltip" or kind == "EditBox" then return end
    for _, region in ipairs(settings_objects(frame, "GetRegions")) do
        if safe_method(region, "GetObjectType") == "FontString" then
            -- Binding text belongs to the dedicated unbound-status handler;
            -- a real key combination must never enter the generic UI lookup.
            if frame ~= root.Button1 and frame ~= root.Button2 and frame ~= root.CustomButton then
                translate_region(region, "ui.text", root)
                hook_native_region(region, "ui.text", root)
                hooks.region(region, "SetTextToFit", function (self, source)
                    if runtime.is_applying and runtime.is_applying(self) then return end
                    translate_source_region(self, source, "ui.text", root)
                end)
            end
        end
    end
    for _, child in ipairs(settings_objects(frame, "GetChildren")) do
        pin_settings_row(child, root, depth - 1, seen)
    end
end

local function with_settings_text_pass(callback, frame, initializer)
    local previous = settings_text_pass
    settings_text_pass = previous or {}
    local ok, err = pcall(callback, frame, initializer)
    settings_text_pass = previous
    if not ok then error(err, 0) end
end

local function complete_settings_row(frame, initializer)
    if not frame then return end
    if frame.BaseQualityControls then
        translate_advanced_quality_section(frame)
        return
    elseif frame.Button1 and frame.Button2 then
        translate_keybinding(frame, initializer or frame.initializer)
    else
        translate_row(frame, initializer)
    end
    pin_settings_row(frame, frame, 4, settings_text_pass)
end

local function translate_completed_settings_row(frame, initializer)
    with_settings_text_pass(complete_settings_row, frame, initializer)
end

local function complete_category_row(frame, initializer)
    if not frame then return end
    local data = initializer_data(frame_initializer(frame, initializer))
    if data and data.category then
        translate_category_button(frame, initializer)
    elseif data and data.label then
        translate_category_header(frame, initializer)
    end
    pin_settings_row(frame, frame, 2, settings_text_pass)
end

local function translate_completed_category_row(frame, initializer)
    with_settings_text_pass(complete_category_row, frame, initializer)
end

local function watch_settings_scroll_box(box, callback)
    if not box then return end
    local event = _G.ScrollBoxListMixin and ScrollBoxListMixin.Event
        and ScrollBoxListMixin.Event.OnInitializedFrame
    if not event then
        event = _G.ScrollBoxListViewMixin and ScrollBoxListViewMixin.Event
            and ScrollBoxListViewMixin.Event.OnInitializedFrame
    end
    if not event or settings_scroll_boxes[box] then return end
    local registered = pcall(function ()
        box:RegisterCallback(event, profile_callback("settings.row-initialized", function (_, row, initializer)
            if options.work_enabled and not options.work_enabled("settings") then return end
            callback(row, initializer)
        end), settings_scroll_boxes)
    end)
    if registered then settings_scroll_boxes[box] = true end
end

local function prepare_settings_lists(panel)
    if not panel then return end
    local list = safe_method(panel, "GetSettingsList")
        or panel.Container and panel.Container.SettingsList
    local categories = safe_method(panel, "GetCategoryList") or panel.CategoryList
    watch_settings_scroll_box(list and list.ScrollBox, translate_completed_settings_row)
    watch_settings_scroll_box(categories and categories.ScrollBox, translate_completed_category_row)
end

local function for_each_settings_frame(box, callback)
    if not box or safe_method(box, "HasView") == false then return end
    if type(box.ForEachFrame) == "function" then
        pcall(box.ForEachFrame, box, callback)
        return
    end
    local frames = safe_method(box, "GetFrames")
    if type(frames) == "table" then
        for _, frame in ipairs(frames) do callback(frame) end
    end
end

local function translate_visible_categories(panel)
    local category_list = safe_method(panel, "GetCategoryList") or panel and panel.CategoryList
    local scroll_box = category_list and category_list.ScrollBox
    for_each_settings_frame(scroll_box, translate_completed_category_row)
end

local function translate_visible_settings(panel)
    if not panel then return end
    translate_panel_chrome(panel)
    translate_visible_categories(panel)
    local list = safe_method(panel, "GetSettingsList")
        or panel.Container and panel.Container.SettingsList
    local scroll_box = list and list.ScrollBox
    for_each_settings_frame(scroll_box, translate_completed_settings_row)
end

local function schedule_visible_settings(panel)
    if not panel then return end
    scheduler.request("settings-visible-rows", nil, function ()
        local ok, shown = pcall(panel.IsShown, panel)
        if ok and shown then translate_visible_settings(panel) end
    end)
end

local function displayed_category(panel)
    prepare_settings_lists(panel)
    translate_panel_chrome(panel)
    schedule_visible_settings(panel)
end

local function declare_settings_hook(id, kind, target, method, callback)
    if type(registry.declare_hook) ~= "function" then return end
    registry.declare_hook({
        id = "settings." .. id,
        surface = "settings",
        kind = kind,
        target = target,
        method = method,
        required = true,
        fallbackEvent = "SettingsPanel.DisplayCategory",
        verifiedBuild = 70205,
        callback = callback,
    })
end

local function declare_settings_hooks()
    local init_hooks = {
        { "category.button", "SettingsCategoryListButtonMixin",
            translate_category_button },
        { "category.header", "SettingsCategoryListHeaderMixin",
            translate_category_header },
        { "search.category", "SettingsListSearchCategoryMixin",
            translate_search_category },
        { "section.header", "SettingsListSectionHeaderMixin",
            translate_section_header },
        { "list.element", "SettingsListElementMixin",
            translate_list_element },
        { "expandable.section", "SettingsExpandableSectionMixin",
            translate_expandable_section },
        { "quality.section", "SettingsAdvancedQualitySectionMixin",
            translate_advanced_quality_section },
        { "checkbox.control", "SettingsCheckboxControlMixin", translate_row },
        { "slider.control", "SettingsSliderControlMixin", translate_row },
        { "dropdown.control", "SettingsDropdownControlMixin", translate_row },
        { "button.control", "SettingsButtonControlMixin", translate_row },
        { "color.control", "SettingsColorSwatchControlMixin", translate_row },
        { "checkbox.button", "SettingsCheckboxWithButtonControlMixin",
            translate_row },
        { "checkbox.slider", "SettingsCheckboxSliderControlMixin",
            translate_row },
        { "checkbox.dropdown", "SettingsCheckboxDropdownControlMixin",
            translate_row },
        { "checkbox.color", "SettingsCheckboxWithColorSwatchControlMixin",
            translate_row },
        { "keybinding", "KeyBindingFrameBindingTemplateMixin",
            translate_keybinding },
        { "keybinding.preface", "SettingsKeybindingPrefaceMixin",
            translate_keybinding_preface },
        { "voice.keybinding", "VoicePushToTalkMixin", translate_row },
    }
    for _, definition in ipairs(init_hooks) do
        declare_settings_hook(definition[1] .. ".init", "mixin",
            definition[2], "Init", definition[3])
    end
    declare_settings_hook("quality.section.tab", "mixin",
        "SettingsAdvancedQualitySectionMixin", "OnTabSelected",
        translate_advanced_quality_section)
    declare_settings_hook("dropdown.control.init-dropdown", "mixin",
        "SettingsDropdownControlMixin", "InitDropdown", translate_row)
    declare_settings_hook("category.button.state", "mixin",
        "SettingsCategoryListButtonMixin", "UpdateStateInternal",
        translate_category_button)
    declare_settings_hook("checkbox.button.state", "mixin",
        "SettingsCheckboxWithButtonControlMixin", "EvaluateState", translate_row)
    declare_settings_hook("voice.keybinding.state", "mixin",
        "VoicePushToTalkMixin", "EvaluateState", translate_row)
    declare_settings_hook("keybinding.state", "mixin",
        "KeyBindingFrameBindingTemplateMixin", "UpdateBindingState",
        translate_keybinding_buttons)
    declare_settings_hook("auto-loot.label", "mixin",
        "AutoLootDropdownControlMixin", "UpdateLabel", translate_row)
    declare_settings_hook("list.display", "mixin", "SettingsListMixin",
        "Display", function () schedule_visible_settings(_G.SettingsPanel) end)
    declare_settings_hook("panel.current-category", "frame", "SettingsPanel",
        "SetCurrentCategory", function (panel)
            begin_settings_generation(panel)
        end)
    declare_settings_hook("panel.output", "frame", "SettingsPanel",
        "SetOutputText", function (panel, source)
            translate_source_region(panel.OutputText, source,
                "ui.status", panel)
        end)
    declare_settings_hook("panel.show", "frame", "SettingsPanel", "OnShow",
        displayed_category)
    declare_settings_hook("panel.category", "frame", "SettingsPanel",
        "DisplayCategory", displayed_category)
end

settings_ui.prepare = function ()
    register_addon_settings()
    if tooltips.prepare_settings then tooltips.prepare_settings() end
    local surface = registry.get("settings")
    if surface then
        surface.static = function ()
            translate_visible_settings(_G.SettingsPanel)
        end
    end
    -- These executable declarations correspond directly to the Camelot
    -- 1.60.1 Settings writers. Unknown addon ownership is handled by the
    -- manifest's safe unscoped ADDON_LOADED retry.
    declare_settings_hooks()
    displayed_category(_G.SettingsPanel)
end
