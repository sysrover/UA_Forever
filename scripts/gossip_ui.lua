local _, addon_table = ...

local entries = addon_table.use("entries")
local auto_scan = addon_table.use("auto_scan")
local options = addon_table.use("options")
local runtime = addon_table.use("translation_runtime")
local resolver = addon_table.use("translation_resolver")
local renderer = addon_table.use("spell_template_renderer")
local gossip_ui = addon_table.use("gossip_ui")
local scheduler = addon_table.use("translation_scheduler")
local utils = addon_table.use("utils")
local hooks = addon_table.use("translation_hooks").bind("gossip")
local profiler = addon_table.use("performance_profile")

local element_extent_overrides = setmetatable({}, { __mode = "k" })
local hooked_extent_views = setmetatable({}, { __mode = "k" })
local registered_scroll_boxes = setmetatable({}, { __mode = "k" })
local row_hook = "GossipFrame.GreetingPanel.ScrollBox.OnInitializedFrame"
local setup_hook = "GossipGreetingTextMixin.Setup"

local function safe_string(value)
    if type(_G.issecretvalue) == "function" then
        local ok, secret = pcall(_G.issecretvalue, value)
        if not ok or secret then return nil end
    end
    return type(value) == "string" and value ~= "" and value or nil
end

local function npc_name()
    local ok, name = pcall(_G.UnitName, "npc")
    return ok and safe_string(name) or nil
end

local function npc_id(name)
    local ok, guid = pcall(_G.UnitGUID, "npc")
    local id = ok and safe_string(guid) and utils.npc_id_from_guid(guid)
    if id then return id end
    -- A dialog can still have a public NPC name when its GUID is restricted.
    -- Object greetings use a separate lookup and have no NPC unit.
    local exists_ok, exists = pcall(_G.UnitExists, "npc")
    if not exists_ok or runtime.is_secret_value(exists) or exists ~= true then return end
    name = name or npc_name()
    if name then return entries.lookup_id("npc", name) end
end

local function apply(region, slot, source, translated, category, option)
    if not region then return end
    -- Setup has just written to a pooled row. Discard the previous row claim.
    runtime.invalidate(region)
    if not safe_string(source) or not safe_string(translated) then return end
    return runtime.apply(region, {
        owner = "gossip", slot = slot, source = source,
        translated = translated, category = category,
        option = type(option) == "string" and option or nil,
        options = type(option) == "table" and option or nil,
        surface = "gossip",
        priority = runtime.PRIORITY.DOMAIN,
    })
end

local function gossip_scroll_box()
    local panel = _G.GossipFrame and _G.GossipFrame.GreetingPanel
    return panel and panel.ScrollBox or nil
end

local function ensure_gossip_extent_hook()
    local scroll_box = gossip_scroll_box()
    if not scroll_box or type(scroll_box.GetView) ~= "function" then return end
    local ok, view = pcall(scroll_box.GetView, scroll_box)
    if not ok or not view then return end
    if hooked_extent_views[view] then return scroll_box, view end
    if type(view.GetElementExtentCalculator) ~= "function"
        or type(view.SetElementExtentCalculator) ~= "function" then return end
    local calculator_ok, calculator = pcall(view.GetElementExtentCalculator, view)
    if not calculator_ok or type(calculator) ~= "function" then return end
    local installed = pcall(view.SetElementExtentCalculator, view,
        function (data_index, element_data)
            return element_extent_overrides[element_data] or calculator(data_index, element_data)
        end)
    if not installed then return end
    hooked_extent_views[view] = true
    return scroll_box, view
end

