local _, addon_table = ...

local mail_ui = addon_table.use("mail_ui")
local strings = addon_table.use("strings")
local registry = addon_table.use("translation_registry")
local resolver = addon_table.use("translation_resolver")
local runtime = addon_table.use("translation_runtime")
local fonts = addon_table.use("fonts")
local tooltips = addon_table.use("tooltips")
local item_db = addon_table.use("item_client_db")
local entries = addon_table.use("entries")
local utils = addon_table.use("utils")
local delivery_headers = addon_table.forever_surface_ui.mail.item_deliveries
local system_headers = addon_table.forever_surface_ui.mail.system_headers
local letter_bodies = addon_table.forever_surface_ui.mail.letter_bodies
local hooks = addon_table.use("translation_hooks").bind("mail_ui")

local original_mail_widths = setmetatable({}, { __mode = "k" })
local letter_body_display
local letter_body_source, letter_body_id
local letter_index, letter_index_player
local letter_sender_label
local hidden_letter_sender

local function letter_body_matches(_, expected)
    return letter_body_display == expected
end

local function current_mail_id()
    local id = _G.InboxFrame and _G.InboxFrame.openMailID
    if not runtime.is_secret_value(id) and type(id) == "number" and id > 0 then return id end
end

local function read_mail_header(id)
    if not id or type(_G.GetInboxHeaderInfo) ~= "function" then return end
    local ok, _, _, sender, subject, _, _, _, _, _, _, _, can_reply = pcall(_G.GetInboxHeaderInfo, id)
    if not ok then return end
    return runtime.safe_string_or_nil(sender), runtime.safe_string_or_nil(subject),
        not runtime.is_secret_value(can_reply) and not can_reply
end

local function render_letter(text, player)
    return (text:gsub("%$[bB]", "\r\n"):gsub("%$[nN]", function (token)
        return player or token
    end))
end

local function letter_key(text)
    return (text:gsub("%$[bB]", " "):gsub("|n", " "):gsub("%s+", " "):match("^%s*(.-)%s*$"))
end

local function get_letter(source)
    local player
    if type(_G.UnitName) == "function" then
        local ok, name = pcall(_G.UnitName, "player")
        if ok then player = runtime.safe_string_or_nil(name) end
    end
    if not letter_index or letter_index_player ~= player then
        letter_index, letter_index_player = {}, player
        for template, letter in pairs(letter_bodies) do
            letter_index[letter_key(template)] = letter
            if player and template:find("%$[nN]") then
                letter_index[letter_key(render_letter(template, player))] = letter
            end
        end
    end
    local letter = letter_index[letter_key(source)]
    local text = type(letter) == "table" and letter.text or letter
    return text and render_letter(text, player), type(letter) == "table" and letter.sender_id
end

local function translate_letter_body(region, source, translated)
    runtime.apply(region, {
        owner = "mail-letter", slot = "mail.body", section = "mail",
        source = source, translated = translated,
        option = "translate_string", priority = runtime.PRIORITY.DOMAIN,
        surface = registry.get("mail"), visible_matches = letter_body_matches,
        reapply_cached = true, defer_if_protected = false,
    })
end

local function restore_letter_sender()
    if not hidden_letter_sender then return end
    hidden_letter_sender:Show()
    letter_sender_label:Hide()
    runtime.invalidate(letter_sender_label)
    hidden_letter_sender = nil
end

local function update_letter_sender(source, translated)
    local owner = _G.OpenMailSender
    local sender = owner and owner.Name
    if not translated or not sender or not runtime.can_write_text(sender) then
        restore_letter_sender()
        return
    end
    local ok, native_text = pcall(sender.GetText, sender)
    if not ok or runtime.safe_string_or_nil(native_text) ~= source then
        restore_letter_sender()
        return
    end
    if not letter_sender_label then
        letter_sender_label = owner:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        letter_sender_label:SetPoint("LEFT")
        letter_sender_label:SetPoint("RIGHT")
        letter_sender_label:SetJustifyH("LEFT")
        letter_sender_label:Hide()
    end
    -- Native reply reads the original FontString, including in gamepad mode.
    if not runtime.apply(letter_sender_label, {
        owner = "mail-letter-sender", slot = "mail.sender", section = "mail",
        source = source, translated = translated,
        option = "translate_string", priority = runtime.PRIORITY.DOMAIN,
        surface = registry.get("mail"), defer_if_protected = false,
    }) then
        restore_letter_sender()
        return
    end
    if hidden_letter_sender ~= sender then
        sender:Hide()
        letter_sender_label:Show()
        hidden_letter_sender = sender
    end
