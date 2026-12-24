local _, addon_table = ...
local pvp = addon_table.use("pvp_match_ui")
local ui = addon_table.use("panel_ui_adapter").bind("pvp-match")
local runtime = addon_table.use("translation_runtime")
local resolver = addon_table.use("translation_resolver")
local layout = addon_table.use("translation_layout")

local roots = { "PVPMatchResults", "PVPMatchScoreboard" }
local maximum_header_width = 85 -- PVPHeaderStringMixin:Init

local function translate(region, slot, counted)
    if not region or runtime.is_applying(region) then return end
    local source = ui.text(region)
    if not source or source == "" then return end
    local claim = runtime.get(region)
    local translated
    if claim and claim.owner == "pvp-match" and claim.slot == slot then
        if source == claim.translated then return end
        if source == claim.source then translated = claim.translated end
    end
    if not translated then
        if counted then
            local label, suffix = source:match("^(.-)( %b())$")
            local localized = label and resolver.find_ui(label, region)
            if localized then translated = localized .. suffix end
        end
        translated = translated or resolver.find_ui(source, region)
        if translated then
            local color, reset = source:match("^(|c%x%x%x%x%x%x%x%x).-(|r)$")
            if color and not translated:find("|c", 1, true) then
                translated = color .. translated .. reset
            end
        end
    end
    if translated and translated ~= source and ui.apply(region, translated, slot) then
        return translated
    end
end

local function translate_button(button, slot, tab)
    if not button or type(button.GetFontString) ~= "function" then return end
    local ok, region = pcall(button.GetFontString, button)
    if not ok or runtime.is_secret_value(region) or not region then return end
    local previous = runtime.get(region)
    local translated = translate(region, slot, true)
    if tab and translated and (not previous or translated ~= previous.translated)
        and type(_G.PanelTemplates_TabResize) == "function" and runtime.can_write_text(button) then
        pcall(_G.PanelTemplates_TabResize, button, 0)
    end
end

local function translate_tab(button)
    translate_button(button, "pvp-match.faction", true)
end

local function translate_leave(button)
    translate_button(button, "pvp-match.leave")
end

local function translate_title(region)
    translate(region, "pvp-match.title")
end

local function translate_header(header, constructing)
    local region = header and header.text
    if not translate(region, "pvp-match.column") or not runtime.can_write_text(region) then return end
    local limit = constructing and maximum_header_width or layout.safe_dimension(header, "GetWidth")
    local width = layout.safe_dimension(region, "GetUnboundedStringWidth")
        or layout.safe_dimension(region, "GetStringWidth")
    if not width or not limit or limit <= 0 or width <= 0 then return end
    width = math.min(width, limit)
    if not pcall(region.SetWidth, region, width) then return end

    -- ConstrainToHeader reads this width immediately after ConstructHeader.
    -- Once arranged, only the label may be fitted to its existing column.
    if constructing and runtime.can_write_text(header) then
        local wrapped = layout.safe_dimension(region, "GetWrappedWidth") or width
        wrapped = wrapped > 0 and math.min(wrapped, limit) or width
        if wrapped ~= width then pcall(region.SetWidth, region, wrapped) end
        pcall(header.SetWidth, header, wrapped)
    end
end

local function constructed_header(column, _, template)
    if template == "PVPHeaderStringTemplate" then
        translate_header(column:GetHeaderFrame(), true)
    end
end

local function added_column(builder)
    local columns = builder:GetColumns()
    ui.hooks.region(columns[#columns], "ConstructHeader", constructed_header)
end

local function refresh()
    for _, name in ipairs(roots) do
        local frame = _G[name]
        if frame then
            local builder = frame.tableBuilder
            if builder and type(builder.GetColumns) == "function" then
                ui.hooks.region(builder, "AddColumn", added_column)
            end
            local title = frame.header or frame.HeaderContainer and frame.HeaderContainer.Text
            ui.hooks.region(title, "SetText", translate_title)
            ui.hooks.region(frame.leaveButton, "SetText", translate_leave)
            for _, tab in ipairs(frame.Tabs or {}) do
                ui.hooks.region(tab, "SetText", translate_tab)
            end
            if ui.visible(frame) then
                translate_title(title)
                translate_leave(frame.leaveButton)
                for _, tab in ipairs(frame.Tabs or {}) do translate_tab(tab) end
                if builder and type(builder.GetColumns) == "function" then
                    for _, column in ipairs(builder:GetColumns()) do
                        translate_header(column:GetHeaderFrame(), false)
                    end
                end
            end
        end
    end
end

pvp.prepare = function ()
    ui.prepare(roots, "Blizzard_PVPMatch", {}, {}, refresh)
end
