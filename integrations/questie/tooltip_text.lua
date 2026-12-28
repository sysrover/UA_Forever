local _, addon_table = ...
local questie = addon_table.use("questie")
local runtime = addon_table.use("translation_runtime")
local translation = addon_table.use("translation")
local text = {}
questie.tooltip_text = text

local safe_string = runtime.safe_string_or_nil

local suffixes = {
    RAID = "R", RAID_10 = "R", RAID_25 = "R", DUNGEON = "D", HEROIC = "H",
    SCENARIO = "S", ACCOUNT = "A", CELESTIAL = "C", WORLD_EVENT = "W",
}

text.install_quest_type_suffix = function (lib, quest_db, wrap)
    local get_suffix = lib and lib.GetQuestTypeSuffix
    local tag_ids = quest_db and quest_db.questTagIds
    if type(get_suffix) ~= "function" or type(tag_ids) ~= "table"
        or type(quest_db.GetQuestTagInfo) ~= "function" then return end
    local by_id = {}
    for kind, suffix in pairs(suffixes) do
        local id = tag_ids[kind]
        if id then by_id[id] = suffix end
    end
    lib.GetQuestTypeSuffix = wrap("questie-tooltip.type-suffix", function (self, quest_id)
        local suffix = get_suffix(self, quest_id)
        if runtime.is_secret_value(suffix) or type(suffix) ~= "string"
            or #suffix ~= 1 or suffix:byte() < 128 then return suffix end
        -- Questie truncates unlisted locales to one byte, including ukUA.
        local id, name = quest_db.GetQuestTagInfo(quest_id)
        if runtime.is_secret_value(id) then return "" end
        name = safe_string(name)
        return by_id[id] or (name and name:match("^[\194-\244][\128-\191]+")) or ""
    end)
end

local function add(pairs, localized, original)
    localized, original = safe_string(localized), safe_string(original)
    if not localized or not original or localized == original then return end
    local previous = pairs[localized]
    if previous == nil then
        pairs[localized] = original
    elseif previous ~= original then
        pairs[localized] = false
    end
end

local function add_list(pairs, localized, original)
    if runtime.is_secret_value(localized) or type(localized) ~= "table"
        or runtime.is_secret_value(original) or type(original) ~= "table"
        or #localized ~= #original then return end
    for index, value in ipairs(localized) do add(pairs, value, original[index]) end
end

text.add_quest = function (sources, id, displayed_name, displayed_description, include_givers)
    if runtime.is_secret_value(id) or type(id) ~= "number" then return end
    local faction, both = addon_table.quest_faction, addon_table.quest_both
    local entry = faction and faction[id] or both and both[id]
    local provider = _G.LibQuestieDB and _G.LibQuestieDB.Quest
    local get, raw = provider and provider.Get, provider and provider.GetRaw
    local objective_source = questie.get_original_objectives and questie.get_original_objectives(id)
    local provider_objectives = type(get) == "function" and get(id, "objectivesText")
    local original_name = translation.original and translation.original["C_QuestLog.GetTitleForQuestID"]
    local english
    if type(original_name) == "function" and type(_G.GetLocale) == "function"
        and _G.GetLocale() == "enUS" then
        local ok, value = pcall(original_name, id)
        if ok then english = safe_string(value) end
    end
    english = english or (entry and entry.en)
        or (type(raw) == "function" and raw(id, "name"))
    local variant = addon_table.questie_quest_names_uk and addon_table.questie_quest_names_uk[id]
    local variant_name = variant and variant.uk
    displayed_name = safe_string(displayed_name)
    add(sources, displayed_name, displayed_name and displayed_name == variant_name and variant.en or english)
    if entry then
        add(sources, entry[1], english)
        local provider_has_entry = objective_source and not runtime.is_secret_value(provider_objectives)
            and type(provider_objectives) == "table" and safe_string(provider_objectives[1]) == entry[3]
        if not provider_has_entry then add(sources, entry[3], entry.source and entry.source[3]) end
        for original, localized in pairs(entry.tasks or {}) do add(sources, localized, original) end
    end
    if type(get) ~= "function" or type(raw) ~= "function" then return end
    local provider_name = safe_string(get(id, "name"))
    add(sources, provider_name, provider_name and provider_name == variant_name and variant.en or english)
    if not objective_source then
        objective_source = raw(id, "objectivesText")
        add_list(sources, displayed_description, objective_source)
    end
    add_list(sources, provider_objectives, objective_source)
    if not include_givers then return end
    for _, field in ipairs({ "startedBy", "finishedBy" }) do
        local groups = get(id, field)
        if not runtime.is_secret_value(groups) and type(groups) == "table" then
            for index, kind in ipairs({ "Npc", "Object", "Item" }) do
                local ids = groups[index]
                if not runtime.is_secret_value(ids) and type(ids) == "table" then
                    for _, entity_id in ipairs(ids) do text.add_entity(sources, kind, entity_id) end
                end
            end
        end
    end
