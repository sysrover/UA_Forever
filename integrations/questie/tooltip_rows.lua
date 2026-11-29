local _, addon_table = ...
local questie = addon_table.use("questie")
local runtime = addon_table.use("translation_runtime")
local options = addon_table.use("options")
local layout = addon_table.use("translation_layout")
local tooltips = addon_table.use("tooltips")
local hooks = addon_table.use("translation_hooks").bind("questie-tooltips")
local profile = addon_table.use("performance_profile").wrap
local text = questie.tooltip_text

local active = setmetatable({}, { __mode = "k" })
local installed
local collect_world
local tracker_line
local tracker_hooked
local MAX_LINES = 100
local world_entity_types = { m = "Npc", i = "Item", o = "Object" }

local function clear_active(tooltip) active[tooltip] = nil end

local function owner_of(tooltip, visible)
    local ok, owner = pcall(function ()
        if visible then
            local shown = tooltip:IsShown()
            if runtime.is_secret_value(shown) or shown ~= true then return end
        end
        return tooltip:GetOwner()
    end)
    if ok and not runtime.is_secret_value(owner) then return owner end
end

questie.tooltip_current = function (tooltip)
    local state = active[tooltip]
    if not state or state.generation ~= tooltip.uaForeverGeneration
        or state.owner ~= owner_of(tooltip, true) then return false end
    if not state.line then return true end
    local ok, current = pcall(function ()
        local quest, owner_quest = state.line.Quest, state.owner.Quest
        if runtime.is_secret_value(quest) or runtime.is_secret_value(owner_quest) then return false end
        local quest_id = quest and quest.Id
        return not runtime.is_secret_value(quest_id) and quest_id == state.id
            and owner_quest == quest
    end)
    return ok and current == true
end

local function line_count(tooltip)
    local ok, count = pcall(function () return tooltip:NumLines() end)
    if ok and not runtime.is_secret_value(count) and type(count) == "number" then return count end
end

local function register_rows(tooltip, first, sources, filter, id, line, owner)
    local count = line_count(tooltip)
    local ok, name = pcall(function () return tooltip:GetName() end)
    name = ok and runtime.safe_string_or_nil(name) or nil
    if not owner or not count or not name or first > count or not next(sources)
        or not tooltips.begin_external_quest_tooltip then return end
    local state, original = nil, options.original_tooltip_held() == true
    for index = first, math.min(count, MAX_LINES) do
        local region = _G[name .. "TextLeft" .. index]
        local readable, localized = pcall(function () return region:GetText() end)
        localized = readable and runtime.safe_string_or_nil(localized) or nil
        if localized and (not filter or filter[localized]) then
            local claim = runtime.get(region)
            local cached = claim and claim.owner == "questie-tooltip"
                and claim.generation == tooltip.uaForeverGeneration
            if cached and localized == claim.source then
                localized = claim.translated
            end
            local english = text.original(localized, sources)
            if english and english ~= localized then
                if not state then
                    local key = "questie:" .. tostring(id or owner)
                    tooltips.begin_external_quest_tooltip(tooltip, key, filter == nil)
                    state = { owner = owner, generation = tooltip.uaForeverGeneration, id = id, line = line }
                    active[tooltip] = state
                end
                local applied = cached and claim.source == english and claim.translated == localized
                if not applied then
                    applied = runtime.apply(region, {
                        owner = "questie-tooltip", slot = "questie.tooltip:" .. index,
                        surface = tooltip, generation = state.generation,
                        instance = tooltip.uaForeverSessionKey, phase = "dynamic",
                        source = english, translated = localized, priority = runtime.PRIORITY.DOMAIN,
                        section = "addon", option = "translate_questie", adopt_visible = true,
                        record_runtime = false, verify_after_apply = false,
                        combat_text_only = runtime.combat_locked(), defer_if_protected = false,
                    })
                end
                if applied and (original or cached) then runtime.show_original(region, original) end
            end
        end
    end
    if state then
        hooks.region_script(tooltip, "OnTooltipCleared", clear_active)
        hooks.region_script(tooltip, "OnHide", clear_active)
    end
    return state ~= nil
end

