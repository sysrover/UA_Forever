local _, addon_table = ...
local questie = addon_table.use("questie")
local options = addon_table.use("options")
local runtime = addon_table.use("translation_runtime")
local entries = addon_table.use("entries")
local quest_names_uk = addon_table.questie_quest_names_uk
local unregistered_ui = addon_table.questie_unregistered_ui_uk
local localized_trace
local objective_sources = {}

questie.get_original_objectives = function (id)
    return objective_sources[id]
end

local function translate_existing(_, source)
    if unregistered_ui[source] then return unregistered_ui[source] end
    if source:find("%", 1, true) then return end
    local text = addon_table.forever_ui[source] or addon_table.zone[source]
    if type(text) == "string" and text ~= "" and not text:find("%", 1, true) then return text end
end

local function objective_text(entry, id, english)
    local variants = entry.source_variants and entry.source_variants[3]
    if variants and variants[english] then return variants[english] end
    local source = entry.source and entry.source[3]
    local template = entry[3]
    if type(template) ~= "string" or english == "This quest is no longer available within the game." then return end
    local exact = not source or source:gsub("%s+", " ") == english:gsub("%s+", " ")
    if exact and not template:find("[{$]") then return template end
    if addon_table.quest_faction and (exact or source:find("%$%d+oa") and template:find("%$%d+oa")) then
        local resolved = entries.get_entry("quest", id, 3, english)
        return resolved and resolved[3]
    end
end

