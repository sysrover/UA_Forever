local _, addon_table = ...

local popup_ui = addon_table.use("popup_ui")
local surface_text = assert(addon_table.forever_surface_ui,
    "UA Forever surface UI catalog is not loaded").menus
local tooltip_text = addon_table.forever_tooltip_ui
local auto_scan = addon_table.use("auto_scan")
local strings = addon_table.use("strings")
local fonts = addon_table.use("fonts")
local options = addon_table.use("options")
local scheduler = addon_table.use("translation_scheduler")
local runtime = addon_table.use("translation_runtime")
local resolver = addon_table.use("translation_resolver")
local renderer = addon_table.use("spell_template_renderer")
local item_db = addon_table.use("item_client_db")
local utils = addon_table.use("utils")
local hooks = addon_table.use("translation_hooks").bind("popup_ui")

local purchase_dialogs = {
    CONFIRM_PURCHASE_TOKEN_ITEM = true,
    CONFIRM_PURCHASE_NONREFUNDABLE_ITEM = true,
}

local enchant_replacement_dialogs = {
    REPLACE_ENCHANT = true,
    TRADE_REPLACE_ENCHANT = true,
    REPLACE_TRADESKILL_ENCHANT = true,
}

local dynamic_dialogs = {
    ADDON_ACTION_FORBIDDEN = true,
    CONFIRM_SAVE_EQUIPMENT_SET = true,
    DEATH = true,
    XP_LOSS = true, VOICE_CHAT_JOIN_GROUP = true,
    GROUP_INVITE_CONFIRMATION = true, PARTY_INVITE = true,
    DUEL_REQUESTED = true, DUEL_TO_THE_DEATH_REQUESTED = true,
    PET_BATTLE_PVP_DUEL_REQUESTED = true, TRADE = true,
    CHAT_CHANNEL_INVITE = true, CONFIRM_SUMMON = true,
    CONFIRM_SUMMON_STARTING_AREA = true, CONFIRM_SUMMON_SCENARIO = true,
    QUEST_ACCEPT = true, QUEST_ACCEPT_LOG_FULL = true,
    UNLEARN_SKILL = true, UNLEARN_SKILL_GAMEPAD = true,
}

local group_invite_dialogs = {
    GROUP_INVITE_CONFIRMATION = true, PARTY_INVITE = true,
}

local menu_walks = {
    popup = { id = "rendered-static-popup", surface = "popup",
        owner = "menus", reason = "ANONYMOUS_POPUP_LAYOUT" },
}

local function capture_auto_frame(frame)
    if frame and type(auto_scan.diagnostics_enabled) == "function"
        and auto_scan.diagnostics_enabled()
        and type(strings.capture_frame) == "function" then
        strings.capture_frame(frame)
    end
end

local function popup_text_region(dialog)
    if not dialog then return nil end
    if type(dialog.GetTextFontString) == "function" then
        local ok, region = pcall(dialog.GetTextFontString, dialog)
        if ok and region then return region end
    end
    local name
    if type(dialog.GetName) == "function" then
        local ok, value = pcall(dialog.GetName, dialog)
        if ok and type(value) == "string" then name = value end
    end
    return dialog.text or dialog.Text or name and _G[name .. "Text"]
end

local function pad_confirmation(dialog)
    if not dialog then return end
    dialog.uaForeverButtonPadding = nil
    local which = dialog.which
    if which ~= "CONFIRM_RESET_INSTANCES" and which ~= "ABANDON_QUEST"
        and which ~= "ABANDON_QUEST_WITH_ITEMS" then return end
    if runtime.combat_locked()
        or type(dialog.GetHeightPadding) ~= "function"
        or type(dialog.SetHeightPadding) ~= "function" then return end
    local ok, padding = pcall(dialog.GetHeightPadding, dialog)
    if not ok or runtime.is_secret_value(padding)
        or type(padding) ~= "number" then return end
    if not runtime.can_write_text(dialog) then return end
    -- Init resets padding on every reuse; the following native Resize applies
    -- this extra space without accumulating it or affecting another dialog.
    pcall(dialog.SetHeightPadding, dialog, padding + 12)
end