end

local function observe_letter_body(region, source)
    source = runtime.safe_string_or_nil(source)
    letter_body_display = source
    if runtime.is_applying(region) then return end
    local id = current_mail_id()
    local previous = runtime.get(region)
    if previous and previous.owner == "mail-letter"
        and (source ~= previous.source or id ~= letter_body_id) then
        runtime.invalidate(region)
    end
    letter_body_source, letter_body_id = source, id
end

local function clear_open_letter()
    letter_body_display, letter_body_source, letter_body_id = nil, nil, nil
    restore_letter_sender()
end

local function widen_mail_region(region, extra_width)
    if not region or type(region.GetWidth) ~= "function"
        or type(region.SetWidth) ~= "function" then return end
    local width = original_mail_widths[region]
    if not width then
        local ok, measured = pcall(region.GetWidth, region)
        if not ok or type(measured) ~= "number" or measured <= 0 then return end
        width = measured
        original_mail_widths[region] = width
    end
    pcall(region.SetWidth, region, width + extra_width)
end

local function widen_mail_frame()
    local mail = _G.MailFrame
    if not mail or type(mail.GetWidth) ~= "function"
        or type(mail.SetWidth) ~= "function" then return end
    if not original_mail_widths[mail] then
        local ok, width = pcall(mail.GetWidth, mail)
        if not ok or type(width) ~= "number" or width <= 0 then return end
        original_mail_widths[mail] = width
    end
    local original_width = original_mail_widths[mail]
    local extra_width = math.floor(original_width * 1.1 + 0.5) - original_width
    widen_mail_region(mail, extra_width)
    for _, name in ipairs({
        "SendMailScrollFrame", "SendMailScrollChildFrame",
        "SendMailBodyEditBox", "SendStationeryBackgroundLeft",
        "SendMailSubjectEditBox", "SendMailHorizontalBarLeft",
        "SendMailHorizontalBarLeft2", "InboxFrameBg",
    }) do
        widen_mail_region(_G[name], extra_width)
    end
    for index = 1, 7 do
        local row = _G["MailItem" .. index]
        widen_mail_region(row, extra_width)
        if row and type(row.GetRegions) == "function" then
            local ok, _, background, divider = pcall(row.GetRegions, row)
            if ok then
                widen_mail_region(background, extra_width)
                widen_mail_region(divider, extra_width)
            end
        end
        widen_mail_region(_G["MailItem" .. index .. "Subject"], extra_width)
    end
end

local translate_mail_region
local function mail_text_written(region) return translate_mail_region(region) end

translate_mail_region = function (region, template, ...)
    if not region or runtime.is_applying(region) then return end
    hooks.region(region, "SetText", mail_text_written)
    hooks.region(region, "SetFormattedText", translate_mail_region)
    if type(region.GetText) ~= "function" then return end
    local ok, source = pcall(region.GetText, region)
    if not ok or runtime.is_secret_value(source) or type(source) ~= "string"
        or source == "" then return end
    local claim = runtime.get(region)
    if claim and source == claim.translated then source = claim.source end
    template = runtime.safe_string_or_nil(template)
    local translated, _, tier, category, _, option, provenance = resolver.find_ui(template or source, region)
    if template and translated then
        translated = addon_table.use("spell_template_renderer").format_arguments(translated, ...)
    end
    if template and not translated then
        translated, _, tier, category, _, option, provenance = resolver.find_ui(source, region)
    end
    if not translated then
        -- Already-localized globals still need the shared font policy.
        strings.translate_region(region)
        return
    end
    runtime.apply(region, {
        owner = "mail_ui", slot = "mail.ui:" .. source, section = "mail",
        source = source, translated = translated, category = category,
        option = option or "translate_string",
        priority = runtime.priority_for_source(tier),
        lookup_tier = tier, catalog_source = provenance and provenance.source,
        surface = registry.get("mail"), phase = "direct",
        reapply_cached = true,
    })
end

local open_mail_labels = {
    "OpenMailFrameTitleText", "OpenMailAttachmentText",
    "OpenMailSenderLabel", "OpenMailSubjectLabel",
    "OpenMailInvoiceItemLabel", "OpenMailInvoicePurchaser",
    "OpenMailInvoiceSalePrice", "OpenMailInvoiceDeposit",
    "OpenMailInvoiceHouseCut", "OpenMailInvoiceAmountReceived",
    "OpenMailInvoiceNotYetSent", "OpenMailInvoiceMoneyDelay",
}
local open_mail_buttons = {
    "OpenMailCancelButton", "OpenMailDeleteButton",
    "OpenMailReplyButton", "OpenMailReportSpamButton",
}