local function structure(text)
    local counts = {}
    for count in text:gmatch("%d+") do counts[#counts + 1] = count end
    table.sort(counts)
    local _, breaks = text:gsub("\n%s*\n", "")
    return table.concat(counts, ","), breaks
end

local function legacy_objective_matches(db, get, id, title, english, translated)
    -- Older catalog rows can lack their English objective. Reuse their
    -- translation only against the matching quest's base text and structure.
    local actual_title = runtime.safe_string_or_nil(get(id, "name"))
    if not title or not actual_title or title:find("<[A-Z]+>") or title:match("^REUSE")
        or title:gsub("%s+", " "):lower() ~= actual_title:gsub("%s+", " "):lower()
        or not db.Corrections or not db.Corrections.OWNER or type(db.GetProvenance) ~= "function"
        or db.GetProvenance("Quest", id, "objectivesText") ~= db.Corrections.OWNER then return false end
    local english_counts, english_breaks = structure(english)
    local translated_counts, translated_breaks = structure(translated)
    return english_counts == translated_counts and english_breaks == translated_breaks
end

local function quest_lookup()
    objective_sources = {}
    local names_enabled = options.section_enabled("quest_names")
    local text_enabled = options.section_enabled("quest_text")
    if not names_enabled and not text_enabled then return end

    local db = _G.LibQuestieDB
    local quests = db and db.Quest
    local get = quests and quests.Get
    local raw = quests and (quests.GetRaw or get)
    local rows = {}
    local function collect(entries)
        for id, entry in pairs(entries or {}) do
            local name = names_enabled and entry[1] or nil
            local variant = name and quest_names_uk[id]
            if variant and type(raw) == "function" and raw(id, "name") == variant.en then
                name = variant.uk
            end
            local objective
            local source = entry.source and entry.source[3]
            local variants = entry.source_variants and entry.source_variants[3]
            -- Get includes the provider's faction and class corrections.
            if text_enabled and (entry[3] or variants) and type(get) == "function" then
                local lines = get(id, "objectivesText")
                local public_lines = not runtime.is_secret_value(lines) and type(lines) == "table"
                if public_lines then
                    for _, line in ipairs(lines) do
                        if runtime.is_secret_value(line) or type(line) ~= "string" then
                            public_lines = false
                            break
                        end
                    end
                end
                if public_lines and #lines > 0 then
                    local english = runtime.safe_string_or_nil(table.concat(lines, "\n"))
                    local translated = english and objective_text(entry, id, english)
                    if type(translated) == "string" and translated ~= "" and not translated:find("[{$]")
                        and (source or variants and variants[english]
                            or legacy_objective_matches(db, get, id, entry.en, english, translated)) then
                        objective = { translated }
                        objective_sources[id] = { english }
                    end
                end
            end
            if name or objective then rows[id] = { name, objective } end
        end
    end

    local alliance = _G.UnitFactionGroup("player") == "Alliance"
    collect(addon_table.quest_both)
    collect(addon_table.quest_faction or (alliance and addon_table.quest_alliance or addon_table.quest_horde))
    return rows
end

local function item_lookup()
    if options.section_enabled("item_names") then return addon_table.client_item_names_uk.rows end
end

local function npc_lookup()
    if options.can_translate("translate_npc") then return addon_table.npc end
end

local function object_lookup()
    if not options.section_enabled("objects") then return end
    local rows = {}
    for id, entry in pairs(addon_table.object_ids) do rows[id] = entry[1] end
    return rows
end

questie.available = function ()
    local addons = _G.C_AddOns
    if not addons or type(addons.GetAddOnMetadata) ~= "function" then return false end
    local contract = addons.GetAddOnMetadata("Questie", "X-QuestieDB-Contract")
    return contract == "5" or contract == "6"
end

local function enabled()
    return options.can_translate("translate_questie", "translate_string") and questie.available()
end

questie.prepare_trace = function ()
    if not enabled() then return end
    local core = _G.QuestieTraceCore
    local l10n = core and core.l10n
    if type(l10n) ~= "table" or localized_trace == l10n
        or type(l10n.GetUILocale) ~= "function" or type(l10n.translations) ~= "table" then return end
    local locale = l10n.GetUILocale()
    if type(locale) ~= "string" then return end

    -- QuestieTrace has its own dictionary and resolves UI strings independently.
    local trace = addon_table.questie_trace_locale_uk
    for source, translated in pairs(trace.translations) do
        local entry = l10n.translations[source]
        if type(entry) == "table" then entry[locale] = translated end
    end
    localized_trace = l10n

    -- The XML OnLoad has already assigned the consent text and button labels.
    -- Write only those regions and leave the native buttons' behavior intact.
    local frame = _G.QuestieTraceConsentFrame
    if not frame then return end
    runtime.set_fallback_text(frame.Text, trace.translations[trace.consent])
    runtime.set_fallback_text(frame.AcceptButton, trace.yes)
    runtime.set_fallback_text(frame.DeclineButton, trace.no)

    -- The native OnShow sizes this dialog from its text. Repeat that sizing
    -- for an already visible dialog without reopening it.
    if not runtime.combat_locked() and runtime.can_write_text(frame) then
        pcall(function ()
            if frame:IsVisible() and type(frame.OnShow) == "function" then frame:OnShow() end
        end)
    end
end

local function register_missing_ui()
    local loader = _G.QuestieLoader
    if not loader or type(loader.ImportModule) ~= "function" then return end
    local l10n = loader:ImportModule("l10n")
    local translations = l10n and l10n.translations
    if type(translations) ~= "table" then return end
    for source, translated in pairs(unregistered_ui) do
        if not translations[source] then translations[source] = { enUS = true } end
        translations[source].ukUA = translated
    end
end

questie.prepare = function ()
    if not enabled() then return end
    local override = _G.QUESTIE_LOCALES_OVERRIDE
    if override then
        if override.translations == addon_table.questie_locale_uk then register_missing_ui() end
        return
    end

    -- Publish before Questie's login initializer snapshots its UI locale
    -- and forwards these lookups to the Forever database provider.
    _G.QUESTIE_LOCALES_OVERRIDE = {
        locale = "ukUA",
        localeName = addon_table.questie_locale_name,
        translations = setmetatable(addon_table.questie_locale_uk, { __index = translate_existing }),
        questLookup = quest_lookup,
        itemLookup = item_lookup,
        npcNameLookup = npc_lookup,
        objectLookup = object_lookup,
    }
    register_missing_ui()
end