local function fit_popup_button_padding(dialog, region)
    local buttons, spacer = dialog.ButtonContainer, dialog.TopSpacer
    if not buttons or not spacer or not region then return false end
    local shown = buttons:IsShown()
    local fixed_height = dialog:GetFixedHeight()
    local lines = region:GetNumLines()
    local top_inset = spacer:GetHeight()
    local padding = dialog:GetHeightPadding()
    if runtime.is_secret_value(shown) or runtime.is_secret_value(fixed_height)
        or runtime.is_secret_value(lines) or runtime.is_secret_value(top_inset)
        or runtime.is_secret_value(padding) or type(lines) ~= "number"
        or type(top_inset) ~= "number" or type(padding) ~= "number" then return false end

    local previous = dialog.uaForeverButtonPadding or 0
    local base = padding - previous
    local extra = 0
    if shown and not fixed_height and lines > 0 then
        -- The native padding already accounts for the top spacer, which the
        -- layout excludes from its bounds. Reserve a separate bottom inset.
        local bottom_inset = 8 + 4 * math.min(lines - 1, 2)
        extra = math.max(0, top_inset + bottom_inset - base)
    end
    if extra == previous then return false end
    dialog:SetHeightPadding(base + extra)
    dialog.uaForeverButtonPadding = extra
    return true
end

local function resize_popup_for_text(dialog, text, region)
    if not dialog or type(text) ~= "string" or type(dialog.Resize) ~= "function"
        or runtime.combat_locked() or not runtime.can_write_text(dialog) then return end
    local ok, padding_changed = pcall(fit_popup_button_padding, dialog,
        region or popup_text_region(dialog))
    if not (ok and padding_changed) and dialog.uaForeverLayoutText == text then return end
    dialog.uaForeverLayoutText = nil
    if pcall(dialog.Resize, dialog) then dialog.uaForeverLayoutText = text end
end

local function translate_and_capture_frame(dialog)
    if not dialog then return end
    if type(strings.translate_frame) == "function" then
        strings.translate_frame(dialog, nil, menu_walks.popup)
    end
    local region = popup_text_region(dialog)
    local claim = region and runtime.get(region)
    if claim then
        local ok, text = pcall(region.GetText, region)
        text = ok and runtime.safe_string_or_nil(text) or nil
        if text and text == claim.translated and text ~= claim.source then
            resize_popup_for_text(dialog, text, region)
        end
    end
    capture_auto_frame(dialog)
end

local function format_enchant_replacement(region)
    local ok, existing, replacement = pcall(function ()
        return region.text_arg1, region.text_arg2
    end)
    if not ok then return end
    existing = runtime.safe_string_or_nil(existing)
    replacement = runtime.safe_string_or_nil(replacement)
    local template = runtime.safe_string_or_nil(_G.REPLACE_ENCHANT)
    if not existing or not replacement or not template then return end

    local ukrainian = resolver.find_ui(template, region)
    if not ukrainian and not template:find('\\"', 1, true) then
        -- The decoded GlobalStrings entry stores the quotes with backslashes.
        ukrainian = resolver.find_ui((template:gsub('"', '\\"')), region)
    end
    if not ukrainian then return end
    local translate_effect = tooltip_text.translate_item_modification
    return renderer.format_arguments(ukrainian,
        translate_effect(existing) or existing, translate_effect(replacement) or replacement)
end

local function translate_dynamic_popup(dialog)
    if not dialog then return end
    local enchant_replacement = enchant_replacement_dialogs[dialog.which]
    if not enchant_replacement and not dynamic_dialogs[dialog.which] then return end
    local region = popup_text_region(dialog)
    if not region or type(region.GetText) ~= "function" then return end
    local ok, source = pcall(region.GetText, region)
    source = ok and runtime.safe_string_or_nil(source) or nil
    if not source then return end
    local translated
    if enchant_replacement then
        translated = format_enchant_replacement(region)
    elseif dialog.which == "ADDON_ACTION_FORBIDDEN" then
        local template = runtime.safe_string_or_nil(_G.ADDON_ACTION_FORBIDDEN)
        if not template then return end
        local ukrainian = resolver.find_ui(template:gsub("\n", "\\n"), region)
        if ukrainian then
            translated = renderer.render_format(template:gsub("\\n", "\n"),
                ukrainian:gsub("\\n", "\n"), source)
        end
    else
        -- A player or destination name may already be Ukrainian within the native message.
        translated = resolver.find_ui(source, region)
    end
    if not translated or translated == source then return end
    if runtime.apply(region, {
        owner = "popup", slot = "dynamic.message", source = source,
        translated = translated, option = "translate_string",
        priority = runtime.PRIORITY.CONTEXT,
    }) then
        resize_popup_for_text(dialog, translated)
    end