local function refresh_gossip_element_layout(frame, extent_region)
    extent_region = extent_region or frame
    if not frame or not extent_region or type(frame.GetElementData) ~= "function"
        or type(extent_region.GetHeight) ~= "function" then return end
    local scroll_box, view = ensure_gossip_extent_hook()
    if not scroll_box or not view or type(scroll_box.FullUpdate) ~= "function" then
        return
    end
    local data_ok, element_data = pcall(frame.GetElementData, frame)
    local height_ok, height = pcall(extent_region.GetHeight, extent_region)
    if not data_ok or type(element_data) ~= "table"
        or runtime.is_secret_value(element_data)
        or not height_ok or runtime.is_secret_value(height)
        or type(height) ~= "number" or height <= 0
        or element_extent_overrides[element_data] == height then return end
    element_extent_overrides[element_data] = height
    scheduler.request("gossip-element-layout", nil, function ()
        local current_ok, current_view = pcall(scroll_box.GetView, scroll_box)
        if not current_ok or current_view ~= view then return end
        local immediate = _G.ScrollBoxConstants
            and _G.ScrollBoxConstants.UpdateImmediately or true
        pcall(scroll_box.FullUpdate, scroll_box, immediate)
    end)
end

local function font_string(button)
    local ok, region = pcall(button.GetFontString, button)
    return ok and region or nil
end

local function replace_title(source, title, translation)
    local first, last = source:find(title, 1, true)
    if not first then return nil end
    return source:sub(1, first - 1) .. translation .. source:sub(last + 1)
end

local function quest_title(button, info)
    local quest_id = info and info.questID
    local title = info and info.title
    local region = font_string(button)
    if not region then return end
    local ok, source = pcall(region.GetText, region)
    source = ok and safe_string(source) or nil
    runtime.invalidate(region)
    if not source or not safe_string(title) or not options.can_lookup("translate_quest") then return end
    local entry = entries.get_entry("quest", quest_id)
    local translated = entry and safe_string(entry[1])
    if not translated then translated = entries.get_glossary_text(title) end
    translated = safe_string(translated) or title

    local localized
    local is_trivial = info.isTrivial
    if not runtime.is_secret_value(is_trivial) and is_trivial == true then
        local template = safe_string(_G.TRIVIAL_QUEST_DISPLAY)
        if template and renderer.format_arguments(template, title) == source then
            local target = safe_string(resolver.find_ui(template, region))
            if target and target ~= template then
                localized = renderer.format_arguments(target, translated)
            end
        end
    end
    if not localized and translated ~= title then
        localized = replace_title(source, title, translated)
    end
    if not localized or localized == source then return end
    local applied = apply(region, "quest:" .. tostring(quest_id) .. ".name",
        source, localized, "quest",
        { "translate_quest", "translate_gossip" })
    if options.translate_name("quest") and type(button.Resize) == "function" then
        pcall(button.Resize, button)
    end
    if applied then refresh_gossip_element_layout(button) end
end

local function greeting(frame, source, hook_name)
    hook_name = hook_name or setup_hook
    auto_scan.surface_event("gossip", "GOSSIP_SHOW")
    auto_scan.surface_hook("gossip", hook_name, true, true)
    auto_scan.surface_attempt("gossip", hook_name)
    local region = frame and frame.GreetingText
    if not region then return end
    if not safe_string(source) or not options.can_lookup("translate_gossip") then
        runtime.invalidate(region)
        return
    end
    local id = npc_id()
    local translated = entries.get_gossip_text_for_npc_talk(id, source)
    local slot = id and "npc:" .. id .. ".greeting" or "object.greeting"
    local applied = apply(region, slot, source,
        translated, nil, "translate_gossip")
    if not applied then return end
    if type(frame.SetSize) == "function" and type(region.GetHeight) == "function" then
        local ok, height = pcall(region.GetHeight, region)
        if ok and not runtime.is_secret_value(height) and type(height) == "number" then
            pcall(frame.SetSize, frame, 270, height)
        end
    end
    refresh_gossip_element_layout(frame, region)
end

