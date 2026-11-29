local _, addon_table = ...
local questie = addon_table.use("questie")
local options = addon_table.use("options")
local entries = addon_table.use("entries")
local runtime = addon_table.use("translation_runtime")
local profile = addon_table.use("performance_profile").wrap

local installed
local COLOR = "|c%x%x%x%x%x%x%x%x"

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
    if translated ~= objective then return prefix .. color .. translated .. suffix end
end

local function current_map_tooltip(tooltip)
    local icon = tooltip._owner
    if runtime.is_secret_value(icon) or not icon or not tooltip._showData
        or icon.data ~= tooltip._showData or type(tooltip._Rebuild) ~= "function"
        or type(tooltip.questOrder) ~= "table" then return false end
    local ok, owner = pcall(function () return tooltip:GetOwner() end)
    return ok and not runtime.is_secret_value(owner) and owner == (tooltip._showOwner or icon)
end

questie.prepare_map_tooltip = function ()
    if installed or not options.can_translate("translate_questie", "translate_string")
        or not questie.available() then return end
    local loader = _G.QuestieLoader
    if not loader or type(loader.ImportModule) ~= "function" then return end
    local l10n = loader:ImportModule("l10n")
    local tooltip_layout = loader:ImportModule("TooltipLayout")
    local render = tooltip_layout.Render
    if type(render) ~= "function" or type(l10n.GetUILocale) ~= "function" then return end

    tooltip_layout.Render = profile("questie-map-tooltip.render", function (self, tooltip, rows, ...)
        if l10n:GetUILocale() == "ukUA"
            and options.can_translate("translate_questie", "translate_string")
            and current_map_tooltip(tooltip) then
            local owners
            if addon_table.quest_faction and options.section_enabled("quest_text")
                and not options.original_tooltip_held() and next(tooltip.questOrder) then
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
                    rows:AddLine(hint, args[4], args[5], args[6])
                    hint = nil
                end
            end
        end
        return render(self, tooltip, rows, ...)
    end)
    installed = true
end