end

local function translate_shard_transfer_countdown(dialog, region)
    if dialog.which ~= "SHARD_TRANSFER_IMMINENT_EVENT"
        or runtime.is_applying(region) then return end
    local ok, source = pcall(region.GetText, region)
    source = ok and runtime.safe_string_or_nil(source) or nil
    if not source then return end
    local claim = runtime.get(region)
    local translated = claim and claim.slot == "shard-transfer.countdown"
        and claim.source == source and claim.translated or resolver.find_ui(source, region)
    if not translated or translated == source then return end
    -- The native update resizes the dialog immediately after writing this line.
    runtime.apply(region, {
        owner = "popup", slot = "shard-transfer.countdown", source = source,
        translated = translated, option = "translate_string", section = "popups",
        priority = runtime.PRIORITY.CONTEXT, reapply_cached = true,
        defer_if_protected = false,
    })
end

local function translate_exit_countdown(dialog)
    local region = popup_text_region(dialog)
    if not region or type(region.GetText) ~= "function" then return end
    local ok, source = pcall(region.GetText, region)
    local count = ok and type(source) == "string"
        and (source:match("^(%d+) Seconds until exit$")
            or source:match("^(%d+) Seconds until logout$"))
    if not count then return end
    local applied = runtime.apply(region, {
        owner = "popup", slot = dialog.which == "CAMP"
            and "logout.countdown" or "quit.countdown", source = source,
        translated = surface_text.quit_countdown(count),
        priority = runtime.PRIORITY.CONTEXT,
    })
    if applied then resize_popup_for_text(dialog, surface_text.quit_countdown(count)) end
end

local function popup_button(dialog, getter)
    if not dialog then return end
    local button
    if type(dialog[getter]) == "function" then
        local ok, value = pcall(dialog[getter], dialog)
        if ok then button = value end
    end
    if not button then
        local number = getter:match("(%d+)$")
        local name
        if type(dialog.GetName) == "function" then
            local ok, value = pcall(dialog.GetName, dialog)
            if ok and type(value) == "string" then name = value end
        end
        button = dialog["button" .. number]
            or name and _G[name .. "Button" .. number]
    end
    return button
end

local function translate_button_label(button, section)
    if not button or type(button.GetFontString) ~= "function" then return end
    local text_ok, region = pcall(button.GetFontString, button)
    if text_ok then strings.translate_region(region, nil, nil, nil, nil, nil, section) end
end

local function translate_popup_button(dialog, getter)
    translate_button_label(popup_button(dialog, getter))
end

local function translate_purchase_cost(dialog, cost)
    local read_ok, index = pcall(function ()
        local data = dialog.data
        if runtime.is_secret_value(data) then return nil end
        return type(data) == "table" and data.index or nil
    end)
    if not read_ok or runtime.is_secret_value(index) or type(index) ~= "number"
        or type(_G.GetMerchantItemCostItem) ~= "function" then return cost end
    -- Build 70938 builds at most three cost slots. Read only their currency
    -- names; the native quantities, textures, item links and money stay intact.
    for slot = 1, 3 do
        local ok, _, _, _, name = pcall(_G.GetMerchantItemCostItem, index, slot)
        name = ok and runtime.safe_string_or_nil(name) or nil
        if name and name ~= "" then
            local translated = resolver.find_ui(name)
            if translated and translated ~= name then
                local literal = name:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
                local original = cost
                cost = cost:gsub("(%d%s+)" .. literal .. "()", function (quantity, after)
                    local following = original:sub(after, after)
                    if following == "" or following == "," then
                        return quantity .. translated
                    end
                    return quantity .. name
                end)
            end
        end
    end
    return cost
end