local function widen_open_mail_frame(button, label)
    if not label or type(label.GetUnboundedStringWidth) ~= "function" then return end
    local ok, text_width = pcall(label.GetUnboundedStringWidth, label)
    if not ok or runtime.is_secret_value(text_width)
        or type(text_width) ~= "number" or text_width <= 0 then return end
    if not original_mail_widths[button] then widen_mail_region(button, 0) end
    local button_width = original_mail_widths[button]
    if not button_width then return end
    local extra_width = math.max(0, math.ceil(text_width + 24) - button_width)
    -- The button is right-anchored. Grow its parent by the same amount so
    -- the sender keeps its native space, and stretch the fixed-width body.
    widen_mail_region(button, extra_width)
    for _, name in ipairs({
        "OpenMailFrame", "OpenMailSubject", "OpenMailScrollFrame",
        "OpenMailScrollChildFrame", "OpenMailBodyText",
        "OpenStationeryBackgroundLeft", "OpenMailHorizontalBarLeft",
    }) do
        widen_mail_region(_G[name], extra_width)
    end
end

local function translate_open_mail_button(button)
    if not button or type(button.GetFontString) ~= "function" then return end
    local ok, region = pcall(button.GetFontString, button)
    if ok then
        translate_mail_region(region)
        if button == _G.OpenMailReportSpamButton then
            widen_open_mail_frame(button, region)
        end
    end
end

local function translate_mail_header(region, slot, source, translated)
    if not region or not translated then return false end
    return runtime.apply(region, {
        owner = "mail-delivery", slot = slot, section = "mail",
        source = source, translated = translated,
        option = "translate_string", priority = runtime.PRIORITY.DOMAIN,
        surface = registry.get("mail"), reapply_cached = true,
    })
end

local function get_system_header(sender, subject, non_replyable)
    local record = non_replyable and sender and system_headers[sender]
    if record and subject and record.subjects[subject] then return record end
end

local function npc_sender_name(sender, sender_id)
    local npc = sender_id and addon_table.npc and addon_table.npc[sender_id]
    if npc and npc.en == sender then return npc[1] end
end

local function translate_delivery_subject(sender, subject, region)
    if not region or not sender or not subject then return false end
    local deliveries = delivery_headers[sender]
    local item_id = deliveries and deliveries[subject]
    if not item_id then return false end
    local translated = item_db.get_name(item_id)
    if type(translated) ~= "string" or translated == "" then return false end
    return translate_mail_header(region, "mail.subject", subject, utils.cap(translated))
end

local function update_inbox_row(index)
    local prefix = "MailItem" .. index
    local expire = _G[prefix .. "ExpireTime"]
    hooks.region(expire, "SetText", translate_open_mail_button)
    hooks.region(expire, "SetFormattedText", translate_open_mail_button)
    translate_open_mail_button(expire)

    -- Native Update has finished assigning the row's current mail index.
    -- Auction invoices and known deliveries own translatable header text. Do not
    -- retain SetText hooks when this row is reused for a player's letter.
    local button = _G[prefix .. "Button"]
    local mail_id = button and button.index
    if runtime.is_secret_value(mail_id) or type(mail_id) ~= "number" then return end
    local sender, subject, non_replyable = read_mail_header(mail_id)
    local system = get_system_header(sender, subject, non_replyable)
    if system then
        translate_mail_header(_G[prefix .. "Subject"], "mail.subject", subject, system.subjects[subject])
        translate_mail_header(_G[prefix .. "Sender"], "mail.sender", sender, npc_sender_name(sender, system.sender_id))
        return
    end
    if translate_delivery_subject(sender, subject, _G[prefix .. "Subject"]) then return end
    if type(_G.GetInboxInvoiceInfo) ~= "function" then return end
    -- GetInboxText marks letters read. Retry missing invoice data on Update.
    local ok, invoice_type = pcall(_G.GetInboxInvoiceInfo, mail_id)
    if not ok or runtime.is_secret_value(invoice_type)
        or (invoice_type ~= "buyer" and invoice_type ~= "seller"
            and invoice_type ~= "seller_temp_invoice") then return end
    strings.translate_region(_G[prefix .. "Subject"], nil, "mail.subject",
        registry.get("mail"), nil, nil, "mail")
    strings.translate_region(_G[prefix .. "Sender"], nil, "mail.sender",
        registry.get("mail"), nil, nil, "mail")
end

