local _, addon_table = ...
local questie = addon_table.use("questie")
local options = addon_table.use("options")
local entries = addon_table.use("entries")
local runtime = addon_table.use("translation_runtime")
local assets = addon_table.use("assets")
local utils = addon_table.use("utils")
local profiler = addon_table.use("performance_profile")
local profile = profiler.wrap or function (_, callback) return callback end

local installed
local native_set_font = setmetatable({}, { __mode = "k" })
local objective_cache = setmetatable({}, { __mode = "k" })

local function readable(value)
    return type(value) == "string" and not runtime.is_secret_value(value) and value ~= ""
end

local function quest_entry(id)
    local faction = addon_table.quest_faction
    if not faction or type(id) ~= "number" or runtime.is_secret_value(id) then return end
    return faction[id] or addon_table.quest_both[id]
end

local function title_text(line)
    if line.clickMode ~= "quest" or not options.section_enabled("quest_names") then return end
    local quest = line.target
    local source, name = line.text, quest and quest.name
    if not readable(source) or not readable(name) then return end
    local entry = quest_entry(quest.Id)
    if not entry or not readable(entry[1]) or entry[1] == name
        or not utils.same_english_name(entry.en, name) then return end

    -- Keep the outer difficulty color, level tag, quest ID, and state suffix.
    local color = source:match("^|c%x%x%x%x%x%x%x%x") or ""
    local start = #color + 1
    if source:sub(start, start + #name - 1) ~= name then
        local level = source:sub(start):match("^%b[] ")
        if not level then return end
        start = start + #level
        if source:sub(start, start + #name - 1) ~= name then return end
    end
    return source:sub(1, start - 1) .. entry[1] .. source:sub(start + #name)
end

local function header_text(line)
    local source = line.text
    if not readable(source) or line.key ~= source or not options.section_enabled("zone_names") then return end
    local translated = addon_table.zone[source]
    if readable(translated) and translated ~= source then return utils.cap(translated) end
end

local function copy_line(line, translated)
    if not translated then return line end
    local result = {}
    for key, value in pairs(line) do result[key] = value end
    result.text = translated
    if readable(line.collapsedText) and line.collapsedText:sub(1, #line.text) == line.text then
        result.collapsedText = translated .. line.collapsedText:sub(#line.text + 1)
    end
    return result
end

local function translate_objective(objective, source)
    if not addon_table.quest_faction or not readable(source)
        or not options.section_enabled("quest_text") then return source end
    local id = objective.questId
    if type(id) ~= "number" or runtime.is_secret_value(id) then return source end
    local cached = objective_cache[objective]
    if cached and cached.id == id and cached.source == source then return cached.text end

    local entry = quest_entry(id)
    local english_objective = entry and entry.source and entry.source[3]
    local translated = entries.translate_quest_objective_task(source, id, english_objective)
    objective_cache[objective] = { id = id, source = source, text = translated }
    return translated
end

local function attach_font(label, set_font)
    if not label or runtime.is_secret_value(label) or native_set_font[label] ~= nil then return end
    local ok, original = pcall(function ()
        local native = label.SetFont
        if type(native) ~= "function" then return end
        label.SetFont = set_font
        return native
    end)
    native_set_font[label] = ok and original or false
end

questie.prepare_tracker = function ()
    if installed or not options.can_translate("translate_questie", "translate_string")
        or not questie.available() then return end
    local loader = _G.QuestieLoader
    if not loader or type(loader.ImportModule) ~= "function" then return end
    local data = loader:ImportModule("TrackerData")
    local builder = loader:ImportModule("LineBuilder")
    local pool = loader:ImportModule("TrackerLinePool")
    local header = loader:ImportModule("TrackerHeaderFrame")
    local l10n = loader:ImportModule("l10n")
    local add_title, add_header = builder.AddTitle, builder.AddHeader
    local objective_text = data.GetObjectiveText
    local next_line, initialize_header = pool.GetNextLine, header.Initialize
    if type(add_title) ~= "function" or type(add_header) ~= "function"
        or type(objective_text) ~= "function" or type(next_line) ~= "function"
        or type(initialize_header) ~= "function" or type(l10n.GetUILocale) ~= "function" then return end

    local function ukrainian()
        return l10n:GetUILocale() == "ukUA"
    end

    builder.AddTitle = profile("questie-tracker.title", function (line, ...)
        local translated = ukrainian() and title_text(line)
        return add_title(copy_line(line, translated), ...)
    end)
    builder.AddHeader = profile("questie-tracker.zone", function (line, ...)
        local translated = ukrainian() and header_text(line)
        return add_header(copy_line(line, translated), ...)
    end)
    data.GetObjectiveText = profile("questie-tracker.objective", function (objective, ...)
        local rendered = objective_text(objective, ...)
        local source = objective.Description
        if not ukrainian() or not readable(source) or not readable(rendered)
            or rendered:sub(-#source) ~= source then return rendered end
        local translated = translate_objective(objective, source)
        if translated == source then return rendered end
        return rendered:sub(1, #rendered - #source) .. translated
    end)

    -- Use the Ukrainian face before Questie measures its own
    -- FontStrings. Preserve the configured font size and outline.
    local set_font = profile("questie-tracker.font", function (label, path, ...)
        if readable(path) and path ~= assets.font_frizqt and ukrainian()
            and not runtime.combat_locked() and runtime.can_write_text(label) then
            path = assets.font_frizqt
        end
        return native_set_font[label](label, path, ...)
    end)
    pool.GetNextLine = profile("questie-tracker.line", function (...)
        local line = next_line(...)
        if line then attach_font(line.label, set_font) end
        return line
    end)
    header.Initialize = profile("questie-tracker.header", function (...)
        local frame = initialize_header(...)
        if frame and frame.trackedQuests then attach_font(frame.trackedQuests.label, set_font) end
        return frame
    end)
    local frame = header.headerFrame
    if frame and frame.trackedQuests then attach_font(frame.trackedQuests.label, set_font) end
    installed = true
end