local function translate_purchase_item(dialog)
    if not dialog or not purchase_dialogs[dialog.which] then return false end
    local ok, item_frame = pcall(function () return dialog:GetItemFrame() end)
    if not ok or not item_frame then return false end
    local read_ok, region, link, source = pcall(function ()
        return item_frame.Text, item_frame.link, item_frame.Text:GetText()
    end)
    link = read_ok and runtime.safe_string_or_nil(link) or nil
    source = read_ok and runtime.safe_string_or_nil(source) or nil
    local item_id = link and utils.item_id_from_link(link)
    local translated = item_id and item_db.get_name(item_id)
    if not source or not translated or source == translated then return false end
    return runtime.apply(region, {
        owner = "popup", slot = "item.name", category = "item",
        option = "translate_item", source = source, translated = translated,
        instance = item_id, priority = runtime.PRIORITY.DOMAIN,
        defer_if_protected = false,
        after_apply = function ()
            if runtime.combat_locked() or not runtime.can_write_text(region) then return end
            -- The native card gives its wrapped name a fixed 38-unit height.
            -- Expand only when the full translated name exceeds that space.
            local measured, height, current = pcall(function ()
                return region:GetStringHeight(), region:GetHeight()
            end)
            if measured and not runtime.is_secret_value(height)
                and not runtime.is_secret_value(current)
                and type(height) == "number" and type(current) == "number"
                and height > current then
                if pcall(region.SetHeight, region, height) then
                    item_frame.uaForeverPurchaseHeight = item_frame.uaForeverPurchaseHeight or current
                    if runtime.can_write_text(item_frame) then pcall(item_frame.Layout, item_frame) end
                end
            end
        end,
    })
end

local function translate_purchase_popup(dialog)
    if not dialog or not purchase_dialogs[dialog.which] then return false end
    local region = popup_text_region(dialog)
    local ok, source = pcall(function () return region:GetText() end)
    source = ok and runtime.safe_string_or_nil(source) or nil
    local template = runtime.safe_string_or_nil(_G[dialog.which])
    local changed = false
    if source and template and renderer.matches_format(template, source) then
        local target = resolver.find_ui(template, region)
        local translated = target and renderer.render_format(template, target, source,
            function (value, _, argument)
                if argument == 1 then return translate_purchase_cost(dialog, value) end
                return value
            end)
        if translated and translated ~= source then
            changed = runtime.apply(region, {
                owner = "popup", slot = "purchase.message", option = "translate_string",
                source = source, translated = translated, priority = runtime.PRIORITY.CONTEXT,
                defer_if_protected = false,
            })
        end
    end
    changed = translate_purchase_item(dialog) or changed
    translate_popup_button(dialog, "GetButton1")
    translate_popup_button(dialog, "GetButton2")
    if changed and not runtime.combat_locked() and runtime.can_write_text(dialog) then
        pcall(dialog.Resize, dialog)
    end
    return true
end

local function after_purchase_item_display(item_frame)
    -- Restore any expanded card before this pooled frame is used again.
    local height = item_frame.uaForeverPurchaseHeight
    if height and not runtime.combat_locked() and runtime.can_write_text(item_frame.Text) then
        local ok, scaled = pcall(function () return item_frame.Text:GetScaledDesiredHeight() end)
        if ok and not runtime.is_secret_value(scaled)
            and type(scaled) == "number" and scaled > 0 then height = scaled end
        if pcall(item_frame.Text.SetHeight, item_frame.Text, height) then
            item_frame.uaForeverPurchaseHeight = nil
        end
    end
    local ok, dialog, shown = pcall(function ()
        local parent = item_frame:GetParent()
        return parent, parent:IsShown()
    end)
    if ok and not runtime.is_secret_value(shown) and shown == true
        and purchase_dialogs[dialog.which] and translate_purchase_item(dialog)
        and not runtime.combat_locked() and runtime.can_write_text(dialog) then
        pcall(dialog.Resize, dialog)
    end
end

local function prepare_group_invite_buttons(dialog)
    if not dialog or not group_invite_dialogs[dialog.which] then return end
    for _, getter in ipairs({ "GetButton1", "GetButton2" }) do
        local button = popup_button(dialog, getter)
        if button and type(button.GetFontString) == "function" then
            local text_ok, region = pcall(button.GetFontString, button)
            if text_ok and region then
                local function refresh(written)
                    -- The dialog and its buttons are pooled. A stored hook
                    -- must only translate the current visible invitation.
                    if not group_invite_dialogs[dialog.which]
                        or popup_button(dialog, getter) ~= button then return end
                    local shown_ok, shown = pcall(dialog.IsShown, dialog)
                    if not shown_ok or runtime.is_secret_value(shown)
                        or shown ~= true then return end
                    local current_ok, current = pcall(button.GetFontString, button)
                    if not current_ok or not current
                        or (written and written ~= button and written ~= current)
                        or runtime.is_applying(current) then return end
                    -- Keep the shared runtime's protected/secret-value and
                    -- combat guards; only the existing label is translated.
                    strings.translate_region(current)
                end
                -- Native code can write through either the Button or its
                -- FontString after the initial popup translation pass.
                hooks.region(button, "SetText", refresh)
                hooks.region(button, "SetFormattedText", refresh)
                hooks.region(region, "SetText", refresh)
                hooks.region(region, "SetFormattedText", refresh)
                refresh()
            end
        end
    end