local function option(button, info)
    local region = font_string(button)
    local id = npc_id()
    if not region then return end
    local ok, source = pcall(region.GetText, region)
    source = ok and safe_string(source) or nil
    runtime.invalidate(region)
    local name = info and safe_string(info.name)
    if not id or not source or not name or not options.can_lookup("translate_gossip") then return end
    local translated = entries.get_gossip_text_for_player_reply(id, name)
    translated = safe_string(translated)
    if not translated or translated == name then return end
    translated = replace_title(source, name, translated)
    if not translated then return end
    local applied = apply(region, "npc:" .. id .. ".option:"
        .. tostring(info.orderIndex), source, translated, nil, "translate_gossip")
    if type(button.Resize) == "function" then pcall(button.Resize, button) end
    if applied then refresh_gossip_element_layout(button) end
end

local function gossip_title(frame, source)
    if options.can_lookup_section and not options.can_lookup_section("npc_tooltips") then return end
    if not frame or type(frame.GetTitleText) ~= "function"
        or not safe_string(source) or not options.can_lookup("translate_npc") then return end
    -- SetGossipTitle receives UnitName("npc") directly from the client's Update.
    local id = npc_id(source)
    local entry = id and entries.get_entry("npc", id)
    local translated = entry and safe_string(entry[1])
    if not translated then return end
    local ok, region = pcall(frame.GetTitleText, frame)
    if not ok or not region then return end
    local text_ok, current = pcall(region.GetText, region)
    if not text_ok or safe_string(current) ~= source then return end
    apply(region, "npc.name", source, utils.cap(translated), nil,
        "translate_npc")
end

local function row_initialized(_, frame, data)
    if options.work_enabled and not options.work_enabled("gossip") then return end
    if runtime.is_secret_value(data) or type(data) ~= "table" then return end
    local kind = data.buttonType
    if runtime.is_secret_value(kind) or type(kind) ~= "number" then return end
    if kind == _G.GOSSIP_BUTTON_TYPE_TITLE then
        greeting(frame, data.text, row_hook)
    elseif kind == _G.GOSSIP_BUTTON_TYPE_OPTION then
        option(frame, data.info)
    elseif kind == _G.GOSSIP_BUTTON_TYPE_AVAILABLE_QUEST or kind == _G.GOSSIP_BUTTON_TYPE_ACTIVE_QUEST then
        quest_title(frame, data.info)
    end
end

local function prepare_scroll_box()
    local box = gossip_scroll_box()
    local event = _G.ScrollBoxListMixin and ScrollBoxListMixin.Event
        and ScrollBoxListMixin.Event.OnInitializedFrame
    if not box or not event or type(box.RegisterCallback) ~= "function" then return false end
    if registered_scroll_boxes[box] then return true end
    local callback = profiler.wrap and profiler.wrap(row_hook, row_initialized) or row_initialized
    local ok = pcall(box.RegisterCallback, box, event, callback, registered_scroll_boxes)
    if ok then registered_scroll_boxes[box] = true end
    auto_scan.surface_hook("gossip", row_hook, ok, false)
    return ok
end

gossip_ui.prepare = function ()
    ensure_gossip_extent_hook()
    hooks.region(_G.GossipFrameSharedMixin, "SetGossipTitle", gossip_title)
    hooks.region(_G.GossipFrame, "SetGossipTitle", gossip_title)
    -- The ScrollBox initializes actual pooled rows after the XML mixin methods
    -- have already been copied and after the row is bound to its data.
    if prepare_scroll_box() then return end
    local greeting_hook = hooks.region(_G.GossipGreetingTextMixin, "Setup", greeting)
    auto_scan.surface_hook("gossip", setup_hook, greeting_hook, false)
    hooks.region(_G.GossipOptionButtonMixin, "Setup", option)
    hooks.region(_G.GossipSharedAvailableQuestButtonMixin, "Setup", quest_title)
    hooks.region(_G.GossipSharedActiveQuestButtonMixin, "Setup", quest_title)
end