local function update_open_mail_controls()
    local frame, body = _G.OpenMailFrame, _G.OpenMailBodyText
    local id = current_mail_id()
    local sender, subject, non_replyable = read_mail_header(id)
    local system = get_system_header(sender, subject, non_replyable)
    local sender_name = system and npc_sender_name(sender, system.sender_id)
    local known_letter
    if body and frame and sender and non_replyable and letter_body_source and id == letter_body_id then
        local ok, visible = pcall(frame.IsVisible, frame)
        if ok and not runtime.is_secret_value(visible) and visible == true then
            local translated, sender_id = get_letter(letter_body_source)
            if translated then
                known_letter = true
                translate_letter_body(body, letter_body_source, translated)
                sender_name = sender_name or npc_sender_name(sender, sender_id)
                    or (entries.lookup_name and entries.lookup_name("npc", sender))
            end
        end
    end
    if body and not non_replyable then
        local claim = runtime.get(body)
        if claim and claim.owner == "mail-letter" then runtime.invalidate(body) end
    end
    update_letter_sender(sender, sender_name)
    for _, name in ipairs(open_mail_labels) do
        translate_mail_region(_G[name])
    end
    for _, name in ipairs(open_mail_buttons) do
        local button = _G[name]
        hooks.region(button, "SetText", translate_open_mail_button)
        hooks.region(button, "SetFormattedText", translate_open_mail_button)
        translate_open_mail_button(button)
    end
    -- Recognize known deliveries by headers; ordinary player text stays native.
    -- Auction sender/subject translation runs after native rendering below.
    if system then
        translate_mail_header(_G.OpenMailSubject, "mail.subject", subject, system.subjects[subject])
        return
    end
    if translate_delivery_subject(sender, subject, _G.OpenMailSubject) then return end
    if known_letter or not id or type(_G.GetInboxText) ~= "function" then return end
    local ok, _, _, _, _, invoice = pcall(_G.GetInboxText, id)
    if not ok or runtime.is_secret_value(invoice) or invoice ~= true then return end
    -- No persistent SetText hooks on these two fields: a reused mail frame
    -- can switch from an auction invoice to a player's letter.
    strings.translate_region(_G.OpenMailSubject, nil, "mail.subject",
        registry.get("mail"), nil, nil, "mail")
    local sender = _G.OpenMailSender and _G.OpenMailSender.Name
    strings.translate_region(sender, nil, "mail.sender",
        registry.get("mail"), nil, nil, "mail")
end

local function translate_mail_tab(tab)
    local label = tab and tab.Text
    translate_mail_region(label)
    if not label or type(label.GetUnboundedStringWidth) ~= "function"
        or type(label.SetWidth) ~= "function" then return end
    local ok, width = pcall(label.GetUnboundedStringWidth, label)
    if not ok or runtime.is_secret_value(width)
        or type(width) ~= "number" or width <= 0 then return end
    label:SetWidth(math.ceil(width + 4))
end

local function translate_open_all_button(button)
    button = button or (_G.InboxFrame and _G.InboxFrame.OpenAllMail) or _G.OpenAllMail
    if not button or type(button.GetFontString) ~= "function" then return end
    local ok, region = pcall(button.GetFontString, button)
    if ok then translate_mail_region(region) end
end

local function translate_mail_labels(owner, outside_input)
    if not owner or type(owner.GetRegions) ~= "function" then return end
    local ok, regions = pcall(function () return { owner:GetRegions() } end)
    if not ok then return end
    for _, region in ipairs(regions) do
        local type_ok, kind = pcall(region.GetObjectType, region)
        if type_ok and not runtime.is_secret_value(kind) and kind == "FontString" then
            local is_label = not outside_input
            if outside_input and type(region.GetPoint) == "function" then
                -- The 70124 To/Subject labels are outside their EditBox:
                -- RIGHT -> LEFT. Never translate its editable text region.
                local point_ok, point, _, relative_point = pcall(region.GetPoint, region, 1)
                is_label = point_ok and not runtime.is_secret_value(point)
                    and not runtime.is_secret_value(relative_point)
                    and point == "RIGHT" and relative_point == "LEFT"
            end
            if is_label then translate_mail_region(region) end
        end
    end
end