end

local function translate_home_popup(dialog)
    if not dialog then return false end
    local shown_ok, shown = pcall(dialog.IsShown, dialog)
    if not shown_ok or not shown then return false end
    local region = popup_text_region(dialog)
    local text_ok, source
    if region then text_ok, source = pcall(region.GetText, region) end
    if not text_ok or type(source) ~= "string"
        or source:gsub("%s+", " "):match("^%s*(.-)%s*$") ~=
            "Do you want to make Thunderbrew Distillery your new home?" then
        return false
    end
    if strings.translate_region(region) and type(dialog.Resize) == "function" then
        pcall(dialog.Resize, dialog)
    end
    translate_popup_button(dialog, "GetButton1")
    translate_popup_button(dialog, "GetButton2")
    return true
end

local function translate_resurrection_popup(dialog)
    if not dialog then return false end
    local shown_ok, shown = pcall(dialog.IsShown, dialog)
    if not shown_ok or not shown then return false end
    local region = popup_text_region(dialog)
    if not region or type(region.GetText) ~= "function" then return false end
    local text_ok, source = pcall(region.GetText, region)
    if not text_ok or type(source) ~= "string" then return false end
    local normalized = source:gsub("%s+", " ")
    local name, seconds = normalized:match(
        "^(.-) wants to resurrect you and will be able to in (%d+) seconds?$")
    local sickness
    if not name then
        name, seconds = normalized:match(
            "^(.-) wants to resurrect you and will be able to in (%d+) seconds?%. You will be afflicted with resurrection sickness%.$")
        sickness = name ~= nil
    end
    if not name then
        name = normalized:match("^(.-) wants to resurrect you$")
        if not name then
            name = normalized:match(
                "^(.-) wants to resurrect you%. You will be afflicted with resurrection sickness%.$")
            sickness = name ~= nil
        end
    end
    if not name then return false end
    local translated = surface_text.resurrection(name, seconds, sickness)
    local applied = runtime.apply(region, {
        owner = "popup", slot = "resurrection.message", source = source,
        translated = translated, priority = runtime.PRIORITY.CONTEXT,
    })
    if applied then resize_popup_for_text(dialog, translated) end
    translate_popup_button(dialog, "GetButton1")
    translate_popup_button(dialog, "GetButton2")
    return true
end

local function refresh_home_popups(which, data)
    local find = _G.StaticPopup_FindVisible
    if type(find) == "function" and which then
        local ok, dialog = pcall(find, which, data)
        if ok and (translate_home_popup(dialog)
            or translate_resurrection_popup(dialog)) then return end
    end
    for index = 1, 4 do
        local dialog = _G["StaticPopup" .. index]
        if translate_home_popup(dialog) or translate_resurrection_popup(dialog) then
            return
        end
    end
end

local function refresh_and_scan_popups(which, data)
    refresh_home_popups(which, data)
    local find = _G.StaticPopup_FindVisible
    if type(find) == "function" and which then
        local ok, dialog = pcall(find, which, data)
        if ok and dialog then
            translate_purchase_popup(dialog)
            prepare_group_invite_buttons(dialog)
            translate_dynamic_popup(dialog)
            translate_and_capture_frame(dialog)
            return
        end
    end
    for index = 1, 4 do
        local dialog = _G["StaticPopup" .. index]
        local shown_ok, shown = dialog and pcall(dialog.IsShown, dialog)
        if shown_ok and shown then
            translate_purchase_popup(dialog)
            prepare_group_invite_buttons(dialog)
            translate_dynamic_popup(dialog)
            translate_and_capture_frame(dialog)
        end
    end
end