local function track_tooltip(tooltip, l10n)
    local line = tracker_line
    local quest = line and line.Quest
    if runtime.is_secret_value(quest) then return end
    local id = quest and quest.Id
    local owner = owner_of(tooltip, true)
    if runtime.is_secret_value(id) or type(id) ~= "number" or not owner or runtime.is_secret_value(owner.Quest)
        or owner.Quest ~= quest or l10n:GetUILocale() ~= "ukUA"
        or not options.can_translate("translate_questie", "translate_string") then return end
    local sources = {}
    text.add_quest(sources, id, quest.name)
    text.add_labels(sources, l10n)
    if register_rows(tooltip, 1, sources, nil, id, line, owner) then
        layout.fit_current_tooltip(tooltip)
    end
end

questie.prepare_tooltip_rows = function (loader, l10n)
    if installed then return end
    local tracker = loader:ImportModule("TrackerQuestTooltip")
    local link = loader:ImportModule("QuestieLink")
    local quest_tooltips = loader:ImportModule("QuestieTooltips")
    local lib = loader:ImportModule("QuestieLib")
    local function enabled()
        return l10n:GetUILocale() == "ukUA" and options.can_translate("translate_questie", "translate_string")
    end
    if tracker and type(tracker.Show) == "function" then
        local show = tracker.Show
        tracker.Show = profile("questie-tooltip.tracker-show", function (line)
            tracker_line = line
            show(line)
            local tooltip = _G.QuestieTrackerQuestTooltip
            if tooltip and tracker_hooked ~= tooltip
                and hooks.region(tooltip, "Show", function (self) track_tooltip(self, l10n) end) then
                tracker_hooked = tooltip
                track_tooltip(tooltip, l10n)
            end
        end)
    end
    if link and type(link.CreateQuestTooltip) == "function" then
        hooks.region(link, "CreateQuestTooltip", function (_, hyperlink, tooltip)
            hyperlink = runtime.safe_string_or_nil(hyperlink)
            local id = hyperlink and tonumber(hyperlink:match("questie:(%d+):"))
            if not id or tooltip ~= _G.ItemRefTooltip or not enabled() then return end
            local sources = {}
            text.add_quest(sources, id, nil, nil, true)
            text.add_labels(sources, l10n)
            if register_rows(tooltip, 1, sources, nil, id, nil, owner_of(tooltip)) then
                layout.fit_current_tooltip(tooltip)
            end
        end)
    end

    local handler = quest_tooltips and quest_tooltips.private
    if handler and type(quest_tooltips.GetTooltip) == "function" and lib
        and type(lib.GetColoredQuestName) == "function" then
        hooks.region(lib, "GetColoredQuestName", function (_, id)
            if collect_world and not runtime.is_secret_value(id) and type(id) == "number" then
                collect_world.ids[id] = true
            end
        end)
        local get = quest_tooltips.GetTooltip
        quest_tooltips.GetTooltip = profile("questie-tooltip.collect", function (key, ...)
            local rows = get(key, ...)
            if collect_world and not runtime.is_secret_value(rows) and type(rows) == "table" then
                local value = runtime.safe_string_or_nil(key)
                local kind, id
                if value then kind, id = value:match("^([mio])_(%d+)$") end
                if kind then text.add_entity(collect_world.sources, world_entity_types[kind], tonumber(id)) end
                for _, row in ipairs(rows) do
                    local value = runtime.safe_string_or_nil(row)
                    if value then collect_world.rows[value] = true end
                end
            end
            return rows
        end)
        for _, method in ipairs({ "AddUnitDataToTooltip", "AddItemDataToTooltip", "AddObjectDataToTooltip" }) do
            local append = handler[method]
            if type(append) == "function" then
                local object = method == "AddObjectDataToTooltip"
                handler[method] = profile("questie-tooltip." .. method, function (first, ...)
                    local tooltip = object and _G.GameTooltip or first
                    if not tooltip or not enabled() then return append(first, ...) end
                    if runtime.is_secret_value(tooltip) then return append(first, ...) end
                    local owner, count = owner_of(tooltip), line_count(tooltip)
                    if not owner or not count then return append(first, ...) end
                    local previous = collect_world
                    local captured = { ids = {}, rows = {}, sources = {} }
                    collect_world = captured
                    local ok, failure = pcall(append, first, ...)
                    collect_world = previous
                    if not ok then error(failure, 0) end
                    if not next(captured.rows) or owner_of(tooltip) ~= owner then return end
                    local sources = captured.sources
                    for id in pairs(captured.ids) do text.add_quest(sources, id) end
                    text.add_labels(sources, l10n)
                    register_rows(tooltip, count + 1, sources, captured.rows, nil, nil, owner)
                end)
            end
        end
    end
    installed = true
end
