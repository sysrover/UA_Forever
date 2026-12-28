local _, addon_table = ...
local profiler = addon_table.use("performance_profile")
local CreateFrame = profiler.frame_factory and profiler.frame_factory("tooltips") or _G.CreateFrame
local profile_callback = profiler.wrap or function (_, callback) return callback end

local function add_tooltip_post_call(kind, callback)
    return TooltipDataProcessor.AddTooltipPostCall(kind,
        profile_callback("tooltip.post:" .. tostring(kind), callback))
end

local function add_line_post_call(kind, callback)
    return TooltipDataProcessor.AddLinePostCall(kind,
        profile_callback("tooltip.line:" .. tostring(kind), callback))
end

local dev_log = addon_table.use("dev_log")
local auto_scan = addon_table.use("auto_scan")
local entries = addon_table.use("entries")
local options = addon_table.use("options")
local strings = addon_table.use("strings")
local layout = addon_table.use("translation_layout")
local translation = addon_table.use("translation")
local runtime = addon_table.use("translation_runtime")
local scheduler = addon_table.use("translation_scheduler")
local tooltip_session = addon_table.use("tooltip_session")
local feedback_adapter = addon_table.use("tooltip_feedback_adapter")
local item_adapter = addon_table.use("tooltip_item_adapter")
local item_client_db = addon_table.use("item_client_db")
local comparison_adapter = addon_table.use("tooltip_comparison_adapter")
local npc_adapter = addon_table.use("tooltip_npc_adapter")
local quest_adapter = addon_table.use("tooltip_quest_adapter")
local map_adapter = addon_table.use("tooltip_map_adapter")
local spell_adapter = addon_table.use("tooltip_spell_adapter")
local spell_client_db = addon_table.use("spell_client_db")
local talent_adapter = addon_table.use("tooltip_talent_adapter")
local profession_recipe_adapter = addon_table.use("profession_recipe_adapter")
local character_adapter = addon_table.use("tooltip_character_adapter")
local tooltip_diagnostics = addon_table.use("tooltip_diagnostics")
local fojji = addon_table.use("fojji")
local questie = addon_table.use("questie")
local hooks = addon_table.use("translation_hooks").bind("tooltips")
local tooltips = addon_table.use("tooltips")
local utils = addon_table.use("utils")
local tooltip_catalog = assert(addon_table.forever_tooltip_ui,
    "UA Forever tooltip catalog is not loaded")
local tooltip_format = tooltip_catalog.format
local tooltip_line
local tooltip_line_region
local visible_tooltip_font_strings
local translate_object_tooltip_title
local after_aura_tooltip_rendered
local MAX_TOOLTIP_LINES = 40
local tooltip_font_strings = setmetatable({}, { __mode = "k" })
local quest_pin_cache = setmetatable({}, { __mode = "k" })
local character_stat_line_heights = setmetatable({}, { __mode = "k" })
local active_tooltips = tooltip_session.active
local tooltip_events = setmetatable({}, { __mode = "k" })
local native_tooltip_data = setmetatable({}, { __mode = "k" })
local appearance_tooltip_data = setmetatable({}, { __mode = "k" })
local DEFAULT_UPDATE_BUDGET = 12
local instruction_layouts = setmetatable({}, { __mode = "k" })
local owned_ui_state = setmetatable({}, { __mode = "k" })
local micro_translation_cache = setmetatable({}, { __mode = "k" })
local owned_ui_show_hooked = false
if options.on_activity_change then
    options.on_activity_change("owned-ui-tooltip-cache", function ()
        micro_translation_cache = setmetatable({}, { __mode = "k" })
        for _, state in pairs(owned_ui_state) do state.complete = false end
    end)
end
local queue_instruction_layout

local function finish_instruction_layout(tooltip)
    if instruction_layouts[tooltip] then
        instruction_layouts[tooltip] = nil
        scheduler.cancel("tooltip-instruction:" .. tostring(tooltip))
    end
end

local function arm_tooltip_updates(tooltip, budget)
    if not tooltip then return end
    local requested = budget or DEFAULT_UPDATE_BUDGET
    tooltip.uaForeverUpdateBudget = math.max(
        tooltip.uaForeverUpdateBudget or 0, requested)
end

local function note_tooltip_event(tooltip, event)
    local account = options.account
    if not account or (account.dev_mode ~= true
        and account.auto_scan_diagnostics ~= true) then return end
    local counts = tooltip_events[tooltip] or {}
    counts[event] = (counts[event] or 0) + 1
    tooltip_events[tooltip] = counts
end

local function original_modifier_held()
    return options.original_tooltip_held() == true
end

local function begin_tooltip(tooltip, key, force)
    local started = tooltip_session.begin(tooltip, key,
        original_modifier_held() or not options.can_translate(), function (region)
        character_stat_line_heights[region] = nil
    end, force)
    if not started then return false end
    owned_ui_state[tooltip] = nil
    micro_translation_cache[tooltip] = nil
    tooltip_font_strings[tooltip] = nil
    native_tooltip_data[tooltip] = nil
    appearance_tooltip_data[tooltip] = nil
    return true
end

tooltips.begin_external_quest_tooltip = function (tooltip, key, dedicated)
    if not tooltip.uaForeverSessionKey then
        begin_tooltip(tooltip, key)
        if dedicated then tooltip.uaForeverKind = "questie" end
    end
end