local function after_static_popup_show(which, _, _, data)
    -- The bind-point text and buttons can be assigned after StaticPopup_Show
    -- returns, so inspect the rendered popup on the next frame as well.
    scheduler.request("home-popup:immediate", nil, function()
        refresh_and_scan_popups(which, data)
    end)
    scheduler.request("home-popup:retry", nil, function()
        refresh_and_scan_popups(which, data)
    end, 0.1)
    local find = _G.StaticPopup_FindVisible
    if type(find) ~= "function" then return end
    local ok, dialog = pcall(find, which, data)
    if not ok or not dialog then return end
    -- StaticPopup frames are pooled. A new show may reset native dimensions
    -- even when its translated countdown/message equals the previous show.
    dialog.uaForeverLayoutText = nil
    local region = popup_text_region(dialog)
    if translate_purchase_popup(dialog) then return end
    if dynamic_dialogs[which] or enchant_replacement_dialogs[which] then
        prepare_group_invite_buttons(dialog)
        translate_dynamic_popup(dialog)
        translate_popup_button(dialog, "GetButton1")
        translate_popup_button(dialog, "GetButton2")
        if which == "DEATH" then translate_popup_button(dialog, "GetButton4") end
        return
    end
    if which ~= "GENERIC_CONFIRMATION" and which ~= "QUIT" and which ~= "CAMP"
        and not translate_home_popup(dialog)
        and not translate_resurrection_popup(dialog) then return end
    if which == "QUIT" or which == "CAMP" then
        translate_exit_countdown(dialog)
    elseif data and data.text == _G.SELL_ALL_JUNK_ITEMS_POPUP then
        if strings.translate_region(region) and type(dialog.Resize) == "function" then
            pcall(dialog.Resize, dialog)
        end
    end
    translate_popup_button(dialog, "GetButton1")
    translate_popup_button(dialog, "GetButton2")
end

local function after_static_popup_update(dialog)
    if not dialog then return end
    local which = dialog.which
    if which == "QUIT" or which == "CAMP" then
        translate_exit_countdown(dialog)
    elseif which == "DEATH" then
        -- The expiration formatter and DEATH.OnUpdate rewrite the message and
        -- release button every frame. Translate after both native callbacks.
        -- Native Resize also ran with English text, so refit the final message.
        dialog.uaForeverLayoutText = nil
        translate_dynamic_popup(dialog)
        translate_popup_button(dialog, "GetButton1")
        translate_popup_button(dialog, "GetButton4")
    elseif which == "RESURRECT" or which == "RESURRECT_NO_SICKNESS" then
        translate_resurrection_popup(dialog)
    elseif which == "XP_LOSS" or which == "CONFIRM_SUMMON" or which == "CONFIRM_SUMMON_STARTING_AREA"
        or which == "CONFIRM_SUMMON_SCENARIO" then
        -- GetExpirationText rewrites the native message as timeleft changes.
        translate_dynamic_popup(dialog)
    end
end

local function translate_cinematic_close_dialog(dialog)
    if not dialog then return end
    strings.translate_region(popup_text_region(dialog), nil,
        "cinematic.message", nil, nil, nil, "popups")
    for _, suffix in ipairs({ "ConfirmButton", "ResumeButton" }) do
        local button = _G["CinematicFrameCloseDialog" .. suffix]
        if button and type(button.GetFontString) == "function" then
            local ok, region = pcall(button.GetFontString, button)
            if ok then
                strings.translate_region(region, nil,
                    "cinematic." .. suffix, nil, nil, nil, "popups")
            end
        end
    end
end

local function translate_special_popup_label(region)
    return strings.translate_region(region, nil, nil, nil, nil, nil, "popups")
end

local function after_special_popup_show(dialog)
    if not dialog or runtime.is_secret_value(dialog) then return end
    if dialog == _G.BankCleanUpConfirmationPopup then
        -- OnShow has already selected the confirmation for the current bank tab.
        local changed = translate_special_popup_label(dialog.Text)
        local checkbox = dialog.HidePopupCheckbox
        translate_special_popup_label(checkbox and checkbox.Label)
        translate_button_label(dialog.AcceptButton, "popups")
        translate_button_label(dialog.CancelButton, "popups")
        if changed and not runtime.combat_locked() and runtime.can_write_text(dialog) then
            pcall(dialog.Layout, dialog)
        end
    elseif dialog == _G.PVPReadyPopup then
        local status = _G.ReadyStatus
        local ok, parent = pcall(function () return status and status:GetParent() end)
        if ok and not runtime.is_secret_value(parent) and parent == dialog then
            translate_special_popup_label(status.ReadyCheck)
        end
    end
end

local translate_war_game_title = strings.formatted_callback(
    translate_special_popup_label, nil, "war-game.title", nil, "popups")

