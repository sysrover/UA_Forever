local _, addon_table = ...

local dev_log = addon_table.use("dev_log")
local options = addon_table.use("options")
local client_db = addon_table.use("spell_client_db")
local item_db = addon_table.use("item_client_db")
local item_adapter = addon_table.use("tooltip_item_adapter")
local layout = addon_table.use("translation_layout")
local utils = addon_table.use("utils")
local catalog = assert(addon_table.forever_tooltip_ui,
    "UA Forever tooltip catalog is not loaded")
local renderer = addon_table.use("spell_template_renderer")
local adapter = addon_table.use("tooltip_spell_adapter")
local pet_actions = assert(addon_table.forever_surface_ui,
    "UA Forever surface UI catalog is not loaded").skills.pet_actions
local dependencies

adapter.configure = function (value)
    assert(type(value) == "table", "tooltip spell dependencies are required")
    dependencies = value
end

local function deps()
    return assert(dependencies, "tooltip spell adapter is not configured")
end

local SPELL_NAME = 13
local SPELL_PASSIVE = 33
local SPELL_DESCRIPTION = 34
local ITEM_NAME = 22
local ITEM_SPELL_USE = 44
local ITEM_SPELL_EQUIP = 45
local ITEM_SPELL_PROC = 46
local UNTYPED_LINE = 0

local function migrated_fragment(source, exact, patterns)
    if type(exact) == "table" and type(exact[source]) == "string" then
        return exact[source]
    end
    for _, rule in ipairs(patterns or {}) do
        if type(rule) == "table" and type(rule[1]) == "string"
            and type(rule[2]) == "string" then
            local values = { source:match(rule[1]) }
            if #values > 0 then
                local ok, translated = pcall(string.format, rule[2], unpack(values))
                if ok then return translated end
            end
        end
    end
end

local function migrated_line(spell_id, source, kind, tooltip, detail, fragments_only)
    if detail == nil and type(client_db.get_details) == "function" then
        detail = client_db.get_details(spell_id)
    end
    if not detail or type(source) ~= "string" then return nil end
    local exact = kind == "aura" and detail.aura_lines or detail.tooltip_lines
    local patterns = kind == "aura" and detail.aura_patterns or nil
    local translated = migrated_fragment(source, exact, patterns)
    if translated then return translated end
    if kind == "aura" and (source:find("[\r\n]") or source:find("|n", 1, true)) then
        local changed = false
        -- One native FontString can contain several independent benefits.
        -- Keep unknown fragments and every original line separator intact.
        local result = (source .. "|n"):gsub("(.-)|n", function (block)
            return block:gsub("[^\r\n]+", function (line)
                local fragment = migrated_fragment(line, exact, patterns)
                if fragment and fragment ~= line then
                    changed = true
                    return fragment
                end
                return line
            end) .. "|n"
        end):sub(1, -3)
        if changed then return result end
    end
    if fragments_only then return end
    -- $ token rows and legacy # capture templates are different schemas.
    -- A canonical translated description always takes precedence.
    local current = kind == "aura" and client_db.get_aura_description(spell_id)
        or kind == "spell" and client_db.get_description(spell_id)
    local template = detail[kind == "aura" and 3 or 2]
    if not current and type(template) == "string"
        and type(deps().make_text) == "function" then
        return deps().make_text(template, tooltip, source)
    end
end

adapter.translate_aura_fragment = function (spell_id, source, detail)
    return migrated_line(spell_id, source, "aura", nil, detail, true)
end