local function reapply_cached_surface(tooltip, native_item_only)
    if not tooltip or tooltip.uaForeverShowOriginal
        or options.is_bilingual_tooltip() then return false end
    local rows = {}
    local valid = true
    runtime.for_each_claim(tooltip, function (region, claim)
        if not claim or claim.surface ~= tooltip then return end
        -- Item post-calls can precede addon/bag appenders. Their old rows may
        -- still be blank here and must not invalidate the native item cache.
        -- Each appender owns restoring its own rows later in the same build.
        if native_item_only and (claim.owner ~= "item-tooltip"
            or type(claim.slot) ~= "string"
            or claim.slot:match("^item%.appended:")) then return end
        local ok, current = pcall(region.GetText, region)
        current = ok and runtime.safe_string_or_nil(current) or nil
        if not current or current ~= claim.source
            and current ~= claim.translated
            and current ~= claim.name_original then
            valid = false
            return
        end
        rows[#rows + 1] = region
    end)
    if not valid or #rows == 0 then return false end
    for _, region in ipairs(rows) do
        runtime.show_original(region, false)
    end
    return true
end

local function show_tooltip_claims(tooltip, show, current_questie)
    runtime.for_each_claim(tooltip, function (region, claim)
        local questie_claim = claim and claim.owner == "questie-tooltip"
        if questie_claim then
            if current_questie == nil then
                current_questie = questie.tooltip_current and questie.tooltip_current(tooltip) or false
            end
            if not current_questie then return end
        end
        local disabled = claim and claim.option
            and not options.can_translate(claim.option)
        for _, option in ipairs(claim and claim.options or {}) do
            if not options.can_translate(option) then disabled = true end
        end
        runtime.show_original(region,
            show or disabled or (options.is_bilingual_tooltip()
                and claim and claim.owner ~= "ptr-feedback" and not questie_claim))
    end)
end

local function sync_tooltip_original_state(tooltip)
    if not tooltip or not tooltip.uaForeverSessionKey then return false end
    local show = original_modifier_held() or not options.can_translate()
    if tooltip.uaForeverShowOriginal == show then return false end
    tooltip.uaForeverShowOriginal = show
    show_tooltip_claims(tooltip, show)
    return true
end

local is_secret = runtime.is_secret_value
local safe_string = runtime.safe_string_or_nil

local function safe_number(value)
    if is_secret(value) or value == nil then return nil end
    local ok, result = pcall(tonumber, value)
    if ok then return result end
end

local function first_template_part(text)
    if type(text) ~= "string" then return text end
    return text:match("^(.-)#") or text
end

local function make_text(text, tooltip, source_line)
    if type(text) ~= "string" then
        return nil
    end

    local ok, result = pcall(entries.make_entry_text, text, tooltip, nil, source_line)
    result = ok and result or first_template_part(text)
    if type(result) ~= "string" or result:find("{%d+}") then
        return nil
    end
    return utils.cap(result)
end

local function normalized_tooltip_text(text)
    text = safe_string(text)
    if not text then return nil end
    return text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        :gsub("%s+", " "):match("^%s*(.-)%s*$")
end

local function item_name_visible_matches(visible, expected)
    if visible == expected then return true end
    if type(visible) ~= "string" or type(expected) ~= "string"
        or visible:sub(1, #expected) ~= expected then return false end
    return visible:sub(#expected + 1):match("^ %([^()]+%)$") ~= nil
end

local npc_creature_type_sources = {
    Beast = true,
    Critter = true,
    Demon = true,
    Dragonkin = true,
    Elemental = true,
    Humanoid = true,
    Mechanical = true,
    Undead = true,
}

local function set_tooltip_translation(tooltip, region, source, translated, slot, category, owner, source_kind, allow_fallback, adjust_layout, after_visibility, visible_matcher, catalog_source, runtime_flags)
    local source_unsafe = is_secret(source)
    translated = safe_string(translated)
    source = safe_string(source)
    if not tooltip or not translated then return false end
    if source and translated == source then return false end
    if not options.can_translate() then return false end
    -- The optional beta adapter owns the native feedback writer and its
    -- duplicate detection. Generic/domain passes must not take its row first.
    if region and feedback_adapter.is_instruction(source) then return false end
    slot = slot or "generic.text"
    local name_enabled = not category or not slot:match("%.name$")
        or (options.name_enabled and options.name_enabled({
            owner = owner, slot = slot, category = category, tooltip = tooltip })
            or not options.name_enabled and options.translate_name(category))
    if not name_enabled then
        if region then
            if runtime.get(region) then
                runtime.show_original(region, true)
            else
                runtime.restore_source(region, source)
            end
        end
        return false
    end
    local priority = owner == "generic" and runtime.priority_for_source(source_kind)
        or runtime.PRIORITY.DOMAIN
    local option = owner == "item-tooltip" and "translate_item"
        or owner == "spell-tooltip" and "translate_spell"
        or owner == "quest-tooltip" and "translate_quest"
        or owner == "object-tooltip" and "translate_other_tooltips"
        or owner == "cursor-tooltip" and "translate_other_tooltips"
        or owner == "zone-tooltip" and "translate_zone" or nil
    local domain_options = owner == "npc-tooltip"
        and { "translate_npc", "translate_npc_tooltip" } or nil
    local section_spec = {
        owner = owner or "tooltip", slot = slot, category = category,
        option = option, options = domain_options, tooltip = tooltip,
    }
    if options.section_for then section_spec.section = options.section_for(section_spec, region) end
    if not runtime.allowed(section_spec) then
        if region and runtime.get(region) then runtime.show_original(region, true) end
        return false
    end
    local combat_tooltip_text = false
    if (tooltip.uaForeverKind == "npc" or tooltip.uaForeverKind == "player"
            or tooltip.uaForeverKind == "item" or tooltip.uaForeverKind == "spell"
            or tooltip.uaForeverKind == "micro-button")
        and type(_G.InCombatLockdown) == "function" then
        local ok, in_combat = pcall(_G.InCombatLockdown)
        combat_tooltip_text = ok and not is_secret(in_combat)
            and in_combat == true
    end
    local combat_npc_threat = combat_tooltip_text
        and tooltip.uaForeverKind == "npc" and owner == "generic"
        and source and (source == "Threat"
            or source:match("^%d+%% Threat$") ~= nil)
    local combat_npc_unit_detail = combat_tooltip_text
        and tooltip.uaForeverKind == "npc" and owner == "generic"
        and source and (source:match("^Level %d+$") ~= nil
            or source:match("^Level %d+ %(Elite%)$") ~= nil
            or npc_creature_type_sources[source] == true
            or source == "Skinnable")
    local combat_npc_quest = combat_tooltip_text
        and tooltip.uaForeverKind == "npc" and owner == "quest-tooltip"
    -- Spell tooltips use guarded text writes during combat; font and layout
    -- changes remain disabled by combat_tooltip_text above.
    local combat_spell_text = combat_tooltip_text
        and tooltip.uaForeverKind == "spell"
        and (owner == "spell-tooltip" or owner == "generic")
    local combat_micro_button_text = combat_tooltip_text
        and tooltip.uaForeverKind == "micro-button" and owner == "generic"
    local combat_text_only = combat_tooltip_text
        and (owner == "npc-tooltip" or combat_npc_threat
            or combat_npc_unit_detail or combat_npc_quest or combat_spell_text
            or combat_micro_button_text)
    if region and not options.is_bilingual_tooltip() then
        local previous_height, previous_tooltip_height
        if adjust_layout ~= false and not combat_tooltip_text then
            previous_height = layout.safe_dimension(region, "GetStringHeight")
                or layout.safe_dimension(region, "GetHeight")
            previous_tooltip_height = previous_height
                and layout.safe_dimension(tooltip, "GetHeight") or nil
        end
        local visibility_callback = after_visibility
        if source == "<Click to view Quest Details>" then
            visibility_callback = function (visible_region)
                if tooltip.uaForeverShowOriginal then
                    layout.restore_tooltip_width(tooltip)
                else
                    layout.fit_tooltip_width_to_region(tooltip, visible_region, source)
                end
                if after_visibility then pcall(after_visibility, visible_region) end
            end
        end
        local after_apply
        -- Forever Voiceover adds this instruction as an unwrapped AddLine.
        -- Keep its full translation within the current tooltip and grow the
        -- height after wrapping; the shared helper guards reuse and combat.
        local wrapped_layout = adjust_layout ~= false
            and source == "Left-click: options. Right-click: playback menu."
            and layout.tooltip_after_text(tooltip, region, source, true)
        if wrapped_layout then
            after_apply = wrapped_layout
            local previous_visibility_callback = visibility_callback
            visibility_callback = function (visible_region)
                wrapped_layout()
                if previous_visibility_callback then
                    pcall(previous_visibility_callback, visible_region)
                end
            end
        elseif adjust_layout ~= false and not combat_tooltip_text then
            after_apply = function (applied)
                layout.fit_tooltip_width_to_region(tooltip, applied, source)
                layout.fit_tooltip_height_to_region(tooltip, applied,
                    previous_height, previous_tooltip_height)
                layout.fit_bag_tooltip_width(tooltip, applied, source)
            end
        end
        local ok = runtime.apply(region, {
            owner = owner or "tooltip", slot = slot, source = source,
            section = section_spec.section,
            translated = translated, priority = priority, category = category,
            option = option, options = domain_options,
            generation = tooltip.uaForeverGeneration, tooltip = tooltip,
            surface = tooltip, instance = tooltip.uaForeverSessionKey,
            phase = "dynamic",
            lookup_tier = source_kind or (category and "domain")
                or "tooltip-adapter",
            catalog_source = catalog_source,
            allow_unknown_source = true,
            source_unsafe = source_unsafe,
            unsafe_context = "tooltip:" .. (owner or "generic"),
            combat_tooltip_text = combat_tooltip_text,
            combat_text_only = combat_text_only,
            after_apply = after_apply,
            after_visibility = visibility_callback,
            visible_matches = visible_matcher,
            record_runtime = not runtime_flags
                or runtime_flags.record_runtime ~= false,
            verify_after_apply = not runtime_flags
                or runtime_flags.verify_after_apply ~= false,
            reapply_cached = runtime_flags
                and runtime_flags.reapply_cached == true,
        })
        if ok then
            local fallback = tooltip.uaForeverFallback and tooltip.uaForeverFallback[slot]
            if fallback and fallback.region then
                runtime.set_fallback_text(fallback.region, "")
            end
            return true
        end
    end

    -- Item adapters reject failed in-place writes, but bilingual mode needs a
    -- separate Ukrainian row for a readable native source. Secret rows keep
    -- the same no-fallback rule as Ukrainian-only mode.
    if allow_fallback == false and not (owner == "item-tooltip"
        and options.is_bilingual_tooltip() and source and not source_unsafe) then
        return false
    end

    -- A rejected generic write must not reappear as an addon-owned line when
    -- a domain or context handler already owns this FontString.
    local existing = region and runtime.get(region)
    if existing and (existing.priority > priority
        or existing.priority == priority and existing.owner ~= (owner or "tooltip")) then
        return false
    end

    if tooltip.uaForeverShowOriginal or not name_enabled then return false end
    if region and options.is_bilingual_tooltip() then
        runtime.show_original(region, true)
    end

    -- Aura FontStrings can be protected even when the tooltip exposes a
    -- public spell ID. If in-place replacement is rejected, append an
    -- addon-owned line so the Ukrainian translation remains visible. A
    -- secret source is deliberately neither compared nor included in the key.
    local key = slot
    tooltip.uaForeverBilingualLines = tooltip.uaForeverBilingualLines or {}
    if tooltip.uaForeverBilingualLines[key] then
        local fallback = tooltip.uaForeverFallback[key]
        if fallback and fallback.region then
            runtime.set_fallback_text(fallback.region, translated)
        end
        return true
    end

    local r, g, b = 1, 1, 1
    if region and type(region.GetTextColor) == "function" then
        local ok_color, red, green, blue = pcall(region.GetTextColor, region)
        if ok_color and not is_secret(red) and not is_secret(green) and not is_secret(blue)
            and type(red) == "number" and type(green) == "number" and type(blue) == "number" then
            r, g, b = red, green, blue
        end
    end

    local direct_line_access = false
    local getter_ok, getter = pcall(function () return tooltip.GetLeftLine end)
    if getter_ok and type(getter) == "function" then
        direct_line_access = true
    elseif type(tooltip.GetName) == "function" then
        local name_ok, name = pcall(tooltip.GetName, tooltip)
        direct_line_access = name_ok and safe_string(name) ~= nil
    end
    local before
    if not direct_line_access then
        before = {}
        for _, existing in ipairs(visible_tooltip_font_strings(tooltip)) do
            before[existing] = true
        end
    end
    local ok = runtime.add_fallback(tooltip, translated, r, g, b)
    if ok then
        tooltip.uaForeverBilingualLines[key] = true
        tooltip_font_strings[tooltip] = nil
        local fallback_region
        local count_ok, count = pcall(tooltip.NumLines, tooltip)
        if count_ok and safe_number(count) then
            local _, found = tooltip_line(tooltip, "Left", count)
            fallback_region = found
        end
        if not fallback_region and before then
            for _, candidate in ipairs(visible_tooltip_font_strings(tooltip)) do
                if not before[candidate] then fallback_region = candidate end
            end
        end
        tooltip.uaForeverFallback[key] = {
            region = fallback_region, translated = translated,
            category = category, slot = slot,
            option = option, options = domain_options, section = section_spec.section,
            force = not options.is_bilingual_tooltip(),
        }
    end
    return ok
end

local function is_social_player_tooltip(tooltip)
    if not tooltip or type(tooltip.GetOwner) ~= "function" then return false end
    local ok, owner = pcall(tooltip.GetOwner, tooltip)
    if not ok or not owner then return false end
    local method_ok, get_name = pcall(function () return owner.GetDebugName end)
    if not method_ok or type(get_name) ~= "function" then return false end
    local name_ok, name = pcall(get_name, owner)
    name = name_ok and safe_string(name) or nil
    return name and (name:find("RecentAlliesFrame.", 1, true) == 1
        or name:find("FriendsListFrame.", 1, true) == 1) or false
end

local function provenance_for_cache(value)
    if is_secret(value) then return nil end
    local ok, source = pcall(function () return value and value.source end)
    source = ok and safe_string(source) or nil
    return source and { source = source } or nil
end

local function translate_settings_option_line(text, region)
    text = safe_string(text)
    if not text then return nil end
    -- CreateOptionsInitTooltip renders separately colored option fields into
    -- one FontString. Resolve the fields without changing native option data.
    local label, description = text:match("^(.-): (.+)$")
    if not label then label = text:match("^(.-):$") end
    if not label then return nil end
    local function translate_part(part)
        local color, body, reset = part:match("^(|c%x%x%x%x%x%x%x%x)(.*)(|r)$")
        if not color then
            color, body, reset = part:match("^(|cn[%w_]+:)(.*)(|r)$")
        end
        local translated = strings.find_ui_translation(body or part, region)
        if not translated or translated == (body or part) then return part end
        return color and color .. translated .. reset or translated
    end
    local translated = translate_part(label) .. ":"
    if description then translated = translated .. " " .. translate_part(description) end
    if translated ~= text then return translated, nil, "pattern" end
end

local function rewrite_generic_lines(tooltip, line_count, first_index,
    allow_fallback, adjust_layout, snapshot, only_indexes, runtime_flags)
    line_count = safe_number(line_count)
    if not line_count then
        local ok_count, value = pcall(tooltip.NumLines, tooltip)
        line_count = ok_count and safe_number(value) or nil
    end
    -- Forever can mark NumLines() as secret even when individual rendered
    -- FontStrings remain readable. A fixed upper bound avoids comparing or
    -- iterating with the protected value while still reaching those regions.
    line_count = line_count or MAX_TOOLTIP_LINES
    local applied = 0
    local micro_cache
    if tooltip.uaForeverKind == "micro-button" or tooltip == _G.SettingsTooltip then
        micro_cache = micro_translation_cache[tooltip]
        if not micro_cache then micro_cache = {}; micro_translation_cache[tooltip] = micro_cache end
    end
    local social_tooltip = is_social_player_tooltip(tooltip)
    local transmog = runtime_flags and runtime_flags.transmog
    local appearance = runtime_flags and runtime_flags.appearance
    local pet_happiness = runtime_flags and runtime_flags.pet_happiness
    local pet_unit = tooltip.uaForeverKind == "pet-unit"
    local translate_appearance_name = appearance and options.can_translate("translate_item")
        and options.translate_name("item") and addon_table.use("transmog_ui").appearance_line
    runtime.metric("line_passes", tooltip, tooltip.uaForeverGeneration)

    for index = first_index or 1, line_count do
        if not only_indexes or only_indexes[index] then
            local row = snapshot and snapshot[index]
            local left = row and row.left and row.left.source
            local left_region = row and row.left and row.left.region
            local right = row and row.right and row.right.source
            local right_region = row and row.right and row.right.region
            if not snapshot then
                left, left_region = tooltip_line(tooltip, "Left", index)
                right, right_region = tooltip_line(tooltip, "Right", index)
            end
            -- Equipment-set titles are player-authored; only the counter in
            -- the right column and the following status rows belong to UI.
            if tooltip.uaForeverKind == "equipment-set" and index == 1 then
                left, left_region = nil, nil
            end
            local left_stable = runtime.is_stable_claim(left_region, tooltip,
                tooltip.uaForeverGeneration)
            local right_stable = runtime.is_stable_claim(right_region, tooltip,
                tooltip.uaForeverGeneration)
            runtime.metric("stable_claim_hits", tooltip,
                tooltip.uaForeverGeneration,
                (left_stable and 1 or 0) + (right_stable and 1 or 0))
            runtime.metric("tooltip_resolver_calls", tooltip,
                tooltip.uaForeverGeneration,
                (left and not left_stable and 1 or 0)
                    + (right and not right_stable and 1 or 0))
            local translated_left, _, left_kind, _, _, _, left_provenance
            local left_category, left_slot
            local translated_right, _, right_kind, _, _, _, right_provenance
            local cached_left = micro_cache and micro_cache[index * 2 - 1]
            local cached_right = micro_cache and micro_cache[index * 2]
            local left_cached = cached_left and safe_string(left)
                and (left == cached_left.source or left == cached_left.translated)
            local right_cached = cached_right and safe_string(right)
                and (right == cached_right.source or right == cached_right.translated)
            if left_cached then
                translated_left, left_kind, left_provenance = cached_left.translated or nil,
                    cached_left.kind, cached_left.provenance
            end
            if right_cached then
                translated_right, right_kind, right_provenance = cached_right.translated or nil,
                    cached_right.kind, cached_right.provenance
            end
            if not left_stable and not left_cached then
                local preserve_title = transmog and transmog.preserve_title and index == 1
                if translate_appearance_name and safe_string(left) then
                    translated_left = translate_appearance_name(appearance, left, index)
                    if translated_left then
                        left_kind, left_category = "domain", "item"
                        left_slot = "appearance:" .. index .. ".name"
                    end
                elseif preserve_title and safe_string(left) and left == transmog.source then
                    translated_left, left_kind = transmog.translated, "context"
                elseif transmog and transmog.label and safe_string(left) then
                    translated_left, left_kind = transmog.label(left), "pattern"
                elseif transmog and transmog.item_lines and index > 1 and safe_string(left) then
                    if index == 2 and transmog.progress then
                        translated_left, left_kind = transmog.progress(left, strings.find_ui_translation), "pattern"
                    end
                    if not translated_left then
                        local item_text = item_client_db.get_name_by_english(left)
                        if item_text then
                            translated_left, left_kind, left_category = utils.cap(item_text), "domain", "item"
                        end
                    end
                end
                if not translated_left and pet_happiness then
                    translated_left = character_adapter.render_pet_happiness(left)
                    if translated_left then left_kind = "pattern" end
                end
                if not translated_left and pet_unit and index > 1 then
                    translated_left = npc_adapter.translate_pet_detail(safe_string(left))
                    if translated_left then left_kind = "context" end
                end
                -- Recent allies write the player's current location as a plain
                -- AddLine, without structured zone data. Keep the name row native.
                if social_tooltip and index > 1 and safe_string(left) then
                    local zones = addon_table.zone or {}
                    translated_left = zones[left] or zones[normalized_tooltip_text(left)]
                    if translated_left then
                        left_kind, left_category = "domain", "zone"
                    end
                end
                if not translated_left then
                    if tooltip.uaForeverKind == "micro-button" and index > 1
                        and addon_table.forever_performance_ui then
                        translated_left = addon_table.forever_performance_ui(safe_string(left))
                        if translated_left then left_kind = "pattern" end
                    end
                end
                if not translated_left and not preserve_title then
                    translated_left, _, left_kind, _, _, _, left_provenance =
                        strings.find_ui_translation(left, left_region)
                    if not translated_left and tooltip == _G.SettingsTooltip then
                        translated_left, _, left_kind =
                            translate_settings_option_line(left, left_region)
                    end
                    if not translated_left and index == 1
                        and tooltip.uaForeverKind == "micro-button" then
                        local title = safe_string(left)
                        local base, suffix
                        if title then
                            -- MicroButtonTooltipText colors the binding suffix.
                            -- Preserve its markup and translate only the label.
                            base, suffix = title:match("^(.-)(%s+|c%x%x%x%x%x%x%x%x%(.+%)|r%s*)$")
                            if not base then base, suffix = title:match("^(.-)(%s+%(.+%)%s*)$") end
                        end
                        if base then
                            translated_left, _, left_kind, _, _, _, left_provenance =
                                strings.find_ui_translation(base, left_region)
                            if translated_left then
                                translated_left = translated_left .. suffix
                            end
                        end
                    end
                end
            end
            if not right_stable and not right_cached then
                translated_right, _, right_kind, _, _, _, right_provenance =
                    strings.find_ui_translation(right, right_region)
            end
            if micro_cache and index <= MAX_TOOLTIP_LINES then
                if not left_stable and not left_cached and safe_string(left) then
                    micro_cache[index * 2 - 1] = { source = left, translated = safe_string(translated_left) or false,
                        kind = safe_string(left_kind), provenance = provenance_for_cache(left_provenance) }
                end
                if not right_stable and not right_cached and safe_string(right) then
                    micro_cache[index * 2] = { source = right, translated = safe_string(translated_right) or false,
                        kind = safe_string(right_kind), provenance = provenance_for_cache(right_provenance) }
                end
            end
            if translated_left and translated_left ~= left then
                if set_tooltip_translation(tooltip, left_region, left,
                    translated_left, left_slot or "generic.left:" .. index, left_category, "generic",
                    left_kind, allow_fallback, adjust_layout, nil, nil,
                    left_provenance and left_provenance.source,
                    runtime_flags) then
                    applied = applied + 1
                end
            end
            if translated_right and translated_right ~= right then
                if set_tooltip_translation(tooltip, right_region, right,
                    translated_right, "generic.right:" .. index, nil, "generic",
                    right_kind, allow_fallback, adjust_layout, nil, nil,
                    right_provenance and right_provenance.source,
                    runtime_flags) then
                    applied = applied + 1
                end
            end
        end
    end
    return applied
end

spell_adapter.configure({
    is_secret = is_secret,
    safe_number = safe_number,
    safe_string = safe_string,
    normalized_text = normalized_tooltip_text,
    make_text = make_text,
    tooltip_line = function (...) return tooltip_line(...) end,
    line_region = function (...) return tooltip_line_region(...) end,
    translate_static = function (source, region)
        local translated, _, source_kind = strings.find_ui_translation(
            source, region)
        return translated, source_kind
    end,
    visible_font_strings = function (...)
        return visible_tooltip_font_strings(...)
    end,
    set_translation = set_tooltip_translation,
    rewrite_generic = rewrite_generic_lines,
    max_lines = MAX_TOOLTIP_LINES,
})

item_adapter.configure({
    safe_number = safe_number,
    safe_string = safe_string,
    normalized_text = normalized_tooltip_text,
    capitalize = utils.cap,
    tooltip_line = function (...) return tooltip_line(...) end,
    line_region = function (...) return tooltip_line_region(...) end,
    set_translation = set_tooltip_translation,
    item_name_visible_matches = item_name_visible_matches,
    rewrite_generic = rewrite_generic_lines,
    max_lines = MAX_TOOLTIP_LINES,
})

npc_adapter.configure({
    safe_string = safe_string,
    tooltip_line = function (...) return tooltip_line(...) end,
    begin_tooltip = begin_tooltip,
    set_translation = set_tooltip_translation,
    rewrite_generic = rewrite_generic_lines,
})

local function id_from_guid(guid, allow_object)
    guid = safe_string(guid)
    if not guid then return nil end
    local kind, _, _, _, _, id = strsplit("-", guid)
    if kind == "Creature" or kind == "Vehicle" or (allow_object and kind == "GameObject") then
        return tonumber(id)
    end
end

local function tooltip_key(kind, id)
    return kind .. ":" .. tostring(id)
end

local player_race_keys = {
    Human = "human", Dwarf = "dwarf", NightElf = "nightelf",
    Gnome = "gnome", Orc = "orc", Troll = "troll",
    Scourge = "scourge", Undead = "undead", Tauren = "tauren",
}

local function translate_player_tooltip_identity(tooltip)
    if not tooltip or tooltip.uaForeverShowOriginal then return false end
    local source, region, level, native_race, line_index
    for index = 2, 6 do
        local visible, candidate = tooltip_line(tooltip, "Left", index)
        visible = candidate and safe_string(visible) or nil
        if candidate and visible then
            local claim = runtime.get(candidate)
            local candidate_source = claim and claim.source or visible
            local normalized = normalized_tooltip_text(candidate_source)
            local found_level, found_race
            if normalized then
                found_level, found_race = normalized:match(
                    "^Level ([^ ]+) (.-) %(Player%)$")
            end
            if found_level and found_race then
                source, region = candidate_source, candidate
                level, native_race, line_index = found_level, found_race, index
                break
            end
        end
    end
    if not level or not native_race then return false end
    tooltip.uaForeverReservedFirst = line_index

    local faction_race = addon_table.use("faction_client_db").get_player_name(native_race)
    if faction_race then
        return set_tooltip_translation(tooltip, region, source,
            tooltip_format.player_identity(level, utils.cap(faction_race)),
            "player.identity:" .. line_index, nil, "player-tooltip", nil, false), line_index
    end

    local unit
    if type(tooltip.GetUnit) == "function" then
        local unit_ok, _, value = pcall(tooltip.GetUnit, tooltip)
        unit = unit_ok and safe_string(value) or nil
    end

    local race_key
    if unit and type(_G.UnitRace) == "function" then
        local race_ok, _, race_file = pcall(_G.UnitRace, unit)
        race_file = race_ok and safe_string(race_file) or nil
        if race_file then
            race_key = player_race_keys[race_file]
                or race_file:lower():gsub(" ", "")
        end
    end
    if not race_key then
        race_key = player_race_keys[native_race]
            or native_race:lower():gsub(" ", "")
    end

    local sex = 1
    if unit and type(_G.UnitSex) == "function" then
        local sex_ok, value = pcall(_G.UnitSex, unit)
        if sex_ok and not is_secret(value) and value == 3 then sex = 2 end
    end
    local forms = addon_table.race and addon_table.race[race_key]
    local nominative = forms and forms["н"]
    local translated_race = nominative
        and (nominative.neutral_singular or nominative[sex] or nominative[1])
    if type(translated_race) ~= "string" then return false, line_index end

    return set_tooltip_translation(tooltip, region, source,
        tooltip_format.player_identity(level, utils.cap(translated_race)),
        "player.identity:" .. line_index, nil, "player-tooltip", nil, false), line_index
end

local function translate_player_unit_tooltip(tooltip)
    if not tooltip or type(tooltip.GetUnit) ~= "function"
        or type(_G.UnitIsPlayer) ~= "function" then return false end
    local unit_ok, unit_name, unit = pcall(tooltip.GetUnit, tooltip)
    unit = unit_ok and safe_string(unit) or nil
    if not unit then return false end
    local player_ok, is_player = pcall(_G.UnitIsPlayer, unit)
    if not player_ok or is_secret(is_player) or is_player ~= true then return false end

    local session_name = safe_string(unit_name) or unit
    local key = "player-unit:" .. unit .. ":" .. session_name
    begin_tooltip(tooltip, key)
    tooltip.uaForeverKind = "player"
    local translated, identity_line = translate_player_tooltip_identity(tooltip)
    translated = rewrite_generic_lines(tooltip, nil, identity_line or 2) > 0
        or translated
    if translated then tooltip.uaForeverKey = key end
    return translated
end

local function translate_pet_unit_tooltip(tooltip, key)
    begin_tooltip(tooltip, key)
    tooltip.uaForeverKind = "pet-unit"
    tooltip.uaForeverID = nil
    tooltip.uaForeverReservedFirst = 2
    if tooltip.uaForeverShowOriginal then return false end
    local applied = rewrite_generic_lines(tooltip, nil, 2, false, false) > 0
    if applied then tooltip.uaForeverKey = key end
    return applied
end

local function process(tooltip, data, kind, native_rebuild)
    if not tooltip or is_secret(data) or not data then return end

    local public_guid = safe_string(data.guid)
    local id, is_pet_action
    if kind == "npc" then
        if public_guid and public_guid:match("^Pet%-") then
            return translate_pet_unit_tooltip(tooltip, "pet-unit:" .. public_guid)
        end
        id = safe_number(data.uaForeverID) or id_from_guid(public_guid)
        if not id and tooltip.GetUnit then
            local unit_ok, _, unit = pcall(tooltip.GetUnit, tooltip)
            unit = unit_ok and safe_string(unit) or nil
            id = unit and utils.npc_id_from_unit_id(unit)
        end
    elseif kind == "object" then
        id = safe_number(data.uaForeverID) or id_from_guid(data.guid, true) or safe_number(data.id)
    elseif kind == "spell" then
        id, is_pet_action = spell_adapter.resolve_structured_spell_id(tooltip, data)
    elseif kind == "aura" then
        -- Only public IDs already present in Blizzard's structured aura data
        -- may identify an aura. ShowAuraTooltip receives AuraData.spellId,
        -- while its generated TooltipData exposes id/spellID.
        -- safe_number rejects secret values before they can be cached.
        id = safe_number(data.spellId)
        if not id then id = safe_number(data.spellID) end
        if not id then id = safe_number(data.id) end
    else
        id = safe_number(data.id) or safe_number(data.itemID)
            or safe_number(data.spellID) or safe_number(data.questID)
    end
    -- Player GUIDs have no NPC entry. Translate their rendered unit tooltip
    -- during the Unit post-call so a frequently refreshed player frame does
    -- not alternate between native and deferred translated text.
    if kind == "npc" and not id and public_guid
        and public_guid:match("^Player%-") then
        begin_tooltip(tooltip, "player:" .. public_guid)
        tooltip.uaForeverKind = "player"
        local translated, identity_line = translate_player_tooltip_identity(tooltip)
        translated = rewrite_generic_lines(tooltip, nil, identity_line or 2) > 0
            or translated
        if translated then tooltip.uaForeverKey = "player:" .. public_guid end
        return translated
    end
    if not id then
        if kind == "spell" and is_pet_action then
            begin_tooltip(tooltip, "pet-action")
            tooltip.uaForeverKind = "spell"
            local translated = spell_adapter.add_structured_pet_action(
                tooltip, data)
            scheduler.cancel("tooltip:" .. tostring(tooltip))
            scheduler.cancel("tooltip-late:" .. tostring(tooltip))
            return translated
        end
        if kind == "object" then
            if not tooltip.uaForeverSessionKey then begin_tooltip(tooltip, "generic") end
            tooltip.uaForeverKind = "object"
            local translated = translate_object_tooltip_title(tooltip)
            return quest_adapter.translate_embedded(tooltip) or translated
        end
        return
    end

    local key = tooltip_key(kind, id)
    if kind == "item" then
        local item_instance = safe_string(data.guid)
            or safe_string(data.hyperlink)
        if item_instance then key = "item:" .. item_instance end
    end
    local started = begin_tooltip(tooltip, key,
        native_rebuild == true and kind ~= "item")
    tooltip.uaForeverKind = kind
    tooltip.uaForeverID = id
    if kind == "item" or kind == "spell" or kind == "aura" then
        -- Retain the native rows and full item link even when Shift prevents
        -- the first write. An ID alone cannot rebuild structured descriptions.
        local native = native_tooltip_data[tooltip]
        if not native then
            native = {}
            native_tooltip_data[tooltip] = native
        end
        native.data, native.kind, native.id = data, kind, id
        native.generation = tooltip.uaForeverGeneration
    end
    local translated = false
    if kind == "item" then
        local count_ok, line_count = pcall(tooltip.NumLines, tooltip)
        line_count = count_ok and safe_number(line_count) or nil
        local cache_valid = not started and native_rebuild == true
            and line_count and tooltip.uaForeverItemLineCount == line_count
            and reapply_cached_surface(tooltip, true)
        if cache_valid then
            translated = true
        else
            local result = item_adapter.add(tooltip, data, id)
            translated = type(result) == "table" and result.applied == true
                or result == true
            tooltip.uaForeverItemLineCount = line_count
        end
    elseif kind == "spell" then
        translated = spell_adapter.add_structured_spell(tooltip, data)
    elseif kind == "aura" then
        translated = spell_adapter.add_structured_aura(tooltip, data)
    elseif kind == "npc" then
        translated = npc_adapter.add(tooltip, id)
        translated = quest_adapter.translate_embedded(tooltip) or translated
    elseif kind == "quest" then
        -- Diagnostic existence checks must not render every quest paragraph
        -- before the adapter renders the same record again.
        if options.account and options.account.dev_mode then
            local entry = entries.get_entry("quest", id, 1)
            dev_log.record_id("quests", id, data.title, entry ~= nil)
        end
        translated = quest_adapter.add(tooltip, id, data.uaForeverSkipTitle, data)
    elseif kind == "object" then
        dev_log.record_id("objects", id, data.name, false)
        translated = translate_object_tooltip_title(tooltip)
        translated = quest_adapter.translate_embedded(tooltip) or translated
    end
    if kind == "spell" then
        scheduler.cancel("tooltip:" .. tostring(tooltip))
        scheduler.cancel("tooltip-late:" .. tostring(tooltip))
    end
    if translated then tooltip.uaForeverKey = key end
    local should_auto_scan = options.account and options.account.auto_scan_content
        and (kind == "item" or kind == "spell" or kind == "aura")
    if should_auto_scan and kind == "item" then
        if tooltip.uaForeverAutoScanItemKey == key then
            should_auto_scan = false
        else
            tooltip.uaForeverAutoScanItemKey = key
        end
    end
    if should_auto_scan then
        local missing_entry = kind == "item"
            and not item_client_db.has_translation(id)
            or kind == "spell"
                and not spell_client_db.has_spell_translation(id)
            or kind == "aura"
                and not spell_client_db.has_aura_translation(id)
        local capture_id = id
        if missing_entry or kind == "aura" then
            auto_scan.capture_tooltip(tooltip, kind, capture_id, missing_entry)
        end
        local generation = tooltip.uaForeverGeneration
        scheduler.request("auto-tooltip:" .. tostring(tooltip), generation, function ()
            local ok, shown = pcall(tooltip.IsShown, tooltip)
            if ok and shown and tooltip.uaForeverGeneration == generation then
                auto_scan.capture_tooltip(tooltip, kind, capture_id, missing_entry)
            end
        end, 0.15, tooltip)
    end
    return translated
end

local function tooltip_work_enabled(kind)
    local scopes = { item="item-tooltips", spell="spell-tooltips", aura="target-auras",
        npc="npc-tooltips", ["pet-unit"]="npc-tooltips", quest="quest-tooltips", object="object-tooltips",
        settings="settings", ["character-currency"]="character" }
    return not options.work_enabled or options.work_enabled(scopes[kind] or "tooltips")
end

local function safe_process(tooltip, data, kind, native_rebuild)
    if not tooltip_work_enabled(kind) then return false end
    if kind == "quest" and type(data) == "table" and not is_secret(data)
        and data.uaForeverMapPin then
        if not options.is_bilingual_tooltip() then
            local ok, result = pcall(tooltips.process_quest_pin, tooltip, data)
            if not ok then
                dev_log.issue("Forever tooltip quest pin", tostring(result))
                return false
            end
            return result == true
        end
        quest_pin_cache[tooltip] = nil
        tooltip.uaForeverQuestPinOwner = nil
        native_rebuild = true
    end
    local profile_started = kind == "item" and runtime.tooltip_profile_active
        and runtime.tooltip_profile_begin()
    local ok, result = pcall(process, tooltip, data, kind, native_rebuild)
    if profile_started then runtime.tooltip_profile_end("item.pipeline", profile_started, tooltip) end
    if not ok then
        dev_log.issue("Forever tooltip " .. tostring(kind), tostring(result))
        return false
    end
    return result == true
end

tooltips.process_quest_pin = function (tooltip, data)
    if not tooltip or not options.can_translate("translate_quest") then return false end
    if options.is_bilingual_tooltip() then
        quest_pin_cache[tooltip] = nil
        tooltip.uaForeverQuestPinOwner = nil
        local ok, result = pcall(process, tooltip, data, "quest", true)
        if not ok then dev_log.issue("Forever tooltip quest pin", tostring(result)) end
        return ok and result == true
    end
    local owner_ok, owner = pcall(tooltip.GetOwner, tooltip)
    if not owner_ok or is_secret(owner) or owner ~= data.uaForeverMapPin then return false end
    local id = safe_number(data.id)
    local count_ok, count = pcall(tooltip.NumLines, tooltip)
    count = count_ok and safe_number(count) or nil
    if not id or not count or count > MAX_TOOLTIP_LINES then return false end
    local cached = quest_pin_cache[tooltip]
    sync_tooltip_original_state(tooltip)
    local names_enabled = options.translate_name("quest")
    local fonts_enabled = options.can_translate("override_system_fonts")
    local name_section = not options.section_enabled or options.section_enabled("quest_names")
    local text_section = not options.section_enabled or options.section_enabled("quest_text")
    local reusable = cached and cached.owner == owner and cached.id == id
        and cached.count == count and cached.generation == tooltip.uaForeverGeneration
        and cached.show_original == tooltip.uaForeverShowOriginal
        and cached.names_enabled == names_enabled
        and cached.fonts_enabled == fonts_enabled
        and cached.name_section == name_section and cached.text_section == text_section
        and tooltip.uaForeverSessionKey == tooltip_key("quest", id)
    if reusable then
        for _, row in ipairs(cached.rows) do
            local current, region = tooltip_line(tooltip, row.side, row.index)
            current = safe_string(current)
            if region ~= row.region or current ~= row.source
                and current ~= row.translated and current ~= row.name_original
                or row.claim and runtime.get(region) ~= row.claim then
                reusable = false
                break
            end
        end
    end
    if reusable then
        local applied = false
        for _, row in ipairs(cached.rows) do
            if row.claim then
                local current = safe_string(tooltip_line(tooltip, row.side, row.index))
                local ok = runtime.show_original(row.region, tooltip.uaForeverShowOriginal)
                applied = ok or applied
                -- Native rebuilds also reset geometry. Retain the layout
                -- adjustment for native writes, but skip it on duplicate hooks.
                if ok and current == row.source and not tooltip.uaForeverShowOriginal
                    and runtime.allowed(row.claim) and row.claim.after_apply then
                    pcall(row.claim.after_apply, row.region, row.source)
                end
            end
        end
        layout.fit_quest_pin_tooltip(tooltip)
        return applied
    end
    tooltip.uaForeverQuestPinOwner = owner
    -- A changed row/quest starts a fresh claim set. An unchanged native
    -- rebuild retains the set through OnTooltipCleared and takes the path above.
    local ok, result = pcall(process, tooltip, data, "quest", true)
    if not ok then
        quest_pin_cache[tooltip] = nil
        tooltip.uaForeverQuestPinOwner = nil
        dev_log.issue("Forever tooltip quest pin", tostring(result))
        return false
    end
    local rows = {}
    for index = 1, count do
        for _, side in ipairs({ "Left", "Right" }) do
            local current, region = tooltip_line(tooltip, side, index)
            local claim = region and runtime.get(region)
            rows[#rows + 1] = {
                side = side, index = index, region = region, claim = claim,
                source = claim and claim.source or safe_string(current),
                translated = claim and claim.translated,
                name_original = claim and claim.name_original,
            }
        end
    end
    quest_pin_cache[tooltip] = { owner = owner, id = id, count = count,
        generation = tooltip.uaForeverGeneration, rows = rows,
        show_original = tooltip.uaForeverShowOriginal, names_enabled = names_enabled,
        fonts_enabled = fonts_enabled,
        name_section = name_section, text_section = text_section }
    scheduler.cancel("tooltip:" .. tostring(tooltip))
    scheduler.cancel("tooltip-late:" .. tostring(tooltip))
    tooltip.uaForeverUpdateBudget = 0
    layout.fit_quest_pin_tooltip(tooltip)
    return result == true
end

quest_adapter.configure({
    safe_number = safe_number,
    safe_string = safe_string,
    normalized_text = normalized_tooltip_text,
    make_text = make_text,
    tooltip_line = function (...) return tooltip_line(...) end,
    set_translation = set_tooltip_translation,
    rewrite_generic = rewrite_generic_lines,
    process = safe_process,
    begin_session = begin_tooltip,
    session_key = tooltip_key,
    cancel_finalize = function (tooltip)
        scheduler.cancel("tooltip:" .. tostring(tooltip))
        scheduler.cancel("tooltip-late:" .. tostring(tooltip))
    end,
    max_lines = MAX_TOOLTIP_LINES,
})

tooltips.refresh_quest_reward = function (tooltip, button, force)
    if not tooltip or not button or button.objectType ~= "item"
        or type(button.GetID) ~= "function" then return end
    local quest_frame = _G.QuestInfoFrame
    local getter = quest_frame and quest_frame.questLog
        and _G.GetQuestLogItemLink or _G.GetQuestItemLink
    if type(getter) ~= "function" then return end
    local index_ok, index = pcall(button.GetID, button)
    if not index_ok or not safe_number(index) then return end
    local link_ok, link = pcall(getter, button.type, index)
    link = link_ok and safe_string(link) or nil
    if not link then return end
    local id = safe_number(utils.item_id_from_link(link))
    if not id or not item_client_db.has_translation(id) then return end
    local source = tooltip_line(tooltip, "Left", 1)
    local english = item_client_db.get_english_name(id)
    if not force and source ~= english then return end
    safe_process(tooltip, { itemID = id, hyperlink = link }, "item")
end

talent_adapter.configure({
    safe_number = safe_number,
    safe_string = safe_string,
    normalized_text = normalized_tooltip_text,
    make_text = make_text,
    tooltip_line = function (...) return tooltip_line(...) end,
    translate_static = function (source, region)
        local translated = strings.find_ui_translation(source, region)
        return translated
    end,
    begin_tooltip = begin_tooltip,
    set_translation = set_tooltip_translation,
    queue_instruction_layout = function (tooltip) return queue_instruction_layout(tooltip) end,
    finish_instruction_layout = finish_instruction_layout,
    max_lines = MAX_TOOLTIP_LINES,
})

if type(profession_recipe_adapter.configure_tooltip) == "function" then
    profession_recipe_adapter.configure_tooltip({
        tooltip_line = function (...) return tooltip_line(...) end,
        begin_tooltip = begin_tooltip,
        set_translation = set_tooltip_translation,
    })
end

map_adapter.configure({
    safe_string = safe_string,
    is_secret = is_secret,
    make_text = make_text,
    tooltip_line = function (...) return tooltip_line(...) end,
    begin_tooltip = begin_tooltip,
    set_translation = set_tooltip_translation,
})

local function is_minimap_tooltip(tooltip)
    if not tooltip or tooltip ~= _G.GameTooltip then return false end
    -- Tracking markers use UIParent as owner. Read the already rendered
    -- tooltip data rather than querying the minimap or inferring from text.
    local types = _G.Enum and _G.Enum.TooltipDataType
    if types and types.MinimapMouseover then
        local ok, kind = pcall(function ()
            local data = tooltip:GetPrimaryTooltipData()
            if not is_secret(data) and type(data) == "table" then return data.type end
        end)
        if ok and safe_number(kind) == types.MinimapMouseover then return true end
    end
    local owner_ok, owner = pcall(function () return tooltip:GetOwner() end)
    if owner_ok and not is_secret(owner) and owner
        and owner ~= _G.UIParent and owner ~= _G.WorldFrame then
        if owner == _G.GameTimeFrame then return false end
        return map_adapter.is_minimap_frame(owner)
    end
    -- Fixed controls such as the zoom buttons also anchor to UIParent.
    local focus
    if type(_G.GetMouseFocus) == "function" then
        local ok, value = pcall(_G.GetMouseFocus)
        if ok and not is_secret(value) then focus = value end
    end
    if not focus and type(_G.GetMouseFoci) == "function" then
        local ok, values = pcall(_G.GetMouseFoci)
        if ok and not is_secret(values) and type(values) == "table"
            and not is_secret(values[1]) then
            focus = values[1]
        end
    end
    return map_adapter.is_minimap_frame(focus)
end

local function tooltip_title_parts(source)
    local prefix, title = "", source
    while type(title) == "string" do
        local texture = title:match("^(|T.-|t)")
        if not texture then break end
        prefix = prefix .. texture
        title = title:sub(#texture + 1)
    end
    return prefix, title
end

local function world_cursor_owner(tooltip)
    if not tooltip or type(tooltip.GetOwner) ~= "function" then return false end
    local ok, owner = pcall(tooltip.GetOwner, tooltip)
    return ok and not is_secret(owner)
        and (owner == _G.UIParent or owner == _G.WorldFrame)
end

local function public_frame_name(frame)
    if not frame or is_secret(frame) then return nil end
    for _, method in ipairs({ "GetDebugName", "GetName" }) do
        local ok_method, callback = pcall(function () return frame[method] end)
        if ok_method and type(callback) == "function" then
            local ok, value = pcall(callback, frame)
            value = ok and safe_string(value) or nil
            if value then return value end
        end
    end
end

-- UnitAura has its own structured tooltip type, but public aura surfaces can
-- also rebuild through method hooks. Secure target-frame AuraButtonTooltip is
-- intentionally outside both this owner lookup and addon callbacks.
local function aura_tooltip_context(tooltip)
    if not tooltip or is_secret(tooltip) then return nil end
    local marked = tooltip.uaForeverAuraTooltip == true
    local marked_unit = marked and tooltip.uaForeverAuraUnit or nil
    if marked_unit and marked_unit ~= "unknown" then
        return marked_unit
    end
    if type(tooltip.GetOwner) ~= "function" then
        return marked and "unknown" or nil
    end
    local owner_ok, owner = pcall(tooltip.GetOwner, tooltip)
    if not owner_ok or not owner or is_secret(owner) then
        return marked and "unknown" or nil
    end
    for _ = 1, 10 do
        local name = public_frame_name(owner)
        if owner == _G.BuffFrame or owner == _G.DebuffFrame
            or name and (name:find("BuffFrame", 1, true)
                or name:find("DebuffFrame", 1, true)) then
            return "player"
        end
        if name and (name:find(".AuraContainer", 1, true)
            or name:find(".Auras", 1, true)) then
            return "unit"
        end
        if type(owner.GetParent) ~= "function" then break end
        local parent_ok, parent = pcall(owner.GetParent, owner)
        if not parent_ok or is_secret(parent) or not parent or parent == owner then
            break
        end
        owner = parent
    end
    return marked and "unknown" or nil
end

local function mark_aura_tooltip(tooltip)
    local context = aura_tooltip_context(tooltip) or "unknown"
    tooltip.uaForeverAuraTooltip = true
    tooltip.uaForeverAuraUnit = context
    return context
end

local function capture_world_tooltip(tooltip, line_count)
    if tooltip ~= _G.GameTooltip or not options.account
        or not options.account.auto_scan_content then return end
    if tooltip.uaForeverKind ~= "object" then
        if line_count ~= 1 or not world_cursor_owner(tooltip) then return end
    end
    local visible, region = tooltip_line(tooltip, "Left", 1)
    local claim = region and runtime.get(region)
    if claim and claim.owner ~= "object-tooltip"
        and claim.owner ~= "zone-tooltip" then return end
    local source = claim and claim.source or visible
    source = safe_string(source)
    visible = safe_string(visible)
    if not source or not visible then return end
    local _, title = tooltip_title_parts(source)
    local _, shown_title = tooltip_title_parts(visible)
    auto_scan.record_world_tooltip(title, shown_title, {
        owner = claim and claim.owner or "object-tooltip",
        slot = claim and claim.slot or "object.name",
        surface = "GameTooltip",
    })
end

translate_object_tooltip_title = function (tooltip)
    if not tooltip or tooltip.uaForeverShowOriginal then return false end
    if tooltip.uaForeverKind ~= "object" then return false end
    local source, region = tooltip_line(tooltip, "Left", 1)
    source = safe_string(source)
    if not region or not source then return false end
    local prefix, title = tooltip_title_parts(source)
    local translated = addon_table.translate_object_name
        and addon_table.translate_object_name(title)
    local slot, owner = "object.name", "object-tooltip"
    if translated then
        if not options.can_translate("translate_other_tooltips") then return false end
    else
        translated = addon_table.zone and addon_table.zone[title]
        if not translated or not options.can_translate("translate_zone") then
            return false
        end
        slot, owner = "zone.name", "zone-tooltip"
    end
    if type(translated) ~= "string" or translated == source then return false end
    if not tooltip.uaForeverSessionKey then begin_tooltip(tooltip, "generic") end
    local applied = set_tooltip_translation(tooltip, region, source,
        prefix .. utils.cap(translated), slot, nil, owner)
    if applied then tooltip.uaForeverReservedFirst = 2 end
    return applied
end

local function prepare_talent_tooltip_hooks()
    hooks.region(_G.TalentFrameBaseMixin, "AddConditionsToTooltip",
        talent_adapter.translate_quest_conditions)
    hooks.once("talent-tooltip-created", function ()
        if not _G.EventRegistry or type(_G.EventRegistry.RegisterCallback) ~= "function" then return false end
        _G.EventRegistry:RegisterCallback("TalentDisplay.TooltipCreated",
            profile_callback("event:TalentDisplay.TooltipCreated", function (...)
                if tooltip_work_enabled("spell") then return talent_adapter.translate(...) end
            end), tooltips)
        return true
    end)
end

local function prepare_map_surface_hooks()
    quest_adapter.prepare()
    map_adapter.prepare_minimap_buttons(hooks)
    hooks.region(_G.FlightMap_ZoneSummaryDataProvider, "CheckMouse",
        map_adapter.translate_flight_map)
    hooks.global("TaxiNodeOnButtonEnter", map_adapter.translate_taxi_node)
    hooks.region(_G.ContainerFramePortraitButtonMixin, "OnEnter",
        map_adapter.translate_bag_portrait)
    hooks.global("CommunitiesGuildNewsButton_OnEnter",
        map_adapter.translate_guild_news)
    hooks.region(_G.AdventureMap_ZoneSummaryPinMixin, "OnMouseEnter",
        map_adapter.translate_adventure_pin)
    prepare_talent_tooltip_hooks()
end

local function reset_tooltip(self)
    finish_instruction_layout(self)
    layout.restore_tooltip_rows(self)
    quest_pin_cache[self] = nil
    native_tooltip_data[self] = nil
    appearance_tooltip_data[self] = nil
    owned_ui_state[self] = nil
    micro_translation_cache[self] = nil
    tooltip_session.reset(self, function (region)
        character_stat_line_heights[region] = nil
    end)
    tooltip_font_strings[self] = nil
end

local function object_is_font_string(region)
    if is_secret(region) or not region then return false end
    local ok, object_type = pcall(function ()
        local getter = region.GetObjectType
        if is_secret(getter) or type(getter) ~= "function" then return nil end
        return getter(region)
    end)
    return ok and not is_secret(object_type) and object_type == "FontString"
end

visible_tooltip_font_strings = function (tooltip)
    local cached = tooltip_font_strings[tooltip]
    if cached then
        runtime.metric("tooltip_tree_cache_hits", tooltip,
            tooltip.uaForeverGeneration)
        return cached
    end
    runtime.metric("tooltip_tree_cache_misses", tooltip,
        tooltip.uaForeverGeneration)

    local result = {}
    local seen = {}

    local function visit(frame, depth)
        if is_secret(frame) or not frame or seen[frame] or depth > 4 then return end
        seen[frame] = true
        runtime.metric("ui_tree_nodes", tooltip, tooltip.uaForeverGeneration)

        if frame.GetRegions then
            local ok_regions, regions = pcall(function () return { frame:GetRegions() } end)
            if ok_regions then
                for _, region in ipairs(regions) do
                    if object_is_font_string(region) then
                        local shown_ok, shown = pcall(region.IsShown, region)
                        if shown_ok and not is_secret(shown) and shown then
                            result[#result + 1] = region
                        end
                    end
                end
            end
        end

        if frame.GetChildren then
            local ok_children, children = pcall(function () return { frame:GetChildren() } end)
            if ok_children then
                for _, child in ipairs(children) do
                    if not is_secret(child) then
                        local shown_ok, shown = pcall(function () return child:IsShown() end)
                        if shown_ok and not is_secret(shown) and shown then
                            visit(child, depth + 1)
                        end
                    end
                end
            end
        end
    end

    visit(tooltip, 1)
    tooltip_font_strings[tooltip] = result
    return result
end

tooltip_line_region = function (tooltip, side, index)
    local region
    local getter_name = side == "Right" and "GetRightLine" or "GetLeftLine"
    local getter_ok, getter = pcall(function () return tooltip[getter_name] end)
    if getter_ok and type(getter) == "function" then
        local line_ok, candidate = pcall(getter, tooltip, index)
        if line_ok and not is_secret(candidate) and candidate then
            region = candidate
        end
    end
    if not region and tooltip.GetName then
        local ok_name, name = pcall(tooltip.GetName, tooltip)
        name = ok_name and safe_string(name) or nil
        if name then
            region = _G[name .. "Text" .. side .. tostring(index)]
            if is_secret(region) then region = nil end
            if region then
                runtime.metric("global_tooltip_line_fallbacks", tooltip,
                    tooltip.uaForeverGeneration)
            end
        end
    end

    return region
end

tooltip_line = function (tooltip, side, index, allow_hidden)
    local region = tooltip_line_region(tooltip, side, index)
    if region then
        runtime.metric("native_tooltip_line_hits", tooltip,
            tooltip.uaForeverGeneration)
    end

    if region and not allow_hidden then
        local method_ok, is_shown = pcall(function () return region.IsShown end)
        if method_ok and not is_secret(is_shown) and type(is_shown) == "function" then
            local shown_ok, shown = pcall(is_shown, region)
            if not shown_ok or is_secret(shown) or shown ~= true then region = nil end
        end
    end

    -- Some Forever/Camelot aura tooltips use anonymous FontStrings instead
    -- of the traditional GameTooltipTextLeftN globals. Resolve those visible
    -- regions by their rendered order so ID-backed translations can still be
    -- written without reading or comparing secret aura text.
    if not region and side == "Left" then
        region = visible_tooltip_font_strings(tooltip)[index]
        if is_secret(region) then region = nil end
        if region then
            runtime.metric("tree_tooltip_line_fallbacks", tooltip,
                tooltip.uaForeverGeneration)
        end
    end
    if not region then return nil, region end
    local ok_text, text = pcall(function ()
        local getter = region.GetText
        if is_secret(getter) or type(getter) ~= "function" then return nil end
        return getter(region)
    end)
    if not ok_text then return nil, region end
    runtime.metric("regions_read", tooltip, tooltip.uaForeverGeneration)
    return text, region
end

do
    local barber_ui = addon_table.use("barber_ui")
    if type(barber_ui.configure) == "function" then
        barber_ui.configure({ line = tooltip_line,
            clear_line_cache = function (tooltip) tooltip_font_strings[tooltip] = nil end })
    end
end

tooltips.inspect = function (tooltip, limit)
    if not tooltip then return {} end
    local ok_count, count = pcall(tooltip.NumLines, tooltip)
    count = ok_count and safe_number(count) or nil
    count = math.min(count or MAX_TOOLTIP_LINES, safe_number(limit) or 12,
        MAX_TOOLTIP_LINES)
    local result = {}
    for index = 1, count do
        for _, side in ipairs({ "Left", "Right" }) do
            local visible, region = tooltip_line(tooltip, side, index)
            local claim = region and runtime.get(region)
            if is_secret(visible) then visible = nil end
            if type(visible) == "string" and visible ~= "" or claim then
                result[#result + 1] = {
                    index = index, side = side,
                    visible = type(visible) == "string" and visible or nil,
                    owner = claim and claim.owner or nil,
                    slot = claim and claim.slot or nil,
                    source = claim and not is_secret(claim.source)
                        and claim.source or nil,
                    translated = claim and not is_secret(claim.translated)
                        and claim.translated or nil,
                }
            end
        end
    end
    return result
end

feedback_adapter.configure({
    begin_tooltip = begin_tooltip,
    tooltip_line = tooltip_line,
})

local comparison = comparison_adapter.install({
    begin_tooltip = begin_tooltip,
    hooks = hooks,
    is_secret = is_secret,
    item_adapter = item_adapter,
    item_name_visible_matches = item_name_visible_matches,
    MAX_TOOLTIP_LINES = MAX_TOOLTIP_LINES,
    options = options,
    rewrite_generic_lines = rewrite_generic_lines,
    runtime = runtime,
    safe_number = safe_number,
    safe_string = safe_string,
    set_tooltip_translation = set_tooltip_translation,
    strings = strings,
    tooltip_catalog = tooltip_catalog,
    tooltip_line = tooltip_line,
})
local bootstrap_comparison_translation = comparison.bootstrap
local comparison_manager_owns = comparison.comparison_manager_owns
local each_shopping_tooltip = comparison.each
local translate_comparison_fallback_once = comparison.fallback_once
local install_comparison_text_guards = comparison.install_text_guards
local is_shopping_tooltip = comparison.is_shopping
local mark_managed_comparison = comparison.mark_managed
local prepare_comparison_manager = comparison.prepare_manager
local reapply_comparison_claims = comparison.reapply
local translate_shopping_tooltip = comparison.translate

local function refresh_loot_item_tooltip(tooltip, slot)
    slot = safe_number(slot)
    if not slot or not tooltip_work_enabled("item")
        or type(_G.GetLootSlotLink) ~= "function"
        or type(tooltip.GetPrimaryTooltipData) ~= "function" then return end
    local shown_ok, shown = pcall(tooltip.IsShown, tooltip)
    if not shown_ok or is_secret(shown) or not shown then return end
    local link_ok, link = pcall(_G.GetLootSlotLink, slot)
    link = link_ok and safe_string(link) or nil
    local id = link and safe_number(utils.item_id_from_link(link))
    if not id then return end
    local data_ok, data = pcall(tooltip.GetPrimaryTooltipData, tooltip)
    if not data_ok or is_secret(data) or type(data) ~= "table" then return end
    local data_id = safe_number(data.id) or safe_number(data.itemID)
    if data_id and data_id ~= id then return end
    -- SetLootItem has finished all native writes. Resolve the full loot link
    -- even when its Item post-call did not expose an ID, and retain the real
    -- structured rows so a later Shift refresh never has to guess them.
    local item_data = {}
    for key, value in pairs(data) do item_data[key] = value end
    item_data.id, item_data.hyperlink = id, link
    sync_tooltip_original_state(tooltip)
    -- This is a completed display, like the manual Shift refresh, rather than
    -- another native post-call. Do not accept a partially populated row cache
    -- as proof that every final item line has already been translated.
    safe_process(tooltip, item_data, "item")
    reapply_cached_surface(tooltip)
    layout.fit_item_tooltip(tooltip)
    each_shopping_tooltip(function (shopping)
        local ok, visible = pcall(shopping.IsShown, shopping)
        if not ok or is_secret(visible) or not visible then return end
        sync_tooltip_original_state(shopping)
        -- Use the same completed-surface recovery as releasing Shift. Loot's
        -- OnUpdate repeats SetLootItem while the mouse stays over the row.
        if not shopping.uaForeverShowOriginal
            and not reapply_comparison_claims(shopping) then
            translate_shopping_tooltip(shopping)
        end
        layout.fit_item_tooltip(shopping)
    end)
end

local function translate_cursor_tooltip_title(tooltip, native)
    native = safe_string(native)
    if tooltip ~= _G.GameTooltip or not native or tooltip.uaForeverKind
        and tooltip.uaForeverKind ~= "object" then return false end
    local source, region = tooltip_line(tooltip, "Left", 1)
    if source ~= native or not region then return false end
    local line_count_ok, line_count = pcall(tooltip.NumLines, tooltip)
    if not line_count_ok or safe_number(line_count) ~= 1 then return false end
    if native:find("\n", 1, true) then return false end
    local prefix, title = tooltip_title_parts(native)
    -- UI labels with these names must reach their own surface translator.
    if (title == "Chest" or title == "Back") and tooltip.uaForeverKind ~= "object"
        and not world_cursor_owner(tooltip) then return false end

    local translated, slot, category, owner
    if addon_table.zone and addon_table.zone[title] then
        if not options.can_translate("translate_zone") then return false end
        translated = addon_table.zone[title]
        slot, owner = "zone.name", "zone-tooltip"
    elseif addon_table.translate_object_name
        and addon_table.translate_object_name(title) then
        if not options.can_translate("translate_other_tooltips") then return false end
        translated = addon_table.translate_object_name(title)
        slot, owner = "object.name", "object-tooltip"
    else
        for _, kind in ipairs({ "item", "spell", "quest" }) do
            translated = entries.lookup_name(kind, title)
            if translated then
                slot, category, owner = kind .. ".name", kind,
                    kind .. "-tooltip"
                break
            end
        end
        if not translated and options.can_translate("translate_other_tooltips") then
            translated = entries.get_glossary_text(title)
            slot, owner = "cursor.name", "cursor-tooltip"
        end
    end
    if type(translated) ~= "string" or translated == native then return false end
    if not tooltip.uaForeverSessionKey then begin_tooltip(tooltip, "generic") end
    return set_tooltip_translation(tooltip, region, native,
        prefix .. utils.cap(translated),
        slot, category, owner)
end

-- Forever uses one display style for every tooltip: replace known visible
-- FontStrings in place. Domain post-calls run after Blizzard has populated the
-- tooltip, while this generic pass covers ordinary SetText tooltips.
local function translate_trainer_tooltip(tooltip, data)
    if tooltip.uaForeverShowOriginal then return false end
    local handled, applied = spell_adapter.add_trainer(tooltip, data)
    if not handled then
        applied = rewrite_generic_lines(tooltip) > 0
    end
    if applied then tooltip.uaForeverKey = tooltip.uaForeverSessionKey end
    return applied
end

local function current_appearance_tooltip(tooltip)
    local appearance = appearance_tooltip_data[tooltip]
    if not appearance or tooltip.uaForeverKind ~= "appearance"
        or tooltip.uaForeverGeneration ~= appearance.generation then return end
    local ok, owner = pcall(function () return tooltip:GetOwner() end)
    if ok and not is_secret(owner) and owner == appearance.owner then return appearance end
end

local function translate_appearance_tooltip(tooltip, appearance)
    return rewrite_generic_lines(tooltip, nil, 1, nil, false, nil, nil,
        { appearance = appearance }) > 0
end

local function complete_appearance_tooltip(_, tooltip, sources, primary_id, selected_index,
    _show_use_error, artifact)
    if not tooltip or is_secret(tooltip) or tooltip ~= _G.GameTooltip
        or not tooltip_work_enabled("appearance") then return end
    local ok, owner = pcall(function () return tooltip:GetOwner() end)
    if not ok or is_secret(owner) or not owner then return end
    local transmog = addon_table.use("transmog_ui")
    local appearance = transmog.appearance_names(sources, primary_id, selected_index, artifact)
    if not appearance then return end
    begin_tooltip(tooltip, "appearance:" .. tostring(owner))
    tooltip.uaForeverKind = "appearance"
    appearance.owner, appearance.generation = owner, tooltip.uaForeverGeneration
    appearance_tooltip_data[tooltip] = appearance
    -- The wardrobe event runs after its final Show, including source cycling.
    tooltip.uaForeverUpdateBudget = nil
    scheduler.cancel("tooltip:" .. tostring(tooltip))
    scheduler.cancel("tooltip-late:" .. tostring(tooltip))
    if not tooltip.uaForeverShowOriginal and translate_appearance_tooltip(tooltip, appearance) then
        layout.fit_current_tooltip(tooltip)
    end
end

local function translate_generic_tooltip_content(tooltip)
    if not tooltip then return end
    note_tooltip_event(tooltip, "finalize")
    if not tooltip.uaForeverSessionKey then begin_tooltip(tooltip, "generic") end
    local calendar = addon_table.use("calendar_ui")
    if calendar.translate_tooltip and calendar.translate_tooltip(tooltip) then return true end
    if tooltip.uaForeverShowOriginal or tooltip.uaForeverKind == "questie" then return end
    if tooltip.uaForeverKind == "appearance" then
        local appearance = current_appearance_tooltip(tooltip)
        if appearance then translate_appearance_tooltip(tooltip, appearance) end
        return
    end
    if tooltip.uaForeverKind == "profession-recipe" then
        if type(profession_recipe_adapter.refresh_tooltip) == "function" then
            profession_recipe_adapter.refresh_tooltip(tooltip)
        end
        return
    end
    if tooltips.is_micro_button_tooltip
        and tooltips.is_micro_button_tooltip(tooltip) then
        tooltip.uaForeverKind = "micro-button"
        rewrite_generic_lines(tooltip, nil, 1, nil, false, nil, nil,
            { reapply_cached = true })
        return
    end
    if tooltip.uaForeverKind == "character-currency" then
        rewrite_generic_lines(tooltip, nil, 1)
        return
    end
    if tooltip.uaForeverKind == "pet-happiness" then
        rewrite_generic_lines(tooltip, nil, 1, false, false, nil, nil,
            { pet_happiness = true })
        return
    end
    if tooltip.uaForeverKind == "pet-unit" then
        rewrite_generic_lines(tooltip, nil, 2, false, false)
        return
    end
    if tooltip.uaForeverKind == "equipment-set" then
        rewrite_generic_lines(tooltip, nil, 1, false, false)
        return
    end
    if tooltip.uaForeverQuestPinOwner then
        tooltips.process_quest_pin(tooltip, { id = tooltip.uaForeverID,
            uaForeverMapPin = tooltip.uaForeverQuestPinOwner })
        return
    end
    if is_shopping_tooltip(tooltip) then
        translate_shopping_tooltip(tooltip)
        return
    end

    -- A restricted aura without a public ID must remain entirely native.
    if tooltip.uaForeverAuraTooltip == true
        and tooltip.uaForeverKind ~= "aura" then return end

    -- Empty equipment slots are translated synchronously when ItemUtil has
    -- finished rebuilding their tooltip. A deferred generic pass can otherwise
    -- rewrite the one-line tooltip again after it has been shown.
    if tooltip.uaForeverKind == "empty-bag-slot"
        or tooltip.uaForeverKind == "equipment-slot"
        or tooltip.uaForeverKind == "character-stat" then return end

    -- Settings uses its own GameTooltip frame with UI text, not item or aura
    -- data. Resolve every rendered line directly through the UI dictionary.
    if tooltip == _G.SettingsTooltip then
        rewrite_generic_lines(tooltip, nil, 1, false, false)
        return layout.fit_settings_tooltip(tooltip)
    end

    if tooltip.uaForeverKind == "trainer" then
        translate_trainer_tooltip(tooltip)
        return
    end

    -- Item tooltips are fully owned by tooltip_item_adapter. Running the
    -- generic UI-string pass here would rescan and overwrite cached item
    -- claims on every Blizzard refresh.
    if tooltip.uaForeverKind == "item" then return end

    if tooltip.uaForeverKind == "spell" or tooltip.uaForeverKind == "aura"
        or tooltip.uaForeverKind == "npc"
        or tooltip.uaForeverKind == "quest" then
        -- Build 70058 can append map-pin quest objectives after the structured
        -- Quest post-call translated the title. Re-run the bounded quest
        -- adapter during the already scheduled final pass so those late rows
        -- receive their quest-specific task translations as well.
        if tooltip.uaForeverKind == "quest" and tooltip.uaForeverID then
            local party_data = quest_adapter.party_progress_data(
                tooltip, tooltip.uaForeverID)
            if party_data then
                quest_adapter.add(tooltip, tooltip.uaForeverID, false, party_data)
                return
            end
            quest_adapter.add(tooltip, tooltip.uaForeverID,
                tooltip.uaForeverReservedFirst == 1)
        end
        rewrite_generic_lines(tooltip, nil, tooltip.uaForeverReservedFirst or 2)
        if tooltip.uaForeverKind == "npc" then
            quest_adapter.translate_embedded(tooltip)
        end
        return
    end
    if tooltip.uaForeverKind == "player" then
        local _, identity_line = translate_player_tooltip_identity(tooltip)
        rewrite_generic_lines(tooltip, nil, identity_line
            or tooltip.uaForeverReservedFirst or 2)
        return
    end
    local transmog = addon_table.use("transmog_ui")
    local transmog_context = transmog.tooltip_context and transmog.tooltip_context(tooltip)
    if transmog_context then
        rewrite_generic_lines(tooltip, nil, 1, nil, nil, nil, nil, { transmog = transmog_context })
        return
    end

    local left_title, left_title_region = tooltip_line(tooltip, "Left", 1)
    left_title = safe_string(left_title)
    if not left_title then return end

    -- Quest blob tooltips can be built without a public quest ID on the pin.
    -- A build-70058 map refresh can also leave the translated title claim on a
    -- generic session. Recover its native source before resolving the quest so
    -- objectives appended by that refresh still use the quest-task catalog.
    local title_claim = left_title_region and runtime.get(left_title_region)
    local quest_source = title_claim and title_claim.owner == "quest-tooltip"
        and title_claim.slot == "quest.name" and title_claim.source or left_title
    local quest_id = entries.lookup_id and entries.lookup_id("quest", quest_source)
    if quest_id and safe_process(tooltip, { id = quest_id }, "quest") then return end

    local ok_count, line_count = pcall(tooltip.NumLines, tooltip)
    line_count = ok_count and safe_number(line_count) or nil
    if not line_count or line_count < 1 then return end

    translate_cursor_tooltip_title(tooltip, left_title)
    translate_object_tooltip_title(tooltip)
    if tooltip.uaForeverKind == "object" then
        quest_adapter.translate_embedded(tooltip)
    end
    rewrite_generic_lines(tooltip, line_count, tooltip.uaForeverReservedFirst)
    capture_world_tooltip(tooltip, line_count)
end

local function translate_generic_tooltip(tooltip)
    if is_minimap_tooltip(tooltip) then return end
    if tooltip and tooltip.uaForeverKind == "profession-recipe"
        and (type(profession_recipe_adapter.owns_tooltip) ~= "function"
            or not profession_recipe_adapter.owns_tooltip(tooltip)) then return end
    local fitted = translate_generic_tooltip_content(tooltip)
    if fitted or layout.fit_translated_tooltip(tooltip) then finish_instruction_layout(tooltip) end
end

tooltips.finalize = translate_generic_tooltip

local function owned_ui_context(tooltip)
    if tooltip ~= _G.GameTooltip then return nil end
    local ok, owner = pcall(function () return tooltip:GetOwner() end)
    if not ok or is_secret(owner) or not owner then return nil end
    if tooltips.is_micro_button_tooltip and tooltips.is_micro_button_tooltip(tooltip, owner) then
        return owner, "micro-button"
    end
    if character_adapter.is_pet_happiness_owner(owner) then return owner, "pet-happiness" end
    local calendar = addon_table.use("calendar_ui")
    if calendar.owns_tooltip and calendar.owns_tooltip(tooltip, owner) then return owner, "calendar" end
end

-- These native owners end every complete build with Show, including in-place
-- refreshes. Own that boundary once; post-hooks do no work after it completed.
tooltips.complete_owned_ui = function (tooltip, native_show)
    local owner, kind = owned_ui_context(tooltip)
    if not owner then return false end
    local shown_ok, shown = pcall(function () return tooltip:IsShown() end)
    if not shown_ok or is_secret(shown) or shown ~= true then return false end
    local original = original_modifier_held() or not options.can_translate()
    local language = options.account and options.account.tooltip_language_mode
    local state = owned_ui_state[tooltip]
    if not state or state.owner ~= owner or state.kind ~= kind
        or state.generation ~= tooltip.uaForeverGeneration then
        begin_tooltip(tooltip, "owned-ui:" .. kind .. ":" .. tostring(owner))
        micro_translation_cache[tooltip] = nil
        state = { owner = owner, kind = kind, generation = tooltip.uaForeverGeneration }
        owned_ui_state[tooltip] = state
    end
    if not native_show and state.complete and state.original == original and state.language == language then return true end
    tooltip.uaForeverKind = kind
    sync_tooltip_original_state(tooltip)
    translate_generic_tooltip(tooltip)
    state.complete, state.original, state.language = true, original, language
    scheduler.cancel("tooltip:" .. tostring(tooltip))
    scheduler.cancel("tooltip-late:" .. tostring(tooltip))
    finish_instruction_layout(tooltip)
    return true
end

local player_aura_ids = setmetatable({}, { __mode = "k" })
local player_aura_elapsed = setmetatable({}, { __mode = "k" })

local function public_aura_field(object, field)
    if not object or is_secret(object) then return nil end
    local ok, value = pcall(function () return object[field] end)
    if ok and not is_secret(value) then return value end
end

local function player_aura_tooltip_data(tooltip, data)
    if aura_tooltip_context(tooltip) ~= "player"
        or type(tooltip.GetOwner) ~= "function" then return nil end
    local ok, owner = pcall(tooltip.GetOwner, tooltip)
    if not ok or not owner or is_secret(owner) then return nil end
    local info = public_aura_field(owner, "buttonInfo")
    local instance = safe_number(public_aura_field(owner, "deadlyInstanceID"))
        or safe_number(public_aura_field(info, "auraInstanceID"))
    if not instance or not C_UnitAuras
        or type(C_UnitAuras.GetAuraDataByAuraInstanceID) ~= "function" then
        player_aura_ids[owner] = nil
        return nil
    end
    local aura_ok, aura = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID,
        "player", instance)
    if not aura_ok or not aura or is_secret(aura) then
        player_aura_ids[owner] = nil
        return nil
    end
    local cached = player_aura_ids[owner]
    local id = safe_number(public_aura_field(aura, "spellId"))
        or safe_number(public_aura_field(aura, "spellID"))
    -- Cache only public identities. Revalidate the live instance on every
    -- use: pooled buttons must never inherit the previous aura's translation.
    if not id and cached and cached.instance == instance then id = cached.id end
    if not id then return nil end
    player_aura_ids[owner] = { instance = instance, id = id }

    local result = { id = id, spellID = id, lines = {} }
    local lines = public_aura_field(data, "lines")
    if type(lines) == "table" then
        for index, line in ipairs(lines) do
            result.lines[index] = {
                type = safe_number(public_aura_field(line, "type")) or 0,
                lineIndex = safe_number(public_aura_field(line, "lineIndex")) or index,
                leftText = safe_string(public_aura_field(line, "leftText")),
                rightText = safe_string(public_aura_field(line, "rightText")),
            }
        end
    end
    -- A public spell ID permits writing a known title without reading secrets.
    result.lines[1] = result.lines[1] or { type = 0, lineIndex = 1 }
    result.lines[1].leftText = result.lines[1].leftText
        or spell_client_db.get_english_name(id)
    return result
end

local function translate_unit_aura_tooltip(tooltip, data)
    if not tooltip then return false end
    mark_aura_tooltip(tooltip)
    local structured_data = type(data) == "table" and not is_secret(data)
        and data or nil
    if not structured_data
        and type(tooltip.GetPrimaryTooltipData) == "function" then
        local ok, value = pcall(tooltip.GetPrimaryTooltipData, tooltip)
        if ok and not is_secret(value) and type(value) == "table" then
            structured_data = value
        end
    end
    structured_data = player_aura_tooltip_data(tooltip, structured_data)
        or structured_data
    local spell_id = structured_data and safe_number(structured_data.spellId)
        or structured_data and safe_number(structured_data.spellID)
        or structured_data and safe_number(structured_data.id) or nil
    if not spell_id then return false end

    local aura_key = tooltip_key("aura", spell_id)
    if tooltip.uaForeverKind == "spell" and tooltip.uaForeverID == spell_id then
        -- Unit-aura tooltips also emit TooltipDataType.Spell before the
        -- SetUnitBuff/SetUnitDebuff post-hook. Promote that same session to an
        -- aura without discarding its English-source claims.
        tooltip.uaForeverSessionKey = aura_key
        tooltip.uaForeverKind = "aura"
    end
    return safe_process(tooltip, structured_data, "aura"), spell_id
end

local function capture_generic_tooltip_ui(tooltip)
    if not tooltip or type(auto_scan.diagnostics_enabled) ~= "function"
        or not auto_scan.diagnostics_enabled() then return end
    local kind = tooltip.uaForeverKind
    if kind == "item" or kind == "spell" or kind == "aura"
        or kind == "trainer" or kind == "npc" or kind == "quest"
        or kind == "object" or kind == "player" then return end
    if is_minimap_tooltip(tooltip) then return end
    local count_ok, count = pcall(tooltip.NumLines, tooltip)
    count = count_ok and safe_number(count) or nil
    if tooltip == _G.GameTooltip and count == 1 and world_cursor_owner(tooltip) then return end
    if type(strings.capture_frame) == "function" then
        strings.capture_frame(tooltip, true)
    end
end

local function character_stat_source(source, region)
    source = safe_string(source)
    local claim = region and runtime.get(region)
    if source and claim and claim.owner == "character-stat"
        and source == claim.translated then
        return safe_string(claim.source) or source
    end
    return source
end

local function character_stat_visibility(tooltip, region)
    local previous_height = character_stat_line_heights[region]
    local current_height = layout.safe_dimension(region, "GetStringHeight")
        or layout.safe_dimension(region, "GetHeight")
    if previous_height and current_height then
        layout.fit_tooltip_height_to_region(tooltip, region,
            previous_height, layout.safe_dimension(tooltip, "GetHeight"))
    end
    character_stat_line_heights[region] = current_height
end

local function set_character_stat_translation(tooltip, region, source,
    translated, slot)
    local color_ok, red, green, blue, alpha = false, nil, nil, nil, nil
    if type(region.GetTextColor) == "function" then
        color_ok, red, green, blue, alpha = pcall(region.GetTextColor, region)
    end
    local applied = set_tooltip_translation(tooltip, region, source, translated,
        slot, nil, "character-stat", nil, false, true,
        function (visible_region)
            character_stat_visibility(tooltip, visible_region)
        end)
    if applied and color_ok and type(region.SetTextColor) == "function"
        and safe_number(red) and safe_number(green) and safe_number(blue) then
        pcall(region.SetTextColor, region, red, green, blue,
            safe_number(alpha) or 1)
    end
    return applied
end

tooltips.translate_character_stat = function (frame)
    local tooltip = _G.GameTooltip
    if not tooltip or not frame or type(tooltip.GetOwner) ~= "function" then return end
    local owner_ok, owner = pcall(tooltip.GetOwner, tooltip)
    if not owner_ok or owner ~= frame then return end
    begin_tooltip(tooltip, "character-stat:" .. tostring(frame))
    tooltip.uaForeverKind = "character-stat"
    local title, title_region = tooltip_line(tooltip, "Left", 1)
    title = character_stat_source(title, title_region)
    if title_region then
        local translated = character_adapter.render_label(title, frame, title_region)
        if translated then
            title = safe_string(title)
            local title_color = title
                and title:match("^(|c%x%x%x%x%x%x%x%x).-|r$")
            if title_color and not translated:find("|c", 1, true) then
                translated = title_color .. translated .. "|r"
            end
            set_character_stat_translation(tooltip, title_region, title,
                translated, "character.stat.title")
        end
    end
    local ok_count, count = pcall(tooltip.NumLines, tooltip)
    count = ok_count and safe_number(count) or MAX_TOOLTIP_LINES
    local width = layout.safe_dimension(tooltip, "GetWidth")
    local screen_width = layout.safe_dimension(_G.UIParent, "GetWidth")
    local target_width = screen_width and math.min(360, screen_width - 32) or 360
    if width and width < target_width and type(tooltip.SetWidth) == "function" then
        pcall(tooltip.SetWidth, tooltip, target_width)
        width = target_width
    end
    for index = 2, math.min(count, MAX_TOOLTIP_LINES) do
        local source, region = tooltip_line(tooltip, "Left", index)
        local right, right_region = tooltip_line(tooltip, "Right", index)
        source = character_stat_source(source, region)
        right = character_stat_source(right, right_region)
        if region and width then
            local previous_height = layout.safe_dimension(region, "GetStringHeight")
                or layout.safe_dimension(region, "GetHeight")
            local previous_tooltip_height = previous_height
                and layout.safe_dimension(tooltip, "GetHeight")
            if type(region.SetWordWrap) == "function" then
                pcall(region.SetWordWrap, region, true)
            end
            if type(region.SetWidth) == "function" then
                right = safe_string(right)
                local right_width = right and right_region
                    and layout.safe_dimension(right_region, "GetStringWidth") or 0
                pcall(region.SetWidth, region,
                    math.max(1, width - right_width - 24))
            end
            layout.fit_tooltip_height_to_region(tooltip, region,
                previous_height, previous_tooltip_height)
        end
        if not tooltip.uaForeverShowOriginal then
            local translated = character_adapter.render_description(source, frame)
                or character_adapter.render_label(source, frame, region)
                or strings.find_ui_translation(source, region)
            if translated and region then
                set_character_stat_translation(tooltip, region, source,
                    translated, "character.stat:" .. index)
            end
            local right_translation = right_region
                and (character_adapter.render_description(right, frame)
                    or character_adapter.render_label(right, frame, right_region))
            if right_translation then
                set_character_stat_translation(tooltip, right_region, right,
                    right_translation, "character.stat.right:" .. index)
            end
        end
    end
end

local function is_character_stat_owner(owner)
    if is_secret(owner) or not owner then return false end
    local ok, result = pcall(function ()
        local label, value = owner.Label, owner.Value
        if is_secret(label) or is_secret(value) or not label or not value then return false end
        local update, enter, text = owner.UpdateTooltip, owner.onEnterFunc, owner.tooltip
        if is_secret(update) or is_secret(enter) or is_secret(text) then return false end
        return type(update) == "function" or type(enter) == "function" or type(text) == "string"
    end)
    return ok and result == true
end


local function schedule_tooltip_finalize(tooltip)
    local owned = owned_ui_state[tooltip]
    if owned and owned.complete and owned.generation == tooltip.uaForeverGeneration
        and owned_ui_context(tooltip) == owned.owner then return end
    if not tooltip_work_enabled(tooltip.uaForeverKind) then return end
    local generation = tooltip.uaForeverGeneration
    if tooltip.uaForeverKind == "item"
        and (tooltip.uaForeverItemStatus == "complete"
            or tooltip.uaForeverItemStatus == "incomplete"
            or tooltip.uaForeverItemStatus == "unchanged") then
        return
    end
    local function finalize()
        if not tooltip_work_enabled(tooltip.uaForeverKind) then return end
        local ok, shown = pcall(tooltip.IsShown, tooltip)
        if ok and shown then
            if tooltip.uaForeverKind == "spell" then
                -- Spellbook action-bar hints are appended after SetSpellBookItem
                -- has finished its structured post-call. Translate those late
                -- UI rows through the existing guarded lookup and layout path.
                translate_generic_tooltip(tooltip)
                capture_generic_tooltip_ui(tooltip)
                return
            end
            if aura_tooltip_context(tooltip) then
                mark_aura_tooltip(tooltip)
                after_aura_tooltip_rendered(tooltip)
                return
            end
            translate_generic_tooltip(tooltip)
            capture_generic_tooltip_ui(tooltip)
        end
    end
    scheduler.request("tooltip:" .. tostring(tooltip), generation,
        finalize, nil, tooltip)
    -- Some aura FontStrings arrive after the first deferred pass without
    -- another OnShow or OnTooltipCleared event. Retry once, for this generation.
    if tooltip.uaForeverKind ~= "item" then
        scheduler.request("tooltip-late:" .. tostring(tooltip), generation,
            finalize, 0.2, tooltip)
    end
end

queue_instruction_layout = function (tooltip)
    if not tooltip or not tooltip.uaForeverSessionKey
        or not tooltip_work_enabled(tooltip.uaForeverKind) then return end
    local ok, owner = pcall(function () return tooltip:GetOwner() end)
    if not ok or is_secret(owner) then return end
    local state = instruction_layouts[tooltip]
    local generation, session, kind = tooltip.uaForeverGeneration, tooltip.uaForeverSessionKey, tooltip.uaForeverKind
    local original = tooltip.uaForeverShowOriginal == true
    if state and state.generation == generation and state.session == session
        and state.owner == owner and state.kind == kind and state.original == original then return end
    state = { generation = generation, session = session, owner = owner, kind = kind, original = original }
    instruction_layouts[tooltip] = state
    -- Items finish synchronously at Show/SetBagItem or the comparison manager's
    -- final SetShown. Never race their native rebuild with a layout timer.
    if kind == "item" then return end
    scheduler.request({ id = "tooltip-instruction:" .. tostring(tooltip),
        surface = tooltip, generation = generation, instance = session,
        task_kind = "instruction-layout", work_scope = "tooltips",
        callback = function ()
            if instruction_layouts[tooltip] ~= state then return end
            instruction_layouts[tooltip] = nil
            if tooltip.uaForeverGeneration ~= generation or tooltip.uaForeverSessionKey ~= session
                or tooltip.uaForeverKind ~= kind or (tooltip.uaForeverShowOriginal == true) ~= original
                or not tooltip_work_enabled(kind) then return end
            local valid, current_owner, shown = pcall(function () return tooltip:GetOwner(), tooltip:IsShown() end)
            if not valid or is_secret(current_owner) or is_secret(shown)
                or current_owner ~= owner or shown ~= true then return end
            layout.fit_current_tooltip(tooltip)
        end })
end

local function translate_instruction_line(tooltip, native)
    native = safe_string(native)
    if not native or not tooltip or is_secret(tooltip) or not active_tooltips[tooltip]
        or not tooltip.uaForeverSessionKey or not tooltip_work_enabled(tooltip.uaForeverKind) then return end
    -- The talent owner already observes AddLine/AddDoubleLine with its exact
    -- entry/rank context. Do not repeat even a failed lookup in this helper.
    if talent_adapter.owns_current_context and talent_adapter.owns_current_context(tooltip) then return end
    local ok, count = pcall(function () return tooltip:NumLines() end)
    count = ok and safe_number(count) or nil
    if not count or count < 1 then return end
    local source, region = tooltip_line(tooltip, "Left", count, true)
    source = safe_string(source)
    local claim = region and runtime.get(region)
    if not source or not region or source ~= native
        and not (claim and claim.surface == tooltip and claim.generation == tooltip.uaForeverGeneration
            and claim.source == native and source == claim.translated) then return end
    if not tooltip.uaForeverShowOriginal then
        -- The native helper adds exactly one left instruction; its native row
        -- color/wrap remain intact and the owning Show handles final geometry.
        rewrite_generic_lines(tooltip, count, count, false, false)
    end
    queue_instruction_layout(tooltip)
end

after_aura_tooltip_rendered = function (tooltip, aura_data)
    if not tooltip_work_enabled("aura") then return end
    if not tooltip or is_secret(tooltip) then return end
    mark_aura_tooltip(tooltip)
    note_tooltip_event(tooltip, "auraMethod")
    local aura_ok, _, observed_spell_id =
        pcall(translate_unit_aura_tooltip, tooltip, aura_data)
    observed_spell_id = aura_ok and safe_number(observed_spell_id) or nil
    local metadata_ok, tooltip_id, kind, key = pcall(function ()
        return tooltip.uaForeverID, tooltip.uaForeverKind, tooltip.uaForeverKey
    end)
    if options.account and options.account.auto_scan_content and metadata_ok then
        local capture_id = observed_spell_id or safe_number(tooltip_id)
        local missing_entry = capture_id
            and not spell_client_db.has_aura_translation(capture_id) or nil
        pcall(auto_scan.capture_tooltip, tooltip, "aura",
            capture_id, missing_entry)
    end
    if metadata_ok and kind == "aura" and key then
        scheduler.cancel("tooltip:" .. tostring(tooltip))
        scheduler.cancel("tooltip-late:" .. tostring(tooltip))
    end
end

tooltip_diagnostics.install(tooltips, {
    aura_tooltip_context = aura_tooltip_context,
    tooltip_line = tooltip_line,
    tooltip_events = tooltip_events,
    safe_string = safe_string,
    safe_number = safe_number,
    runtime = runtime,
    strings = strings,
    is_secret = is_secret,
    note_tooltip_event = note_tooltip_event,
    mark_aura_tooltip = mark_aura_tooltip,
    after_aura_tooltip_rendered = after_aura_tooltip_rendered,
    each_shopping_tooltip = each_shopping_tooltip,
    is_shopping_tooltip = is_shopping_tooltip,
    public_frame_name = public_frame_name,
    visible_tooltip_font_strings = visible_tooltip_font_strings,
    MAX_TOOLTIP_LINES = MAX_TOOLTIP_LINES,
})

local function complete_settings_tooltip(tooltip)
    if not tooltip or tooltip ~= _G.SettingsTooltip then return false end
    local owner_ok, owner = pcall(function () return tooltip:GetOwner() end)
    if not owner_ok or is_secret(owner) then return false end
    begin_tooltip(tooltip, "settings:" .. tostring(owner))
    tooltip.uaForeverKind = "settings"
    sync_tooltip_original_state(tooltip)
    if not tooltip.uaForeverShowOriginal then
        rewrite_generic_lines(tooltip, nil, 1, false, false)
    end
    -- DefaultTooltipMixin calls Show after all option descriptions have been
    -- appended. Fit once at that boundary; line writes never schedule passes.
    scheduler.cancel("tooltip:" .. tostring(tooltip))
    scheduler.cancel("tooltip-late:" .. tostring(tooltip))
    finish_instruction_layout(tooltip)
    return layout.fit_current_tooltip(tooltip)
end

tooltips.complete_settings = complete_settings_tooltip
tooltips.prepare_settings = function ()
    local tooltip = _G.SettingsTooltip
    if not tooltip then return end
    hooks.region(tooltip, "Show", complete_settings_tooltip, "settings")
    hooks.region_script(tooltip, "OnTooltipCleared", reset_tooltip,
        "settings-session", "settings")
    hooks.region_script(tooltip, "OnHide", reset_tooltip,
        "settings-session", "settings")
end

local function prepare_equipment_slot_title(tooltip, region, source, session_key)
    source = safe_string(source)
    if not source or not region then return false end
    local translated
    if source == "Back" or source == "Chest" then
        translated = tooltip_catalog.comparison_item_labels[source]
    else
        translated = strings.find_ui_translation(source, region)
    end
    if not translated or translated == source then return false end
    if session_key then
        begin_tooltip(tooltip, session_key)
        tooltip.uaForeverKind = "equipment-slot"
        if tooltip.uaForeverShowOriginal then return true end
    end
    return set_tooltip_translation(tooltip, region, source, translated,
        "equipment.slot", nil, "equipment-slot", nil, false, session_key ~= nil)
end

local function prepare_wardrobe_slot_title(tooltip, native)
    native = safe_string(native)
    if native ~= "Back" and native ~= "Chest" then return false end
    local wardrobe = _G.WardrobeCollectionFrame
    local items = wardrobe and wardrobe.ItemsCollectionFrame
    local slots = items and items.SlotsFrame
    if not slots then return false end
    local ok, owner, parent, slot = pcall(function ()
        local owner = tooltip:GetOwner()
        if not owner or is_secret(owner) then return end
        return owner, owner:GetParent(), owner.slot
    end)
    if not ok or is_secret(parent) or parent ~= slots or is_secret(slot)
        or slot ~= native:upper() .. "SLOT" then return false end
    local source, region = tooltip_line(tooltip, "Left", 1)
    if source ~= native then return false end
    return prepare_equipment_slot_title(tooltip, region, native,
        "empty-equip:" .. tostring(owner))
end

local function prepare_tooltip_frames()
    tooltips.prepare_settings()
    hooks.global("GameTooltip_AddInstructionLine", translate_instruction_line)
    -- Bag buttons copy their mixin methods when the frames are created, so a
    -- later hook on BaseBagSlotButtonMixin does not reach those buttons.
    -- GameTooltip_SetTitle runs after ClearLines/AddLine but before Show.
    hooks.global("GameTooltip_SetTitle", function (tooltip, native)
        native = safe_string(native)
        if tooltip ~= _G.GameTooltip or not native
            or type(tooltip.GetOwner) ~= "function" then return end
        local owner_ok, owner = pcall(tooltip.GetOwner, tooltip)
        if not owner_ok or not owner then return end
        -- Build 70170's social toast writes its binding-colored title through
        -- this helper. Apply after that write, before Show, even when the
        -- tooltip is already open and no new OnShow callback will run.
        if owner == _G.QuickJoinToastButton then
            local source, region = tooltip_line(tooltip, "Left", 1, true)
            if source ~= native or not region then return end
            if not tooltip.uaForeverSessionKey then begin_tooltip(tooltip, "generic") end
            if tooltip.uaForeverShowOriginal then return end
            local translated, _, source_kind = strings.find_ui_translation(native, region)
            if translated and translated ~= native then
                set_tooltip_translation(tooltip, region, native, translated,
                    "social.title", nil, "social-tooltip", source_kind, false, false)
            end
            return
        end
        if (native ~= _G.EQUIP_CONTAINER and native ~= _G.EQUIP_CONTAINER_REAGENT)
            or type(owner.GetBagID) ~= "function"
            or type(owner.GetID) ~= "function" then return end
        local source, region = tooltip_line(tooltip, "Left", 1, true)
        if source ~= native or not region then return end
        local translated = strings.find_ui_translation(native, region)
        if not translated or translated == native then return end
        begin_tooltip(tooltip, "empty-bag-slot:" .. tostring(owner))
        local applied = set_tooltip_translation(tooltip, region, native,
            translated, "bag.slot", nil, "bag-slot", nil, false, false)
        if applied then tooltip.uaForeverKind = "empty-bag-slot" end
    end)
    local item_util = _G.ItemUtil
    if item_util and type(item_util.GetEmptyEquipSlotTooltip) == "function" then
        hooks.region(item_util, "DisplayEquipSlotTooltip",
            function (frame, tooltip, equip_slot)
                if not frame or not tooltip or type(tooltip.GetOwner) ~= "function" then
                    return
                end
                local owner_ok, owner = pcall(tooltip.GetOwner, tooltip)
                if not owner_ok or is_secret(owner) or owner ~= frame then return end
                local text_ok, native = pcall(item_util.GetEmptyEquipSlotTooltip,
                    equip_slot)
                native = text_ok and safe_string(native) or nil
                if not native then return end
                local source, region = tooltip_line(tooltip, "Left", 1)
                if source ~= native or not region then return end
                prepare_equipment_slot_title(tooltip, region, native,
                    "empty-equip:" .. tostring(frame))
            end)
    end
    local tooltip_frames, seen_tooltips = {}, {}
    for _, name in ipairs({ "GameTooltip", "ItemRefTooltip",
        "EmbeddedItemTooltip",
        "BuffFrameTooltip" }) do
        local tooltip = _G[name]
        if tooltip and not seen_tooltips[tooltip] then
            tooltip_frames[#tooltip_frames + 1] = tooltip
            seen_tooltips[tooltip] = true
        end
    end
    each_shopping_tooltip(function (tooltip)
        if not seen_tooltips[tooltip] then
            tooltip_frames[#tooltip_frames + 1] = tooltip
            seen_tooltips[tooltip] = true
        end
    end)
    for _, tooltip in ipairs(tooltip_frames) do
        if tooltip then
            if tooltip == _G.GameTooltip then
                local bag_layout_hooked = hooks.region(tooltip, "SetBagItem", function (self)
                    finish_instruction_layout(self)
                    layout.fit_item_tooltip_once(self)
                end)
                owned_ui_show_hooked = hooks.region(tooltip, "Show", function (self)
                    if self.uaForeverKind ~= "item" and is_minimap_tooltip(self) then return end
                    finish_instruction_layout(self)
                    if tooltips.complete_owned_ui(self, true) then return end
                    if bag_layout_hooked and self.uaForeverKind == "item" then
                        local ok, getter = pcall(function ()
                            return self.processingInfo and self.processingInfo.getterName
                        end)
                        -- Fojji may call Show while its Item post-call is still
                        -- appending rows. SetBagItem is the completed boundary.
                        if ok and safe_string(getter) == "GetBagItem" then return end
                    end
                    layout.fit_translated_tooltip(self)
                end)
                hooks.region(tooltip, "SetLootItem", refresh_loot_item_tooltip)
                for _, method in ipairs({ "AddLine", "AddDoubleLine" }) do
                    hooks.region(tooltip, method, function (self)
                        local state = owned_ui_state[self]
                        if state then state.complete = false end
                        if self.uaForeverKind == "npc" then
                            schedule_tooltip_finalize(self)
                        end
                    end)
                end
                hooks.region(tooltip, "SetToyByItemID", function (self, item_id)
                    item_id = safe_number(item_id)
                    if not item_id or not tooltip_work_enabled("item")
                        or type(self.GetPrimaryTooltipData) ~= "function" then return end
                    local ok, data = pcall(self.GetPrimaryTooltipData, self)
                    if not ok or is_secret(data) or type(data) ~= "table"
                        or safe_number(data.id) == item_id then return end
                    -- TooltipUtil.GetDisplayedItem only accepts Item, so retain
                    -- the setter's verified identity if Toy data omits its ID.
                    -- Copy the wrapper; never mutate Blizzard's tooltip data.
                    local item_data = {}
                    for key, value in pairs(data) do item_data[key] = value end
                    item_data.id = item_id
                    safe_process(self, item_data, "item", true)
                end)
                hooks.region(tooltip, "SetUnit", function (self, unit)
                    note_tooltip_event(self, "unitMethod")
                    unit = safe_string(unit)
                    if self.uaForeverKind == "pet-unit" or unit == "pet" then
                        if self.uaForeverKind ~= "pet-unit" and tooltip_work_enabled("pet-unit") then
                            translate_pet_unit_tooltip(self, "pet-unit:pet")
                        end
                        return
                    end
                    translate_player_unit_tooltip(self)
                    if tooltip_work_enabled("npc") then
                        -- GetUnit/TooltipData may not expose the NPC identity
                        -- during the structured post-call. SetUnit has now
                        -- finished building the native rows.
                        local id = utils.npc_id_from_unit_id(unit)
                        if id then
                            safe_process(self, { uaForeverID = id }, "npc", true)
                            arm_tooltip_updates(self)
                        end
                    end
                end)
                hooks.region(tooltip, "SetTrainerService", function (self, index)
                    if is_secret(index) then return end
                    begin_tooltip(self, "trainer:" .. tostring(index))
                    self.uaForeverKind = "trainer"
                    self.uaForeverID = nil
                    translate_trainer_tooltip(self)
                    auto_scan.capture_tooltip(self, "trainer")
                    local generation = self.uaForeverGeneration
                    scheduler.request("tooltip-trainer:" .. tostring(self), generation,
                        function ()
                            local ok, shown = pcall(self.IsShown, self)
                            if ok and not is_secret(shown) and shown
                                and self.uaForeverGeneration == generation
                                and self.uaForeverKind == "trainer" then
                                translate_trainer_tooltip(self)
                                auto_scan.capture_tooltip(self, "trainer")
                            end
                        end, nil, self)
                    scheduler.request("auto-tooltip-trainer:" .. tostring(self),
                        generation, function ()
                            local ok, shown = pcall(self.IsShown, self)
                            if ok and not is_secret(shown) and shown
                                and self.uaForeverGeneration == generation
                                and self.uaForeverKind == "trainer" then
                                auto_scan.capture_tooltip(self, "trainer")
                            end
                        end, 0.15, self)
                end)
                hooks.region(tooltip, "SetText", function (self, native)
                    local state = owned_ui_state[self]
                    if state then state.complete = false end
                    if self.uaForeverKind and self.uaForeverKind ~= "object" then return end
                    if prepare_wardrobe_slot_title(self, native) then return end
                    if is_minimap_tooltip(self) then return end
                    translate_cursor_tooltip_title(self, native)
                    translate_object_tooltip_title(self)
                end)
            end
            if tooltip ~= _G.GameTooltip and tooltip ~= _G.SettingsTooltip
                and not is_shopping_tooltip(tooltip) then
                hooks.region(tooltip, "Show", function (self)
                    finish_instruction_layout(self)
                    layout.fit_current_tooltip(self)
                end)
            end
            hooks.region_script(tooltip, "OnShow", function (self)
                if self.uaForeverKind ~= "item" and is_minimap_tooltip(self) then return end
                note_tooltip_event(self, "onShow")
                if aura_tooltip_context(self) == "player" then
                    after_aura_tooltip_rendered(self)
                end
                local shopping = is_shopping_tooltip(self)
                if shopping then prepare_comparison_manager() end
                if shopping and not self.uaForeverSessionKey then
                    begin_tooltip(self, "comparison-pending")
                end
                if shopping then self.uaForeverKind = "item" end
                if shopping and comparison_manager_owns(self) then
                    self.uaForeverComparisonManagedPending = true
                    -- Build 70058 calls Show() from ProcessInfo() before it
                    -- appends comparison rows. Their native writer functions
                    -- are hooked directly, so OnShow must not rescan the frame.
                    return
                end
                if owned_ui_show_hooked and owned_ui_context(self) then return end
                if not self.uaForeverSessionKey then begin_tooltip(self, "generic") end
                if self.uaForeverKind ~= "item"
                    and self.uaForeverKind ~= "talent"
                    and self.uaForeverKind ~= "equipment-set" then
                    arm_tooltip_updates(self)
                end
                if self == _G.GameTooltip and type(self.GetOwner) == "function" then
                    local owner_ok, owner = pcall(self.GetOwner, self)
                    if owner_ok and is_character_stat_owner(owner) then
                        tooltips.translate_character_stat(owner)
                    end
                end
                if shopping then
                    -- Non-manager comparison surfaces (ItemRef/Camelot) use
                    -- this single fallback pass. Manager-owned surfaces return
                    -- above and stay translated through guarded native writes.
                    translate_comparison_fallback_once(self,
                        self.uaForeverGeneration)
                    layout.fit_item_tooltip(self)
                elseif self.uaForeverKind ~= "talent"
                    and self.uaForeverKind ~= "equipment-set" then
                    schedule_tooltip_finalize(self)
                end
            end)
            hooks.region_script(tooltip, "OnTooltipCleared", function (self)
                    layout.begin_item_build(self)
                    local state = owned_ui_state[self]
                    local owner = state and owned_ui_context(self)
                    if state and owner == state.owner then
                        state.complete = false
                        tooltip_font_strings[self] = nil
                        return
                    end
                    if is_shopping_tooltip(self) then
                        self.uaForeverComparisonWriteReady = false
                    end
                    if self.uaForeverQuestPinOwner then
                        local ok, owner = pcall(self.GetOwner, self)
                        if ok and not is_secret(owner) and owner == self.uaForeverQuestPinOwner then
                            tooltip_font_strings[self] = nil
                            return
                        end
                    end
                    if (is_shopping_tooltip(self)
                        or self.uaForeverKind == "item")
                        and self.uaForeverSessionKey then
                        -- Build 70058 clears and rebuilds item tooltips
                        -- from a bag-slot OnUpdate. Keep the small claim/cache
                        -- set until the tooltip actually hides; item post-calls
                        -- update each reused line in place.
                        tooltip_font_strings[self] = nil
                        return
                    end
                    note_tooltip_event(self, "onTooltipCleared")
                    reset_tooltip(self)
                end)
            hooks.region_script(tooltip, "OnHide", reset_tooltip)
            -- Camelot target-frame aura buttons use ShowAuraTooltip and hide
            -- their owner from GetOwner(). Ignore its potentially secret
            -- arguments and translate only the tooltip that Blizzard rendered.
            hooks.region(tooltip, "ShowAuraTooltip", function (self)
                mark_aura_tooltip(self)
                after_aura_tooltip_rendered(self)
            end)
            -- Setter callbacks ignore their potentially secret aura arguments.
            for _, method in ipairs({ "SetUnitAuraByAuraInstanceID",
                "SetUnitBuffByAuraInstanceID", "SetUnitDebuffByAuraInstanceID", "SetUnitAura",
                "SetUnitBuff", "SetUnitDebuff" }) do
                hooks.region(tooltip, method, function (self)
                    -- These setters normally finish before GameTooltip is
                    -- shown. The old IsShown guard dropped player-buff auras
                    -- at exactly this point and the later generic pass then
                    -- classified them as ordinary spells.
                    mark_aura_tooltip(self)
                    after_aura_tooltip_rendered(self)
                end)
            end
        end
    end
end

local function after_game_tooltip_update(tooltip)
    if not tooltip then return end
    local kind = tooltip.uaForeverKind
    if kind == "item" then
        if tooltip.uaForeverUpdateBudget ~= 0 then tooltip.uaForeverUpdateBudget = 0 end
        return
    end
    local budget = tooltip.uaForeverUpdateBudget or 0
    if budget <= 0 and (kind ~= "npc" or tooltip.uaForeverShowOriginal) then return end
    if not tooltip_work_enabled(kind) then return end
    if tooltip ~= _G.GameTooltip or type(tooltip.GetOwner) ~= "function"
        or is_minimap_tooltip(tooltip) then return end
    if is_shopping_tooltip(tooltip) then
        -- Build 70058 reruns TooltipDataProcessor post-calls after item
        -- rebuilds. Comparison-only rows are handled by their native writers,
        -- so neither surface needs UA Forever's bounded OnUpdate fallback.
        tooltip.uaForeverUpdateBudget = 0
        return
    end
    -- Native unit refreshes can overwrite rows after the bounded fallback
    -- budget is exhausted. Keep the visible NPC surface current at 10 Hz.
    if tooltip.uaForeverKind == "npc" and not tooltip.uaForeverShowOriginal then
        local time_ok, now = pcall(_G.GetTime)
        now = time_ok and safe_number(now) or nil
        if now and now >= (tooltip.uaForeverUnitRefreshAt or 0) then
            tooltip.uaForeverUnitRefreshAt = now + 0.1
            npc_adapter.refresh_name(tooltip)
            npc_adapter.refresh_subtitle(tooltip)
            rewrite_generic_lines(tooltip, nil, tooltip.uaForeverReservedFirst or 2,
                false, false)
            quest_adapter.translate_embedded(tooltip)
            layout.fit_translated_tooltip(tooltip)
        end
    end
    if budget <= 0 then return end
    local owner_ok, owner = pcall(tooltip.GetOwner, tooltip)
    if not owner_ok or is_secret(owner) then owner_ok, owner = false, nil end
    local owner_updates = false
    if owner_ok and owner then
        local method_ok, method = pcall(function () return owner.UpdateTooltip end)
        owner_updates = method_ok and not is_secret(method) and type(method) == "function"
    end
    local self_ok, self_update = pcall(function () return tooltip.UpdateTooltip end)
    local refresh_ok, should_refresh = pcall(function ()
        return tooltip.shouldRefreshData
    end)
    local unit_dynamic = false
    if type(tooltip.GetUnit) == "function" then
        local unit_ok, _, unit = pcall(tooltip.GetUnit, tooltip)
        unit_dynamic = unit_ok and safe_string(unit) ~= nil
    end
    local kind = tooltip.uaForeverKind
    local dynamic = kind == "npc" or kind == "player" or kind == "aura"
        or kind == "character-stat"
        or unit_dynamic or owner_updates
        or self_ok and not is_secret(self_update) and type(self_update) == "function"
        or refresh_ok and not is_secret(should_refresh) and should_refresh == true
    if not dynamic then
        tooltip.uaForeverUpdateBudget = 0
        return
    end
    tooltip.uaForeverUpdateBudget = budget - 1
    -- Unit tooltips can be rewritten in place as threat and unit details change.
    -- The Unit post-call does not always run for those subsequent name writes.
    npc_adapter.refresh_name(tooltip)
    if tooltip.uaForeverKind == "player" then
        translate_player_tooltip_identity(tooltip)
    end
    local combat_ok, in_combat = false, false
    if type(_G.InCombatLockdown) == "function" then
        combat_ok, in_combat = pcall(_G.InCombatLockdown)
    end
    if combat_ok and not is_secret(in_combat) and in_combat == true
        and (tooltip.uaForeverKind == "npc" or tooltip.uaForeverKind == "player") then
        npc_adapter.refresh_subtitle(tooltip)
        local time_ok, now = pcall(_G.GetTime)
        now = time_ok and safe_number(now) or nil
        if now and now >= (tooltip.uaForeverUnitRefreshAt or 0) then
            tooltip.uaForeverUnitRefreshAt = now + 0.1
            rewrite_generic_lines(tooltip, nil, tooltip.uaForeverReservedFirst or 2,
                false, false)
            if tooltip.uaForeverKind == "npc" then
                quest_adapter.translate_embedded(tooltip)
            end
        end
    end
    local current_title = tooltip_line(tooltip, "Left", 1)
    current_title = safe_string(current_title)
    if current_title then
        translate_cursor_tooltip_title(tooltip, current_title)
        translate_object_tooltip_title(tooltip)
    end
    if tooltip.uaForeverKind == "object" then
        quest_adapter.translate_embedded(tooltip)
    end
    if owner_ok and is_character_stat_owner(owner) then
        -- Camelot appends weapon-skill rows after its first Show. A translated
        -- title does not prove that these later rows have been translated.
        tooltips.translate_character_stat(owner)
    end
    if owner_ok and owner then
        local fields_ok, object_type, quest_id = pcall(function ()
            return owner.objectType, owner.questID
        end)
        if fields_ok and safe_string(object_type) == "item" and safe_number(quest_id) then
            tooltips.refresh_quest_reward(tooltip, owner)
        end
    end
end

local function translate_appended_bag_tooltip_lines()
    local tooltip = _G.GameTooltip
    if not tooltip or tooltip.uaForeverKind ~= "item" then return end
    local first_index = (safe_number(tooltip.uaForeverItemLineCount) or 0) + 1
    item_adapter.translate_appended_lines(tooltip, first_index)
    layout.fit_item_tooltip(tooltip)
end

local function prepare_bag_tooltip_hooks()
    -- Build 70205 appends bag filters through this helper after the Item
    -- post-call. Hook the actual write: existing buttons have already copied
    -- OnEnterInternal from their mixin, and portraits use a separate method.
    local line_hooked = hooks.global("GameTooltip_AddNormalLine", function (tooltip, native)
        if is_shopping_tooltip(tooltip) then
            comparison.translate_native_line(tooltip, native)
            return
        end
        if tooltip ~= _G.GameTooltip then return end
        if tooltip.uaForeverKind ~= "item" then
            if type(tooltip.GetOwner) ~= "function" then return end
            local owner_ok, owner = pcall(tooltip.GetOwner, tooltip)
            if not owner_ok or is_secret(owner) or not owner then return end
            local bag_ok, bag_owner = pcall(function ()
                local getter = owner.GetBagID
                if not is_secret(getter) and type(getter) == "function" then return true end
                local parent_getter = owner.GetParent
                if is_secret(parent_getter) or type(parent_getter) ~= "function" then return false end
                local parent = parent_getter(owner)
                if is_secret(parent) or not parent then return false end
                getter = parent.GetBagID
                return not is_secret(getter) and type(getter) == "function"
            end)
            if not bag_ok or not bag_owner then return end
            if not tooltip.uaForeverSessionKey then begin_tooltip(tooltip, "generic") end
        end
        local count_ok, count = pcall(tooltip.NumLines, tooltip)
        count = count_ok and safe_number(count) or nil
        if count then item_adapter.translate_appended_lines(tooltip, count) end
    end)
    local portrait_hooked = hooks.global("ContainerFramePortraitButton_OnEnter",
        translate_appended_bag_tooltip_lines)
    hooks.global("ContainerFrameItemButton_OnEnter", function ()
        layout.fit_item_tooltip_once(_G.GameTooltip)
    end)
    return line_hooked or portrait_hooked
end

-- Shared tooltip frames/post-calls are initialized at login. Loading talents
-- only needs their late providers; do not revisit bags, maps or stat templates.
tooltips.prepare_player_spells = function ()
    if not tooltips.prepared then
        tooltips.prepare()
        return
    end
    prepare_talent_tooltip_hooks()
end

tooltips.prepare = function ()
    character_adapter.prepare()
    hooks.once("wardrobe-appearance-tooltip", function ()
        local registry = _G.EventRegistry
        if not registry or type(registry.RegisterCallback) ~= "function" then return false end
        registry:RegisterCallback("CollectionWardrobe.SetAppearanceTooltip",
            profile_callback("event:CollectionWardrobe.SetAppearanceTooltip", complete_appearance_tooltip), tooltips)
        return true
    end)
    hooks.global("MovementSpeed_OnEnter", function (frame)
        tooltips.translate_character_stat(frame)
    end, "character")
    if options.on_activity_change then
        options.on_activity_change("quest-pin-cache", function ()
            quest_pin_cache = setmetatable({}, { __mode = "k" })
        end)
    end
    prepare_map_surface_hooks()
    prepare_tooltip_frames()
    hooks.region_script(_G.GameTooltip, "OnUpdate", function (self, elapsed)
        if runtime.tooltip_profile_active then
            runtime.tooltip_profile_frame(safe_number(elapsed), self.uaForeverKind)
        end
        if self.uaForeverKind == "item" then
            player_aura_elapsed[self] = nil
            return
        end
        local accumulated = (player_aura_elapsed[self] or 0)
            + (safe_number(elapsed) or 0)
        if accumulated < 0.1 then
            player_aura_elapsed[self] = accumulated
            return
        end
        player_aura_elapsed[self] = 0
        -- Finding an unmarked owner walks up to ten parents. Do that at the
        -- same 10 Hz as the refresh, including non-aura tooltip rejection.
        -- Native aura setters still translate immediately; do not cache an
        -- owner classification across pooled-button reuse.
        if not tooltip_work_enabled("aura")
            or aura_tooltip_context(self) ~= "player" then return end
        after_aura_tooltip_rendered(self)
    end, "player-aura")
    prepare_comparison_manager()
    prepare_bag_tooltip_hooks()
    hooks.region_script(_G.GameTooltip, "OnUpdate", after_game_tooltip_update,
        "quest-reward")
    hooks.region(_G.GameTooltipTextLeft1, "SetText", function (region)
        if runtime.is_applying(region) then return end
        local tooltip = _G.GameTooltip
        if not tooltip then return end
        local ok, shown = pcall(tooltip.IsShown, tooltip)
        if ok and not is_secret(shown) and shown then
            if tooltip.uaForeverKind == "object"
                or world_cursor_owner(tooltip) then
                if is_minimap_tooltip(tooltip) then return end
                arm_tooltip_updates(tooltip, 3)
                schedule_tooltip_finalize(tooltip)
            elseif tooltip.uaForeverKind == "npc"
                or tooltip.uaForeverKind == "player" then
                arm_tooltip_updates(tooltip, 3)
            elseif type(tooltip.GetUnit) == "function" then
                local unit_ok, _, unit = pcall(tooltip.GetUnit, tooltip)
                if unit_ok and safe_string(unit) then
                    arm_tooltip_updates(tooltip, 3)
                end
            end
        end
    end)
    if tooltips.prepared then return end

    if not TooltipDataProcessor or not Enum or not Enum.TooltipDataType then
        dev_log.issue("TooltipDataProcessor недоступний")
        return
    end
    tooltips.prepared = true
    local types = Enum.TooltipDataType
    if types.EquipmentSet then
        add_tooltip_post_call(types.EquipmentSet, function (tooltip, data)
            if not tooltip_work_enabled("equipment-set") then return end
            local id = type(data) == "table" and not is_secret(data) and safe_number(data.id)
            begin_tooltip(tooltip, "equipment-set:" .. tostring(id or "native"), true)
            tooltip.uaForeverKind = "equipment-set"
            tooltip.uaForeverID = nil
            tooltip.uaForeverUpdateBudget = 0
            if not tooltip.uaForeverShowOriginal then
                rewrite_generic_lines(tooltip, nil, 1, false, false)
            end
            -- ProcessInfo calls Show after this post-call. The shared Show
            -- hook fits the completed text; no timer or per-line layout pass.
        end)
    end
    if types.Currency then
        add_tooltip_post_call(types.Currency, function (tooltip, data)
            if not tooltip_work_enabled("character-currency") then return end
            local id = type(data) == "table" and not is_secret(data) and safe_number(data.id)
            begin_tooltip(tooltip, "currency:" .. tostring(id or "native"), true)
            tooltip.uaForeverKind = "character-currency"
            tooltip.uaForeverID = nil
            if not tooltip.uaForeverShowOriginal then rewrite_generic_lines(tooltip, nil, 1) end
        end)
    end
    local function translate_pending_sell_price(tooltip)
        local pending = tooltip and tooltip.uaForeverSellPriceLine
        if not pending or tooltip.uaForeverShowOriginal then return false end
        local source, region = pending.source, pending.region
        if not source or not region then return false end
        local cached = runtime.get(region)
        if cached and cached.surface == tooltip
            and cached.slot == "item.sell-price"
            and cached.source == source then
            runtime.show_original(region, false)
            return true
        end
        local translated, _, source_kind, _, _, _, provenance =
            strings.find_ui_translation(source, region)
        if not translated or translated == source then return false end
        return set_tooltip_translation(tooltip, region, source, translated,
            "item.sell-price", nil, "generic", source_kind,
            false, false, nil, nil, provenance and provenance.source)
    end
    if types.Item then
        add_tooltip_post_call(types.Item, function (tooltip, data)
            if not tooltip_work_enabled("item") then return end
            runtime.metric("native_item_post_calls", tooltip,
                tooltip and tooltip.uaForeverGeneration)
            sync_tooltip_original_state(tooltip)
            prepare_comparison_manager()
            local managed_comparison = comparison_manager_owns(tooltip)
            if managed_comparison or is_shopping_tooltip(tooltip) then
                if not tooltip.uaForeverSessionKey then
                    begin_tooltip(tooltip, "comparison-pending")
                end
                tooltip.uaForeverKind = "item"
                if managed_comparison then
                    mark_managed_comparison(tooltip, data)
                    install_comparison_text_guards(tooltip)
                end
                bootstrap_comparison_translation(tooltip, data)
                if managed_comparison then
                    tooltip.uaForeverComparisonWriteReady = true
                end
            else
                safe_process(tooltip, data, "item", true)
            end
            if type(fojji.finish_item_lines) == "function" then
                fojji.finish_item_lines(tooltip)
            end
            translate_pending_sell_price(tooltip)
        end)
    end
    -- SetToyByItemID produces Toy (19), not Item, in build 70840. Keep its
    -- structured effect lines on the same item-rendering and layout route.
    if types.Toy then
        add_tooltip_post_call(types.Toy, function (tooltip, data)
            if not tooltip_work_enabled("item") then return end
            sync_tooltip_original_state(tooltip)
            safe_process(tooltip, data, "item", true)
            if type(fojji.finish_item_lines) == "function" then
                fojji.finish_item_lines(tooltip)
            end
        end)
    end
    local line_types = Enum.TooltipDataLineType
    if line_types and line_types.SellPrice
        and type(TooltipDataProcessor.AddLinePostCall) == "function" then
        add_line_post_call(line_types.SellPrice,
            function (tooltip)
                if not tooltip or not tooltip_work_enabled("item") then return end
                local count_ok, count = pcall(tooltip.NumLines, tooltip)
                count = count_ok and safe_number(count) or nil
                if not count or count < 1 then return end
                local source, region = tooltip_line(tooltip, "Left", count)
                source = safe_string(source)
                if not source or not region then return end
                tooltip.uaForeverSellPriceLine = {
                    source = source,
                    region = region,
                }
            end)
    end
    if types.Spell then
        add_tooltip_post_call(types.Spell, function (tooltip, data)
            if not tooltip_work_enabled("spell") then return end
            if tooltip.uaForeverKind == "trainer" then
                translate_trainer_tooltip(tooltip, data)
                return
            end
            local trait_handled = talent_adapter.translate_structured_data(
                tooltip, data)
            if trait_handled then return end
            if not tooltip.uaForeverTargetAuraMeasuring then
                local spell_data = spell_adapter.get_action_spell_data(tooltip, data)
                safe_process(tooltip, spell_data or data, "spell", true)
            end
        end)
    end
    if types.Macro then
        add_tooltip_post_call(types.Macro, function (tooltip, data)
            if not tooltip_work_enabled("spell") then return end
            local spell_data = spell_adapter.get_macro_spell_data(tooltip, data)
            if spell_data then safe_process(tooltip, spell_data, "spell", true) end
        end)
    end
    if types.Mount then
        add_tooltip_post_call(types.Mount, function (tooltip, data)
            if not tooltip_work_enabled("spell") then return end
            local spell_data = spell_adapter.get_mount_spell_data(tooltip, data)
            if spell_data then safe_process(tooltip, spell_data, "spell", true) end
        end)
    end
    if types.PetAction then
        add_tooltip_post_call(types.PetAction,
            function (tooltip, data)
                if not tooltip_work_enabled("spell") then return end
                local spell_data = spell_adapter.get_action_spell_data(tooltip, data)
                safe_process(tooltip, spell_data or data, "spell", true)
            end)
    end
    if types.UnitAura then
        add_tooltip_post_call(types.UnitAura,
            function (tooltip, data)
            if not tooltip_work_enabled("aura") then return end
                if tooltip.uaForeverTargetAuraMeasuring then return end
                mark_aura_tooltip(tooltip)
                safe_process(tooltip, data, "aura")
            end)
    end
    if type(TooltipDataProcessor.AddLinePostCall) == "function"
        and Enum.TooltipDataLineType then
        local line_types = Enum.TooltipDataLineType
        for _, line_type in ipairs({ line_types.SpellName,
            line_types.SpellPassive, line_types.SpellDescription }) do
            if line_type then
                add_line_post_call(line_type,
                    function (...)
                        if tooltip_work_enabled("spell") then
                            return talent_adapter.translate_structured_line(...)
                        end
                    end)
            end
        end
    end
    if types.Unit then
        add_tooltip_post_call(types.Unit, function (tooltip, data)
            safe_process(tooltip, data, "npc")
        end)
    end
    if types.Quest then
        add_tooltip_post_call(types.Quest, function (tooltip, data)
            safe_process(tooltip, data, "quest")
        end)
    end
    if types.QuestPartyProgress then
        add_tooltip_post_call(types.QuestPartyProgress, function (tooltip, data)
            -- A native rebuild may change counters and group members while
            -- the tooltip remains shown. Start a fresh claim generation each
            -- time, then cover any rows appended after the structured call.
            if not tooltip_work_enabled("quest") then return end
            safe_process(tooltip, data, "quest", true)
            schedule_tooltip_finalize(tooltip)
        end)
    end
    if types.Object then
        add_tooltip_post_call(types.Object, function (tooltip, data)
            if not tooltip_work_enabled("object") then return end
            safe_process(tooltip, data, "object")
            -- Build 70058 can clear and rebuild a world-object tooltip while
            -- GameTooltip stays shown. Its Left1 SetText hook then runs before
            -- the Object post-call and schedules work against the previous
            -- generation. Schedule again here, after process() has established
            -- the current object session, so the final visible rebuild keeps
            -- its translation on repeated mouseover.
            schedule_tooltip_finalize(tooltip)
        end)
    end

    local modifier_frame = CreateFrame("Frame")
    local function update_activity()
        if tooltip_work_enabled() or options.can_translate("translate_questie", "translate_string") then
            modifier_frame:RegisterEvent("MODIFIER_STATE_CHANGED")
        else modifier_frame:UnregisterEvent("MODIFIER_STATE_CHANGED") end
    end
    if options.on_activity_change then options.on_activity_change("tooltip-modifier-events", update_activity) end
    update_activity()
    modifier_frame:SetScript("OnEvent", function (_, _, key)
        if not options.original_tooltip_modifier_event(key) then return end
        tooltips.refresh_active()
    end)
end

tooltips.refresh_active = function ()
    local show = original_modifier_held() or not options.can_translate()
    local refreshed, previous_widths = {}, {}
    if questie.refresh_map_tooltips then questie.refresh_map_tooltips() end
    local function refresh_tooltip(tooltip)
        if not tooltip or refreshed[tooltip] then return end
        local current_questie
        if tooltip.uaForeverKind == "questie" then
            current_questie = questie.tooltip_current and questie.tooltip_current(tooltip)
            if not current_questie then return end
        end
        if tooltip.uaForeverKind == "equipment-slot" then
            local ok, owner, shown = pcall(function ()
                return tooltip:GetOwner(), tooltip:IsShown()
            end)
            if not ok or is_secret(owner) or not owner or is_secret(shown)
                or shown ~= true
                or tooltip.uaForeverSessionKey ~= "empty-equip:" .. tostring(owner) then return end
        end
        local minimap_button
        if tooltip.uaForeverKind == "minimap-button" then
            minimap_button = map_adapter.current_minimap_button(tooltip)
            if not minimap_button then return end
        elseif is_minimap_tooltip(tooltip) then
            return
        end
        refreshed[tooltip] = true
        local barber = addon_table.use("barber_ui")
        if tooltip.uaForeverKind == "barber" then
            if type(barber.refresh_tooltip) == "function" then barber.refresh_tooltip(tooltip) end
            return
        end
        if tooltip.uaForeverKind == "profession-recipe"
            and (type(profession_recipe_adapter.owns_tooltip) ~= "function"
                or not profession_recipe_adapter.owns_tooltip(tooltip)) then return end
        if tooltip.uaForeverKind == "item" then
            previous_widths[tooltip] = layout.safe_dimension(tooltip, "GetWidth")
        end
        tooltip.uaForeverShowOriginal = show
        show_tooltip_claims(tooltip, show, current_questie)
        tooltip_font_strings[tooltip] = nil
        local used = {}
        for _, fallback in pairs(tooltip.uaForeverFallback or {}) do
            if fallback.region then used[fallback.region] = true end
        end
        for _, fallback in pairs(tooltip.uaForeverFallback or {}) do
            if not fallback.region then
                for _, candidate in ipairs(visible_tooltip_font_strings(tooltip)) do
                    if not used[candidate] and not runtime.get(candidate)
                        and type(candidate.GetText) == "function" then
                        local ok, value = pcall(candidate.GetText, candidate)
                        if ok and not is_secret(value)
                            and value == fallback.translated then
                            fallback.region = candidate
                            used[candidate] = true
                            break
                        end
                    end
                end
            end
            if fallback.region and fallback.region.SetText then
                local name_disabled = fallback.category
                    and fallback.slot:match("%.name$")
                    and not (options.name_enabled and options.name_enabled(fallback)
                        or not options.name_enabled and options.translate_name(fallback.category))
                local domain_disabled = not runtime.allowed(fallback) or fallback.option
                    and not options.can_translate(fallback.option)
                for _, option in ipairs(fallback.options or {}) do
                    if not options.can_translate(option) then domain_disabled = true end
                end
                runtime.set_fallback_text(fallback.region,
                    (show or name_disabled or domain_disabled
                        or (not fallback.force and not options.is_bilingual_tooltip()))
                        and "" or fallback.translated)
            end
        end
        if not show then
            local native = native_tooltip_data[tooltip]
            if is_shopping_tooltip(tooltip) then
                if reapply_comparison_claims(tooltip)
                    or translate_shopping_tooltip(tooltip) then
                    tooltip.uaForeverComparisonManagedPending = nil
                    tooltip.uaForeverComparisonFallbackGeneration =
                        tooltip.uaForeverGeneration
                end
                comparison.translate_native_tail(tooltip)
            elseif tooltip.uaForeverKind == "profession-recipe" then
                if type(profession_recipe_adapter.refresh_tooltip) == "function" then
                    profession_recipe_adapter.refresh_tooltip(tooltip)
                end
            elseif tooltip.uaForeverKind == "talent" then
                talent_adapter.refresh(tooltip)
            elseif minimap_button then
                map_adapter.translate_minimap_button_lines(tooltip, minimap_button)
            elseif tooltip.uaForeverKind == "character-stat" then
                local owner_ok, owner = pcall(tooltip.GetOwner, tooltip)
                if owner_ok and owner then tooltips.translate_character_stat(owner) end
            elseif tooltip.uaForeverKind == "equipment-slot" then
                local source, region = tooltip_line(tooltip, "Left", 1)
                if region and not runtime.get(region) then
                    prepare_equipment_slot_title(tooltip, region, source)
                end
            elseif native and native.generation == tooltip.uaForeverGeneration
                and native.kind == tooltip.uaForeverKind
                and native.id == tooltip.uaForeverID then
                safe_process(tooltip, native.data, native.kind)
            elseif tooltip.uaForeverID and (tooltip.uaForeverKind == "spell"
                or tooltip.uaForeverKind == "aura" or tooltip.uaForeverKind == "npc"
                or tooltip.uaForeverKind == "quest" or tooltip.uaForeverKind == "object") then
                -- Item claims already contain both native and translated text;
                -- rebuilding from only itemID would discard the full-link cache.
                safe_process(tooltip, { uaForeverID = tooltip.uaForeverID,
                    id = tooltip.uaForeverID, spellID = tooltip.uaForeverID },
                    tooltip.uaForeverKind)
            elseif tooltip.uaForeverKind ~= "questie" then
                translate_generic_tooltip_content(tooltip)
            end
            -- The native post-call normally ends with Show(), which lays out
            -- appended, wrapping lines. A manual mode/Shift refresh runs outside
            -- that lifecycle and must request the same layout after item rows.
            if tooltip.uaForeverKind == "item" and tooltip.uaForeverBilingualLines
                and type(tooltip.Show) == "function"
                and runtime.can_write_text(tooltip) then
                pcall(tooltip.Show, tooltip)
            end
        end
        local fitted = fojji.refresh_tooltip and fojji.refresh_tooltip(tooltip)
        if not fitted then layout.fit_current_tooltip(tooltip) end
    end
    -- A primary Show can rebuild its comparisons. Process it first, then each
    -- remaining surface once, including comparisons missing from active_tooltips.
    if active_tooltips[_G.GameTooltip] then refresh_tooltip(_G.GameTooltip) end
    for tooltip in pairs(active_tooltips) do refresh_tooltip(tooltip) end
    each_shopping_tooltip(refresh_tooltip)
    comparison.reanchor_if_changed(previous_widths)
end