local function after_war_game_setup(_, challenger, battleground)
    local dialog = _G.PVPFramePopup
    if not dialog then return end
    translate_war_game_title(dialog.title, _G.WARGAME_CHALLENGED, challenger, battleground)
    translate_button_label(_G.PVPFramePopupAcceptButton, "popups")
    translate_button_label(_G.PVPFramePopupDeclineButton, "popups")
end

local function translate_war_game_timer(region, source)
    if runtime.is_applying(region) then return end
    source = runtime.safe_string_or_nil(source)
    if not source then
        runtime.invalidate(region)
        return
    end
    local claim = runtime.get(region)
    local translated = claim and claim.slot == "war-game.timer"
        and claim.source == source and claim.translated
        or source:gsub("%a+", addon_table.forever_surface_ui.map_labels.battlefield_time_units)
    if translated ~= source then
        runtime.apply(region, { owner = "popup", slot = "war-game.timer", source = source,
            translated = translated, option = "translate_string", section = "popups",
            priority = runtime.PRIORITY.CONTEXT, reapply_cached = true })
    end
end

local token_balance_display = setmetatable({}, { __mode = "k" })
local function translate_token_balance(html, source)
    source = runtime.safe_string_or_nil(source)
    token_balance_display[html] = source
    if runtime.is_applying(html) then return end
    local claim = runtime.get(html)
    if claim and source ~= claim.source then runtime.invalidate(html) end
    if not source or not options.section_enabled("popups") then return end
    local template = runtime.safe_string_or_nil(_G.TOKEN_REDEEM_BALANCE_FORMAT)
    local prefix = runtime.safe_string_or_nil(_G.HTML_START_CENTERED)
    local suffix = runtime.safe_string_or_nil(_G.HTML_END)
    if not template or not prefix or not suffix then return end
    local ukrainian = resolver.find_ui(template)
    local translated = ukrainian and renderer.render_format(prefix .. template .. suffix,
        prefix .. ukrainian .. suffix, source)
    if not translated or translated == source then return end
    -- The redemption panel renders its balance through SimpleHTML.
    runtime.apply(html, { owner = "popup", slot = "token-redemption.balance", source = source,
        translated = translated, option = "translate_string", section = "popups",
        priority = runtime.PRIORITY.CONTEXT, defer_if_protected = false,
        visible_matches = function (_, expected)
            return token_balance_display[html] == expected
        end })
end

popup_ui.prepare = function ()
    hooks.global("StaticPopup_Show", after_static_popup_show)
    hooks.global("StaticPopup_OnUpdate", after_static_popup_update)
    hooks.global("StaticPopupSpecial_Show", after_special_popup_show)
    hooks.global("PVPFramePopup_SetupPopUp", after_war_game_setup)
    local war_game = _G.PVPFramePopup
    hooks.region(war_game and war_game.timer, "SetText", translate_war_game_timer)
    local redemption = _G.WowTokenRedemptionFrame
    local balance = redemption and redemption.RightDisplay and redemption.RightDisplay.Format
    if balance then
        fonts.register_html(balance, { P = _G.GameFontNormal })
        hooks.region(balance, "SetText", translate_token_balance, nil, true)
    end
    for index = 1, 4 do
        local dialog = _G["StaticPopup" .. index]
        hooks.region(dialog, "Init", pad_confirmation)
        hooks.region(popup_text_region(dialog), "SetText", function (region)
            translate_shard_transfer_countdown(dialog, region)
        end)
        local ok, item_frame = pcall(function () return dialog:GetItemFrame() end)
        if ok then
            hooks.region(item_frame, "DisplayInfo", after_purchase_item_display)
            hooks.region(item_frame, "DisplayInfoFromStandardCallback", after_purchase_item_display)
        end
        hooks.region_script(dialog, "OnShow", function()
            prepare_group_invite_buttons(dialog)
            scheduler.request("home-popup:on-show", nil, refresh_and_scan_popups)
        end)
        prepare_group_invite_buttons(dialog)
    end

    -- This XML-owned confirmation bypasses StaticPopup_Show in build 70205.
    local cinematic = _G.CinematicFrame
    local dialog = cinematic and cinematic.closeDialog
        or _G.CinematicFrameCloseDialog
    hooks.region_script(dialog, "OnShow", translate_cinematic_close_dialog,
        "cinematic-close")
    translate_cinematic_close_dialog(dialog)
end
