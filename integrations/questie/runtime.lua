local _, addon_table = ...
local questie = addon_table.use("questie")
local options = addon_table.use("options")

local function translate_existing(_, source)
    if source:find("%", 1, true) then return end
    local text = addon_table.forever_ui[source] or addon_table.zone[source]
    if type(text) == "string" and text ~= "" and not text:find("%", 1, true) then return text end
end

local function quest_lookup()
    local names_enabled = options.section_enabled("quest_names")
    local text_enabled = options.section_enabled("quest_text")
    if not names_enabled and not text_enabled then return end

    local quests = _G.LibQuestieDB and _G.LibQuestieDB.Quest
    local get = quests and quests.Get
    local rows = {}
    local function collect(entries)
        for id, entry in pairs(entries or {}) do
            local name = names_enabled and entry[1] or nil
            local objective
            local source = text_enabled and entry.source and entry.source[3]
            local text = entry[3]
            -- Questie uses an ordered array of objective lines. Only replace
            -- a single line if the catalog records the same English original.
            if source and type(text) == "string" and not text:find("[{$]")
                and type(get) == "function" then
                local lines = get(id, "objectivesText")
                if type(lines) == "table" and #lines == 1 and lines[1] == source then
                    objective = { text }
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
    return addons ~= nil and type(addons.GetAddOnMetadata) == "function"
        and addons.GetAddOnMetadata("Questie", "X-QuestieDB-Contract") == "5"
end

questie.prepare = function ()
    if _G.QUESTIE_LOCALES_OVERRIDE or not options.can_translate("translate_questie", "translate_string")
        or not questie.available() then return end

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
end