adapter.translate_crafting_requirements = function (source, spell_id)
    if type(source) ~= "string" then return nil end
    return catalog.translate_spell_requirements(source, function (body)
        if not options.can_translate("translate_item")
            or not options.translate_name("item") then return body end
        local names = {}
        for _, reagent in ipairs(spell_id and item_db.get_spell_reagents(spell_id) or {}) do
            local id = type(reagent) == "table" and reagent.itemID or nil
            local english = id and item_db.get_english_name(id)
            local translated = id and item_db.get_name(id)
            if english and translated then
                names[english] = translated
            end
        end
        local function translate_part(part, item_id)
            local before, name, after = part:match("^(%s*)(.-)(%s*)$")
            local bare, count = name:match("^(.-)(%s+%(%d+%))$")
            name = bare or name
            local translated = item_id and item_db.get_name(item_id)
                or names[name] or item_db.get_name_by_english(name)
            if not translated then return part end
            return before .. utils.cap(translated) .. (count or "") .. after
        end
        local function translate_plain(text)
            local translated = translate_part(text)
            if translated ~= text then return translated end
            return (text:gsub("[^,\r\n]+", translate_part))
        end
        -- Translate visible text only. Link payloads, colors, textures, line
        -- breaks and counts must survive byte-for-byte; never substitute item
        -- names inside a hyperlink target or another markup token.
        local parts, position = {}, 1
        while position <= #body do
            local first = body:find("|", position, true)
            if not first then
                parts[#parts + 1] = translate_plain(body:sub(position))
                break
            end
            parts[#parts + 1] = translate_plain(body:sub(position, first - 1))
            local rest = body:sub(first)
            local payload, visible = rest:match("^(|H.-|h)(.-)|h")
            local token
            if payload then
                local native_length = #payload + #visible + 2
                local item_id = tonumber(payload:match("^|Hitem:(%d+)"))
                if item_id then
                    local name = visible:match("^%[(.*)%]$")
                    visible = name and ("[" .. translate_part(name, item_id) .. "]")
                        or translate_part(visible, item_id)
                end
                token = payload .. visible .. "|h"
                position = first + native_length
            else
                token = rest:match("^|c%x%x%x%x%x%x%x%x")
                    or rest:match("^|T.-|t") or rest:match("^|A.-|a")
                    or rest:match("^|[rn|]")
                if not token then
                    -- Unknown or incomplete markup stays native.
                    parts[#parts + 1] = rest
                    break
                end
                position = first + #token
            end
            parts[#parts + 1] = token
        end
        return table.concat(parts)
    end)
end

local function translate_right_service(contract, tooltip, line_data,
    line_index, slot_prefix, adjust_layout)
    local source = contract.safe_string(line_data.rightText)
    if not source then return false end
    local region = contract.line_region(tooltip, "Right", line_index)
    if not region then return false end
    if source:find("|4", 1, true) then
        local visible = contract.tooltip_line(tooltip, "Right", line_index, true)
        source = contract.safe_string(visible) or source
    end
    local translated = catalog.format.spell_cooldown(source)
    local source_kind
    if not translated then translated, source_kind = contract.translate_static(source, region) end
    if not translated then return false end
    return contract.set_translation(
        tooltip, region, source, translated,
        slot_prefix .. line_index, nil, "spell-tooltip", source_kind,
        nil, adjust_layout
    )
end

local function owner_spellbook_item_info(tooltip)
    if not tooltip or type(tooltip.GetOwner) ~= "function" then return nil end
    local ok, owner = pcall(tooltip.GetOwner, tooltip)
    if not ok then return nil end
    for _ = 1, 8 do
        if not owner then break end
        local info_ok, info = pcall(function ()
            return owner.spellBookItemInfo
        end)
        if info_ok and type(info) == "table" then return info end
        if type(owner.GetParent) ~= "function" then break end
        local parent_ok, parent = pcall(owner.GetParent, owner)
        if not parent_ok or parent == owner then break end
        owner = parent
    end
end

local function processing_argument(tooltip, data, getter)
    local contract = deps()
    if contract.is_secret(data) or type(data) ~= "table" then return end
    local ok, argument, actual_getter = pcall(function ()
        local info = tooltip:GetProcessingTooltipInfo()
        if contract.is_secret(info) or type(info) ~= "table" then return end
        local name = contract.safe_string(info.getterName)
        if not name or getter and name ~= getter then return end
        local current_data, args = info.tooltipData, info.getterArgs
        if contract.is_secret(current_data) or current_data ~= data
            or contract.is_secret(args) or type(args) ~= "table" then return end
        return contract.safe_number(args[1]), name
    end)
    if ok and argument and argument > 0 then return argument, actual_getter end
end

local function public_spell_rows(data)
    local contract = deps()
    if contract.is_secret(data) or type(data) ~= "table" then return end
    local native_lines = data.lines
    if contract.is_secret(native_lines) or type(native_lines) ~= "table" then return end

    local lines, title = {}, nil
    for _, row in ipairs(native_lines) do
        if not contract.is_secret(row) and type(row) == "table" then
            local index = contract.safe_number(row.lineIndex)
            local kind = contract.safe_number(row.type)
            if index and kind then
                local left = contract.safe_string(row.leftText)
                local native_right = row.rightText
                local right = contract.safe_string(native_right)
                lines[#lines + 1] = {
                    type = kind, lineIndex = index, leftText = left, rightText = right,
                    hasRightText = contract.is_secret(native_right) or right ~= nil and right ~= "",
                }
                if index == 1 then
                    title = contract.normalized_text(left)
                end
            end
        end
    end
    return lines, title
end

local function matches_spell_title(id, title)
    return id and id > 0 and title
        and deps().normalized_text(client_db.get_english_name(id)) == title
end

local function rendered_spell_description(tooltip, lines, id)
    local contract = deps()
    local english = client_db.get_english_description(id)
    local ukrainian = client_db.get_description(id)
    if not english or not ukrainian then return end
    for index = #lines, 1, -1 do
        local row = lines[index]
        if row.lineIndex > 1 and row.leftText and not row.hasRightText
            and (row.type == SPELL_DESCRIPTION or row.type == UNTYPED_LINE) then
            local visible = contract.tooltip_line(tooltip, "Left", row.lineIndex, true)
            local translated = renderer.render(id, "spell", english, ukrainian, contract.safe_string(visible))
            if translated then return translated end
        end
    end
end

local function displayed_spell_by_title(tooltip, lines, title)
    local resolve = _G.C_Spell and _G.C_Spell.GetSpellIDForSpellIdentifier
    if type(resolve) ~= "function" then return end
    local ok, resolved = pcall(resolve, title)
    local id = ok and deps().safe_number(resolved) or nil
    if matches_spell_title(id, title) and rendered_spell_description(tooltip, lines, id) then return id end
end

local function displayed_pet_spell(tooltip, lines, title)
    local candidates = client_db.get_pet_spell_ids and client_db.get_pet_spell_ids(title)
    if not candidates then return displayed_spell_by_title(tooltip, lines, title) end
    local spell_id, name, description
    for _, id in ipairs(candidates) do
        local translated = rendered_spell_description(tooltip, lines, id)
        if translated then
            local translated_name = client_db.get_name(id)
            if spell_id and (name ~= translated_name or description ~= translated) then return end
            spell_id, name, description = spell_id or id, translated_name, translated
        end
    end
    return spell_id
end

adapter.get_macro_spell_data = function (tooltip, data)
    local action = processing_argument(tooltip, data, "GetAction")
    if not action then return end
    local lines, title = public_spell_rows(data)
    if not title or title == "" then return end
    local contract = deps()
    local id = contract.safe_number(data.spellID)
    if not matches_spell_title(id, title) then
        local ok, selected_id = pcall(function ()
            local kind, action_id, subtype = GetActionInfo(action)
            if contract.safe_string(kind) ~= "macro" or contract.is_secret(action_id)
                or contract.is_secret(subtype) then return end
            action_id = contract.safe_number(action_id)
            subtype = contract.safe_string(subtype)
            if subtype == "item" then return end
            if subtype == "spell" then
                -- This ID is a spell, not a macro index for GetMacroSpell.
                if matches_spell_title(action_id, title) then return action_id end
            elseif action_id and action_id > 0 and type(_G.GetMacroSpell) == "function" then
                local found, value = pcall(_G.GetMacroSpell, action_id)
                local spell_id = found and contract.safe_number(value)
                if matches_spell_title(spell_id, title) then return spell_id end
            end
            -- Explicit #showtooltip can describe a different spell from /cast.
            return displayed_spell_by_title(tooltip, lines, title)
        end)
        id = ok and selected_id or nil
    end
    if not id then return end

    -- Keep only public fields for a Shift refresh of these same native rows.
    return { spellID = id, lines = lines, uaForeverMacroSpell = true }
end

adapter.get_mount_spell_data = function (tooltip, data)
    local id = processing_argument(tooltip, data, "GetMountBySpellID")
    if not id then return end
    local lines, title = public_spell_rows(data)
    if not matches_spell_title(id, title) then return end
    return { spellID = id, lines = lines, uaForeverMountSpell = true }
end

adapter.get_action_spell_data = function (tooltip, data)
    local slot, getter = processing_argument(tooltip, data)
    local contract = deps()
    if contract.is_secret(data) or type(data) ~= "table" then return end
    local types = Enum and Enum.TooltipDataType
    local is_pet_action = getter == "GetPetAction" or types and types.PetAction
        and contract.safe_number(data.type) == types.PetAction
    if not is_pet_action and getter ~= "GetPossession" and getter ~= "GetAction" then return end
    local lines, title = public_spell_rows(data)
    if not title or title == "" or is_pet_action and pet_actions[title] then return end

    local id = contract.safe_number(data.spellID)
    if getter == "GetAction" and lines[1] and lines[1].type == SPELL_NAME
        and matches_spell_title(id or contract.safe_number(data.id), title) then return end
    if not matches_spell_title(id, title) and slot then
        local ok, resolved = pcall(function ()
            if getter == "GetPetAction" then return select(7, _G.GetPetActionInfo(slot)) end
            if getter == "GetPossession" then return select(2, _G.GetPossessInfo(slot)) end
            if getter == "GetAction" then
                local kind, spell_id = _G.GetActionInfo(slot)
                if contract.safe_string(kind) == "spell" then return spell_id end
            end
        end)
        id = ok and contract.safe_number(resolved) or nil
    end
    -- The getter takes a bar slot. Its numeric argument is never a spell ID.
    if not matches_spell_title(id, title) then
        id = (is_pet_action or getter == "GetPossession") and displayed_pet_spell(tooltip, lines, title)
        if not id then return end
    end
    return { spellID = id, lines = lines, uaForeverActionSpell = true }
end

adapter.resolve_structured_spell_id = function (tooltip, data)
    local contract = deps()
    if type(data) ~= "table" then return nil, false end
    if data.uaForeverMacroSpell == true or data.uaForeverMountSpell == true
        or data.uaForeverActionSpell == true then
        return contract.safe_number(data.spellID), false
    end

    local info = owner_spellbook_item_info(tooltip)
    if info then
        local expected_name
        if type(data.lines) == "table" then
            for _, line_data in ipairs(data.lines) do
                if type(line_data) == "table"
                    and contract.safe_number(line_data.type) == SPELL_NAME then
                    expected_name = contract.safe_string(line_data.leftText)
                    if expected_name then break end
                end
            end
        end
        local item_type = contract.safe_number(info.itemType)
        local pet_action_type = Enum and Enum.SpellBookItemType
            and Enum.SpellBookItemType.PetAction
        local native_name = expected_name or contract.safe_string(info.name)
        if item_type and pet_action_type and item_type == pet_action_type
            and native_name and pet_actions[native_name] then
            return nil, true
        end
        return client_db.resolve_spellbook_item_id(info, expected_name)
    end

    local tooltip_types = Enum and Enum.TooltipDataType
    if tooltip_types and tooltip_types.PetAction
        and contract.safe_number(data.type) == tooltip_types.PetAction then
        return nil, true
    end
    return contract.safe_number(data.spellID)
        or contract.safe_number(data.id), false
end

adapter.add_structured_spell = function (tooltip, data, confirmed_id)
    local contract = deps()
    if not tooltip or type(data) ~= "table"
        or not options.can_lookup("translate_spell") then return false end
    local spell_id = confirmed_id or adapter.resolve_structured_spell_id(tooltip, data)
    if not spell_id or type(data.lines) ~= "table" then return false end

    local rendered_spell = data.uaForeverMacroSpell == true or data.uaForeverMountSpell == true
        or data.uaForeverActionSpell == true
    if rendered_spell and tooltip.uaForeverShowOriginal then return false end
    local adjust_layout
    -- Fit these tooltips once from the shared Show hook after all text writes.
    if rendered_spell then adjust_layout = false end
    local capture = options.capture_enabled and options.capture_enabled()
    local names_enabled = not options.section_enabled or options.section_enabled("spell_names")
    local details_enabled = not options.section_enabled or options.section_enabled("spell_details")
    local translated_name = (names_enabled or capture) and client_db.get_name(spell_id) or nil
    local english_raw = (details_enabled or capture) and client_db.get_english_description(spell_id) or nil
    local ukrainian_raw = (details_enabled or capture) and client_db.get_description(spell_id) or nil
    local native_name
    local crafted_item = false
    local crafted_item_id
    local applied = false
    local service_indexes = {}
    local max_line_index = 0
    tooltip.uaForeverReservedFirst = 2

    for _, line_data in ipairs(data.lines) do
        if type(line_data) == "table" then
            local line_type = contract.safe_number(line_data.type)
            local line_index = contract.safe_number(line_data.lineIndex)
            local source = contract.safe_string(line_data.leftText)
            if line_index then
                max_line_index = math.max(max_line_index, line_index)
                if details_enabled then
                    applied = translate_right_service(contract, tooltip, line_data,
                        line_index, "spell.service-right:", adjust_layout) or applied
                end
                local region = contract.line_region(tooltip, "Left", line_index)
                if line_type == SPELL_NAME or (rendered_spell and line_index == 1) then
                    native_name = source or native_name
                    if region and source and translated_name
                        and options.can_translate("translate_spell") then
                        local category = "spell"
                        applied = contract.set_translation(
                            tooltip, region, source, translated_name,
                            category .. ".name", category, "spell-tooltip",
                            nil, nil, adjust_layout
                        ) or applied
                    end
                elseif line_type == SPELL_DESCRIPTION then
                    -- Use the rendered duration, as in the aura path below.
                    -- TooltipData can retain plural tokens that SetText resolves,
                    -- making a successful write look failed and append a duplicate.
                    local visible_source = contract.tooltip_line(
                        tooltip, "Left", line_index, true)
                    source = contract.safe_string(visible_source) or source
                    if details_enabled and region and source
                        and options.can_translate("translate_spell") then
                        local translated = english_raw and ukrainian_raw and renderer.render(
                            spell_id, "spell", english_raw, ukrainian_raw, source)
                            or migrated_line(spell_id, source, "spell", tooltip)
                        if translated then
                            applied = contract.set_translation(
                                tooltip, region, source, translated,
                                "spell.description:" .. line_index, nil,
                                "spell-tooltip", nil, nil, adjust_layout
                            ) or applied
                        end
                    end
                elseif line_type == ITEM_NAME then
                    crafted_item = true
                    crafted_item_id = nil
                    if region and source and options.can_translate("translate_item") then
                        local prefix, name, suffix = source:match("^(%s*)(.-)(%s*)$")
                        local translated
                        if name then
                            translated, crafted_item_id = item_db.get_name_by_english(name)
                        end
                        if translated then
                            applied = contract.set_translation(
                                tooltip, region, source,
                                prefix .. utils.cap(translated) .. suffix,
                                "spell.crafted-item.name", "item", "spell-tooltip"
                            ) or applied
                        end
                    end
                elseif line_type == ITEM_SPELL_USE or line_type == ITEM_SPELL_EQUIP
                    or line_type == ITEM_SPELL_PROC
                    or (crafted_item and line_type == UNTYPED_LINE) then
                    -- Recipes embed an item tooltip after ITEM_NAME. Build
                    -- 70235 also emits its effects and stats as type 0; use
                    -- the shared item rules instead of requiring effect types.
                    if region and options.can_translate("translate_item")
                        and (not options.section_enabled
                            or options.section_enabled("item_details")) then
                        -- Use the rendered row: TooltipData can still contain
                        -- unresolved plural tokens in the cooldown suffix.
                        local visible = contract.tooltip_line(tooltip, "Left", line_index)
                        local native = contract.safe_string(visible) or source
                        local translated = native and crafted_item_id
                            and item_adapter.translate_crafted_effect(crafted_item_id, native)
                        translated = translated or native and catalog.translate_item_line(native)
                        if translated then
                            applied = contract.set_translation(
                                tooltip, region, native, translated,
                                "item.crafted-effect:" .. line_type .. ":" .. line_index,
                                nil, "spell-tooltip", "tooltip-adapter"
                            ) or applied
                        elseif line_type == UNTYPED_LINE then
                            service_indexes[line_index] = true
                        end
                    end
                elseif details_enabled and line_type == SPELL_PASSIVE then
                    if region and source
                        and options.can_translate("translate_spell") then
                        local translated, source_kind =
                            contract.translate_static(source, region)
                        if translated then
                            applied = contract.set_translation(
                                tooltip, region, source, translated,
                                "spell.passive:" .. line_index, nil,
                                "spell-tooltip", source_kind, nil, adjust_layout
                            ) or applied
                        end
                    end
                else
                    local translated, slot
                    if details_enabled and source and line_type == UNTYPED_LINE then
                        if rendered_spell and region and english_raw and ukrainian_raw
                            and not line_data.hasRightText
                            and options.can_translate("translate_spell") then
                            local visible = contract.tooltip_line(tooltip, "Left", line_index, true)
                            local native = contract.safe_string(visible) or source
                            translated = renderer.render(
                                spell_id, "spell", english_raw, ukrainian_raw, native)
                            if translated then
                                source, slot = native, "spell.description:"
                            end
                        end
                        translated = translated or adapter.translate_crafting_requirements(source, spell_id)
                            or migrated_line(spell_id, source, "spell", tooltip)
                    end
                    if translated and region and options.can_translate("translate_spell") then
                        applied = contract.set_translation(
                            tooltip, region, source, translated,
                            (slot or "spell.requirements:") .. line_index, nil,
                            "spell-tooltip", nil, nil, adjust_layout
                        ) or applied
                    else
                        service_indexes[line_index] = true
                    end
                end
            end
        end
    end

    dev_log.record_id("spells", spell_id, native_name,
        translated_name ~= nil or ukrainian_raw ~= nil)
    if not translated_name and not ukrainian_raw then
        dev_log.missing_spell(spell_id, native_name or tostring(spell_id))
    end
    if details_enabled and options.can_translate("translate_spell") and max_line_index > 0 then
        applied = contract.rewrite_generic(
            tooltip, max_line_index, 1, nil, adjust_layout, nil, service_indexes
        ) > 0 or applied
    end
    if crafted_item and type(layout.fit_crafted_item_tooltip) == "function" then
        layout.fit_crafted_item_tooltip(tooltip)
    end
    return applied
end

-- A trainer service index identifies a session, never a spell database row.
-- Return handled separately from applied: a confirmed spell with no matching
-- translation must not fall through to generic translation of its description.
adapter.add_trainer = function (tooltip, data)
    local contract = deps()
    if not tooltip then return false, false end
    if data == nil and type(tooltip.GetPrimaryTooltipData) == "function" then
        local ok, value = pcall(tooltip.GetPrimaryTooltipData, tooltip)
        if ok and not contract.is_secret(value) then data = value end
    end
    if type(data) ~= "table" or contract.is_secret(data) then return false, false end
    local spell_type = _G.Enum and _G.Enum.TooltipDataType and _G.Enum.TooltipDataType.Spell
    local data_type = contract.safe_number(data.type)
    local id = contract.safe_number(data.id)
    if not spell_type or data_type ~= spell_type or not id or id <= 0
        or type(data.lines) ~= "table" or contract.is_secret(data.lines) then
        return false, false
    end
    tooltip.uaForeverID = id
    if tooltip.uaForeverShowOriginal then return true, false end
    -- Pass only the confirmed public ID. Do not resolve the trainer owner as
    -- a spellbook item or accidentally treat serviceIndex as spellID.
    return true, adapter.add_structured_spell(tooltip, data, id)
end

adapter.add_structured_pet_action = function (tooltip, data)
    local contract = deps()
    if not tooltip or type(data) ~= "table" or type(data.lines) ~= "table"
        or not options.can_lookup("translate_spell") then return false end

    local applied = false
    local max_line_index = 0
    local service_indexes = {}
    tooltip.uaForeverReservedFirst = 2
    for _, line_data in ipairs(data.lines) do
        if type(line_data) == "table" then
            local line_type = contract.safe_number(line_data.type)
            local line_index = contract.safe_number(line_data.lineIndex)
            local source = contract.safe_string(line_data.leftText)
            if line_index then
                max_line_index = math.max(max_line_index, line_index)
                applied = translate_right_service(contract, tooltip, line_data,
                    line_index, "pet-action.service-right:") or applied
                local region = contract.line_region(tooltip, "Left", line_index)
                local translated = source and pet_actions[source]
                if region and translated then
                    local slot = line_type == SPELL_NAME
                        and "pet-action.name"
                        or line_type == SPELL_DESCRIPTION
                            and "pet-action.description:" .. line_index
                            or "pet-action.text:" .. line_index
                    applied = contract.set_translation(
                        tooltip, region, source, translated, slot, nil,
                        "pet-action-tooltip", "surface"
                    ) or applied
                elseif line_type ~= SPELL_NAME
                    and line_type ~= SPELL_DESCRIPTION then
                    service_indexes[line_index] = true
                end
            end
        end
    end
    if options.can_translate("translate_spell") and max_line_index > 0 then
        applied = contract.rewrite_generic(
            tooltip, max_line_index, 1, nil, nil, nil, service_indexes
        ) > 0 or applied
    end
    return applied
end

adapter.add_structured_aura = function (tooltip, data)
    local contract = deps()
    if not tooltip or contract.is_secret(data) or type(data) ~= "table"
        or not options.can_lookup("translate_spell") then return false end
    local spell_id = contract.safe_number(data.spellId)
        or contract.safe_number(data.spellID)
        or contract.safe_number(data.id)
    local native_lines = data.lines
    if not spell_id or contract.is_secret(native_lines)
        or type(native_lines) ~= "table" then return false end

    local translated_name = client_db.get_name(spell_id)
    local english_raw = client_db.get_english_aura_description(spell_id)
    local ukrainian_raw = client_db.get_aura_description(spell_id)
    local enabled = options.can_translate("translate_spell")
    local detail = enabled and type(client_db.get_details) == "function"
        and client_db.get_details(spell_id) or false
    local native_name
    local applied = false
    local service_indexes = {}
    local max_line_index = 0
    local lines_by_index = {}
    tooltip.uaForeverReservedFirst = 2

    for _, line_data in ipairs(native_lines) do
        if not contract.is_secret(line_data) and type(line_data) == "table" then
            local line_index = contract.safe_number(line_data.lineIndex)
            if line_index and line_index > 0 and line_index <= contract.max_lines
                and not lines_by_index[line_index] then
                lines_by_index[line_index] = line_data
                max_line_index = math.max(max_line_index, line_index)
            end
        end
    end

    -- The rendered rows can include Spell ID, blank separators or text that
    -- is absent from TooltipData. Use the actual left FontString as the source.
    local count_ok, count = pcall(tooltip.NumLines, tooltip)
    count = count_ok and contract.safe_number(count) or max_line_index
    local id_format = contract.safe_string(_G.SPELL_ID) or "Spell ID: %d"
    local id_ok, id_label = pcall(string.format, id_format, spell_id)
    local legacy_description_index = 2
    for line_index = 1, math.min(count, contract.max_lines) do
        local line_data = lines_by_index[line_index]
        local line_type = line_data and contract.safe_number(line_data.type) or UNTYPED_LINE
        local raw = line_data and contract.safe_string(line_data.leftText)
        local visible, region = contract.tooltip_line(tooltip, "Left", line_index, true)
        local source = contract.safe_string(visible)
        if not contract.is_secret(visible) and visible == nil then source = raw end

        if line_data and enabled then
            local right_source = contract.safe_string(line_data.rightText)
            local dispel_name = line_index == 1 and right_source
                and catalog.aura_dispel_names[right_source]
            if dispel_name then
                local right_region = contract.line_region(tooltip, "Right", line_index)
                if right_region then
                    applied = contract.set_translation(
                        tooltip, right_region, right_source, dispel_name,
                        "aura.dispel-type", nil, "spell-tooltip", "surface"
                    ) or applied
                end
            else
                applied = translate_right_service(contract, tooltip, line_data,
                    line_index, "aura.service-right:") or applied
            end
        end

        local translated, slot, source_kind, category
        if line_type == SPELL_NAME or line_type == UNTYPED_LINE and line_index == 1 then
            source = raw or source
            native_name = source or native_name
            translated, slot, category = translated_name, "aura.name", "spell"
        elseif enabled and region and source then
            if id_ok and source == id_label then
                if line_index == legacy_description_index then
                    legacy_description_index = line_index + 1
                end
                local format
                format, source_kind = contract.translate_static(id_format, region)
                translated = format and renderer.render_format(id_format, format, source)
                slot = "aura.spell-id"
            elseif line_type == SPELL_DESCRIPTION or line_type == UNTYPED_LINE then
                -- Match against the current aura's text, including bonuses
                -- split into separate lines. Legacy descriptions without a
                -- source pattern still require their expected semantic slot.
                local fragments_only = not line_data or line_type == UNTYPED_LINE
                    and line_index ~= legacy_description_index
                translated = english_raw and ukrainian_raw and renderer.render(
                    spell_id, "aura", english_raw, ukrainian_raw, source)
                    or migrated_line(spell_id, source, "aura", tooltip, detail, fragments_only)
                slot = "aura.description:" .. line_index
            elseif line_type == SPELL_PASSIVE then
                translated, source_kind = contract.translate_static(source, region)
                slot = "aura.passive:" .. line_index
            end
        end
        if enabled and region and source and translated then
            applied = contract.set_translation(tooltip, region, source, translated,
                slot, category, "spell-tooltip", source_kind) or applied
        elseif slot ~= "aura.name" then
            service_indexes[line_index] = true
        end
    end

    dev_log.record_id("spells", spell_id, native_name,
        translated_name ~= nil or ukrainian_raw ~= nil)
    if not translated_name and not ukrainian_raw then
        dev_log.missing_spell(spell_id, native_name or tostring(spell_id))
    end
    if enabled and count > 0 then
        applied = contract.rewrite_generic(
            tooltip, math.min(count, contract.max_lines), 1, nil, nil, nil, service_indexes
        ) > 0 or applied
    end
    return applied
end
