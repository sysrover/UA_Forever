local _, addon_table = ...
local questie = addon_table.use("questie")
local options = addon_table.use("options")
local entries = addon_table.use("entries")
local runtime = addon_table.use("translation_runtime")
local text = questie.tooltip_text
local profile = addon_table.use("performance_profile").wrap

local installed
local COLOR = "|c%x%x%x%x%x%x%x%x"
local map_modes = setmetatable({}, { __mode = "k" })

local function objective_owners(quest_order)
    local owners = {}
    for quest_id, objectives in pairs(quest_order) do
        for _, names_by_line in ipairs(objectives) do
            for source in pairs(names_by_line) do
                if not runtime.is_secret_value(source) then
                    local previous = owners[source]
                    if previous ~= false then
                        if previous and previous ~= quest_id then
                            owners[source] = false
                        else
                            owners[source] = quest_id
                        end
                    end
                end
            end
        end
    end
    return owners
end

local function translate_objective(text, owners)
    if type(text) ~= "string" or runtime.is_secret_value(text) then return end
    -- Questie inserts an indent texture and an outer color before the collected row.
    local prefix, source = text:match("^(|T[^|]+|t" .. COLOR .. ")(.+)$")
    local quest_id = source and owners[source]
    if not quest_id then return end

    local color = source:match("^" .. COLOR) or ""
    local body = source:sub(#color + 1)
    -- Party progress adds a colored player name after the objective.
    local objective, suffix = body:match("^(.-)( %(" .. COLOR .. ".+)$")
    if not objective then objective, suffix = body:match("^(.-)(|r)$") end
    objective, suffix = objective or body, suffix or ""
    if objective == "" then return end

    local quest = addon_table.quest_faction[quest_id] or addon_table.quest_both[quest_id]
    local english_objective = quest and quest.source and quest.source[3]
    local translated = entries.translate_quest_objective_task(objective, quest_id, english_objective)
    if translated and translated ~= objective then return prefix .. color .. translated .. suffix end
end

local function current_map_tooltip(tooltip)
    local ok, owner, icon, data, expected = pcall(function ()
        local icon, data = tooltip._owner, tooltip._showData
        if runtime.is_secret_value(icon) or runtime.is_secret_value(data) or not icon or not data
            or runtime.is_secret_value(icon.data) or icon.data ~= data
            or type(tooltip._Rebuild) ~= "function" or type(tooltip.questOrder) ~= "table" then return end
        local expected = tooltip._showOwner
        if runtime.is_secret_value(expected) then return end
        return tooltip:GetOwner(), icon, data, expected or icon
    end)
    if ok and icon and not runtime.is_secret_value(owner) and not runtime.is_secret_value(expected)
        and (owner == expected or owner == icon) then return owner, icon, data end
end

local function original_map_rows(tooltip, rows, l10n, query)
    local sources, seen = {}, {}
    local function add(id, description)
        if runtime.is_secret_value(id) or type(id) ~= "number" or id <= 0 or seen[id] then return end
        seen[id] = true
        text.add_quest(sources, id, nil, description, true)
        return true
    end
    local function add_chain(id)
        if type(query) ~= "function" then return end
        for _ = 1, #rows do
            local next_id = query(id, "nextQuestInChain")
            if next_id == 0 then next_id = query(id, "breadcrumbForQuestId") end
            if not add(next_id) then break end
            id = next_id
        end
    end
    local profile_options = _G.Questie and _G.Questie.db and _G.Questie.db.profile or {}
    for id in pairs(tooltip.questOrder) do
        if add(id) and profile_options.enableTooltipsNextInChain
            and profile_options.enableTooltipsNextInChainOnActiveQuests then add_chain(id) end
    end
    for _, quests in pairs(tooltip.npcAndObjectOrder or {}) do
        for _, quest in pairs(quests) do
            local id = quest.questId
            if add(id, quest.subData) and type(query) == "function" then
                if profile_options.enableTooltipsBreadcrumbQuests then
                    local breadcrumbs = query(id, "breadcrumbs")
                    if not runtime.is_secret_value(breadcrumbs) and type(breadcrumbs) == "table" then
                        for _, previous in ipairs(breadcrumbs) do add(previous) end
                    end
                end
                if profile_options.enableTooltipsNextInChain then add_chain(id) end
            end
        end
    end
    text.add_labels(sources, l10n)
    for _, row in ipairs(rows) do
        if row.kind == "doubleLine" then
            row.leftText = text.original(row.leftText, sources) or row.leftText
            row.rightText = text.original(row.rightText, sources) or row.rightText
        else
            row.text = text.original(row.text, sources) or row.text
        end
    end
end

questie.refresh_map_tooltips = function ()
    if not _G.C_Timer or type(_G.C_Timer.After) ~= "function" then return end
    local original = options.original_tooltip_held() == true
    for tooltip, state in pairs(map_modes) do
        if state.original ~= original and not state.pending and not runtime.combat_locked() then
            state.pending = true
            -- Questie already redraws most map tooltips on Shift. Only retry
            -- when that handler did not repaint this same hovered pin.
            _G.C_Timer.After(0, profile("questie-map-tooltip.refresh", function ()
                state.pending = nil
                if map_modes[tooltip] ~= state or runtime.combat_locked() then return end
                local owner, icon, data = current_map_tooltip(tooltip)
                if owner ~= state.owner or icon ~= state.icon or data ~= state.data
                    or tooltip._Rebuild ~= state.rebuild
                    or state.original == (options.original_tooltip_held() == true) then return end
                local ok, shown = pcall(tooltip.IsShown, tooltip)
                if not ok or runtime.is_secret_value(shown) or shown ~= true
                    or not runtime.can_write_text(tooltip) then return end
                tooltip:ClearLines()
                tooltip:_Rebuild()
                tooltip:Show()
            end))
        end
    end
end

questie.prepare_map_tooltip = function ()
    if installed or not options.can_translate("translate_questie", "translate_string")
        or not questie.available() then return end
    local loader = _G.QuestieLoader
    if not loader or type(loader.ImportModule) ~= "function" then return end
    local l10n = loader:ImportModule("l10n")
    local tooltip_layout = loader:ImportModule("TooltipLayout")
    local quest_db = loader:ImportModule("QuestieDB")
    local lib = loader:ImportModule("QuestieLib")
    local render = tooltip_layout and tooltip_layout.Render
    if type(render) ~= "function" or not l10n or type(l10n.GetUILocale) ~= "function" then return end
    text.install_quest_type_suffix(lib, quest_db, profile)
    questie.prepare_tooltip_rows(loader, l10n)

    tooltip_layout.Render = profile("questie-map-tooltip.render", function (self, tooltip, rows, ...)
        local owner, icon, data = current_map_tooltip(tooltip)
        if owner and l10n:GetUILocale() == "ukUA"
            and options.can_translate("translate_questie", "translate_string") then
            local original = options.original_tooltip_held() == true
            map_modes[tooltip] = { owner = owner, icon = icon, data = data,
                rebuild = tooltip._Rebuild, original = original }
            local owners
            if original then
                original_map_rows(tooltip, rows, l10n, quest_db and quest_db.QueryQuestSingle)
            elseif addon_table.quest_faction and options.section_enabled("quest_text")
                and next(tooltip.questOrder) then
                owners = objective_owners(tooltip.questOrder)
            end
            local hint
            if not runtime.combat_locked() then
                hint = l10n("(") .. l10n("Hold Shift") .. l10n(")")
            end
            for _, row in ipairs(rows) do
                if row.kind == "line" and owners then
                    row.text = translate_objective(row.text, owners) or row.text
                elseif row.kind == "doubleLine" and hint and not runtime.is_secret_value(row.rightText)
                    and row.rightText == hint then
                    -- Give the full hint a native single-column row and size once in Questie.
                    local args = row.args
                    row.kind, row.text = "line", row.leftText
                    row.args = { n = 3, args[1], args[2], args[3] }
                    rows:AddLine(original and "(Hold Shift)" or hint, args[4], args[5], args[6])
                    hint = nil
                end
            end
        else
            map_modes[tooltip] = nil
        end
        return render(self, tooltip, rows, ...)
    end)
    installed = true
end