local function update_inbox_controls()
    widen_mail_frame()
    local open_all = (_G.InboxFrame and _G.InboxFrame.OpenAllMail) or _G.OpenAllMail
    -- 70170 StartOpening/StopOpening write through Button:SetText. Native
    -- button writes need their own post-hook, even when FontString is hooked.
    hooks.region(open_all, "SetText", translate_open_all_button)
    hooks.region(open_all, "SetFormattedText", translate_open_all_button)
    translate_open_all_button(open_all)
    for _, name in ipairs({
        "OpenAllMailText", "MailFrameTitleText", "SendMailMoneyText",
        "MailFrameTrialError", "InboxTooMuchMailText",
        "SendMailSendMoneyButtonText", "SendMailCODButtonText",
        "SendMailCancelButtonText", "SendMailMailButtonText",
    }) do
        translate_mail_region(_G[name])
    end
    for index = 1, 7 do
        translate_mail_region(_G["MailItem" .. index .. "ButtonCOD"])
        update_inbox_row(index)
    end
    for _, denomination in ipairs({ "Gold", "Silver", "Copper" }) do
        local money = _G["SendMailMoney" .. denomination]
        translate_mail_region(money and money.label)
    end
    local inbox = _G.InboxFrame
    translate_mail_labels(inbox and inbox.PrevPageButton)
    translate_mail_labels(inbox and inbox.NextPageButton)
    translate_mail_labels(_G.SendMailNameEditBox, true)
    translate_mail_labels(_G.SendMailSubjectEditBox, true)
    translate_mail_labels(_G.SendMailCostMoneyFrame)
    for index = 1, 2 do
        local tab = _G["MailFrameTab" .. index]
        hooks.region(tab and tab.Text, "SetText", function ()
            translate_mail_tab(tab)
        end)
        translate_mail_tab(tab)
    end
end

local function translate_attachment_tooltip(owner)
    local tooltip = _G.GameTooltip
    if not owner or not tooltip or type(tooltip.IsOwned) ~= "function"
        or type(tooltips.finalize) ~= "function" then return end
    local ok, owned = pcall(tooltip.IsOwned, tooltip, owner)
    if not ok or runtime.is_secret_value(owned) or not owned then return end
    -- SendMailAttachment_OnEnter can also run through owner.UpdateTooltip.
    -- InboxFrameItem_OnEnter appends money/COD rows after item processing.
    -- Finish only after the native handler has written all of its lines.
    -- The shared finalizer preserves item ownership and original-text mode.
    tooltips.finalize(tooltip)
end

local function declare_mail_hooks()
    if type(registry.declare_hook) ~= "function" then return end
    registry.declare_hook({
        id = "mail.inbox.update",
        surface = "mail",
        kind = "frame",
        target = "InboxFrame",
        method = "Update",
        blizzardAddon = "Blizzard_MailFrame",
        required = true,
        fallbackEvent = "MAIL_INBOX_UPDATE",
        verifiedBuild = "1.60.1.70205",
        callback = update_inbox_controls,
    })
    registry.declare_hook({
        id = "mail.inbox.attachment-tooltip",
        surface = "mail",
        kind = "global",
        target = "InboxFrameItem_OnEnter",
        blizzardAddon = "Blizzard_MailFrame",
        required = true,
        verifiedBuild = "1.60.1.70205",
        callback = translate_attachment_tooltip,
    })
    registry.declare_hook({
        id = "mail.send.attachment-tooltip",
        surface = "mail",
        kind = "global",
        target = "SendMailAttachment_OnEnter",
        blizzardAddon = "Blizzard_MailFrame",
        required = true,
        verifiedBuild = "1.60.1.70205",
        callback = translate_attachment_tooltip,
    })
end

mail_ui.prepare = function ()
    declare_mail_hooks()
    local body = _G.OpenMailBodyText
    if letter_bodies and body then
        fonts.register_html(body, { P = _G.MailTextFontNormal })
        hooks.region(body, "SetText", observe_letter_body, nil, true)
    end
    hooks.region(_G.OpenMailFrame, "Update", update_open_mail_controls)
    hooks.region_script(_G.OpenMailFrame, "OnShow", update_open_mail_controls,
        "open-mail-controls")
    hooks.region_script(_G.OpenMailFrame, "OnHide", clear_open_letter,
        "open-mail-sender")
    hooks.region_script(_G.InboxFrame, "OnShow", update_inbox_controls,
        "inbox-controls")
    hooks.region_script(_G.SendMailFrame, "OnShow", update_inbox_controls,
        "mail-controls")
    hooks.global("MailFrameTab_OnClick", update_inbox_controls)
    hooks.global("SendMailFrame_Update", update_inbox_controls)
    update_inbox_controls()
    update_open_mail_controls()
    local mail = registry.get("mail")
    if mail then
        mail.static = function ()
            update_inbox_controls()
            update_open_mail_controls()
        end
    end
end