end

text.add_entity = function (pairs, kind, id)
    local provider = _G.LibQuestieDB and _G.LibQuestieDB[kind]
    if runtime.is_secret_value(id) or type(id) ~= "number" or not provider
        or type(provider.Get) ~= "function" or type(provider.GetRaw) ~= "function" then return end
    add(pairs, provider.Get(id, "name"), provider.GetRaw(id, "name"))
end

local labels = {
    "Active", "Available", "Complete", "Failed", "Event", "Repeatable", "Daily", "Weekly",
    "Monthly", "Account", "Daily Account", "Weekly Account", "Daily PvP", "PvP", "Daily Heroic",
    "Daily Celestial", "Raid", "Rune", "Nearby", "Instance", "Breadcrumb Quests", "Next in chain",
    "Dungeon", "Heroic", "Legendary", "Escort", "Scenario", "Group", "Not on quest",
    "Shift-click to hide", "Quest Complete!", "Left Click", "Right Click", "Share Quest",
    "Quest can't be shared", "You are on this quest", "You have completed this quest",
    "You have not done this quest", "This quest is repeatable",
    "This quest is an automatic completion quest and does not contain an objective.",
}

local label_sources = setmetatable({}, { __mode = "k" })
text.add_labels = function (sources, l10n)
    local cached = label_sources[l10n]
    if not cached then
        cached = {}
        local native_ui = addon_table.forever_ui or {}
        for _, original in ipairs(labels) do
            add(cached, l10n(original), original)
            add(cached, native_ui[original], original)
        end
        label_sources[l10n] = cached
    end
    for localized, original in pairs(cached) do
        if original then add(sources, localized, original) end
    end
end

local function word_byte(byte)
    return byte and (byte >= 128 or byte >= 48 and byte <= 57
        or byte >= 65 and byte <= 90 or byte >= 97 and byte <= 122)
end

local function translate_segment(value, sources)
    local parts, from = {}, 1
    while from <= #value do
        local first, last, replacement
        for localized, original in pairs(sources) do
            if original then
                local at, finish = value:find(localized, from, true)
                while at do
                    if (at == 1 or not word_byte(value:byte(at - 1)))
                        and not word_byte(value:byte(finish + 1)) then
                        if not first or at < first or at == first and finish > last then
                            first, last, replacement = at, finish, original
                        end
                        break
                    end
                    at, finish = value:find(localized, at + 1, true)
                end
            end
        end
        if not first then break end
        parts[#parts + 1] = value:sub(from, first - 1)
        parts[#parts + 1] = replacement
        from = last + 1
    end
    if from == 1 then return value end
    parts[#parts + 1] = value:sub(from)
    return table.concat(parts)
end

text.original = function (value, sources)
    value = safe_string(value)
    if not value or not next(sources) then return value end
    -- Keep counters, markup payloads and colorized party member names intact.
    local body, player = value:match("^(.-)( %(|c%x%x%x%x%x%x%x%x.+)$")
    body, player = body or value, player or ""
    local parts, from = {}, 1
    while from <= #body do
        local at = body:find("|", from, true)
        parts[#parts + 1] = translate_segment(body:sub(from, at and at - 1), sources)
        if not at then break end
        local token = body:sub(at, at + 1)
        local finish = at + 1
        if token == "|c" then
            finish = at + 9
            if body:sub(at + 2, at + 2) == "n" then finish = body:find(":", at + 3, true) or finish end
        elseif token == "|T" or token == "|A" then
            local close = body:find(token:lower(), at + 2, true)
            if close then finish = close + 1 end
        elseif token == "|H" then
            local close = body:find("|h", at + 2, true)
            if close then finish = close + 1 end
        end
        parts[#parts + 1] = body:sub(at, finish)
        from = finish + 1
    end
    return table.concat(parts) .. player
end
