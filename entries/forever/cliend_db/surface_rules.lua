-- Canonical translations, consolidated with the existing winning values.
local _, addonTable = ...

-- Context-dependent Blizzard surface output that is not an exact source-key
-- lookup. Surface adapters provide captures; this module owns localized text.
local function channel_name(name)
    local aliases = { Services = "Послуги", TradeLocal = "Місцева торгівля" }
    return addonTable.forever_chat_system.channel_names[name] or aliases[name]
end

local friend_menu_ui_keys = {
    ["Target"] = "Select Target",
    ["Add Tags"] = "Add Tags",
    ["View Friends"] = "View Friends",
}

local friend_menu_overrides = {
    ["Set Note"] = "Додати примітку",
    ["Interact"] = "Взаємодія",
}

local trainer_color_code = "|c%x%x%x%x%x%x%x%x"
local trainer_color_wrapper = "^(" .. trainer_color_code .. ")(.-)(|r)$"

local function ranked_trainer_requirement(value, translate_name)
    local text = value:gsub("\194\160", " "):gsub("\226\128\175", " ")
    text = text:match("^%s*(.-)%s*$")
    local color, inner, reset = text:match(trainer_color_wrapper)
    local name, suffix = (inner or text):match("^%s*(.-)%s+(%([^()]+%))%s*$")
    if not name or name == "" then return nil end

    local plain_suffix = suffix:gsub(trainer_color_code, ""):gsub("|r", "")
    if not plain_suffix:match("^%(%s*Rank%s+%d+%s*%)$") then return nil end

    local name_color, plain_name, name_reset = name:match(trainer_color_wrapper)
    local translated_name = translate_name(plain_name or name)
    local translated_suffix = suffix:gsub("Rank", "Ранг", 1)
    return (color or "") .. (name_color or "") .. translated_name .. (name_reset or "")
        .. " " .. translated_suffix .. (reset or "")
end

addonTable.forever_surface_ui = {
    transmog = {
        slot_title = function (source, lookup)
            local slot, option = source:match("^(.-) %((.+)%)$")
            local translated_slot = (slot or source) == "Back" and "Плащ"
                or slot and lookup(slot)
            if not option then return translated_slot end
            local translated_option = option == "Leather" and "Шкіра" or lookup(option)
            if translated_slot or translated_option then
                return (translated_slot or slot) .. " (" .. (translated_option or option) .. ")"
            end
        end,
        outfit_name = function (index)
            return "Образ " .. index
        end,
        purchase_limit = function (source)
            local limit = source:match("^Max (%d+) outfit slots? reached%.$")
                or source:match("^Max (%d+) |4outfit slot:outfit slots; reached%.$")
            if not limit then return end
            local template = addonTable.forever_ui["Max %d |4outfit slot:outfit slots; reached."]
            return addonTable.use("spell_template_renderer").format_arguments(template, tonumber(limit))
        end,
        set_progress = function (source, lookup)
            local label, progress = source:match("^(.-)( |c%x%x%x%x%x%x%x%x%(%d+/%d+%)|r)$")
            local translated = label and lookup(label)
            if translated then return translated .. progress end
        end,
        situation_options = {
            ["Clear"] = "Ясно",
        },
    },
    barber = {
        tooltip_line = function (source, lookup)
            local name = source:match("^Source: (.+)$")
            if name then
                local template = addonTable.forever_ui["Source: %s"]
                return template and string.format(template, lookup(name) or name)
            end
            local index
            index, name = source:match("^(%d+): (.+)$")
            if name then
                local template = addonTable.forever_ui["%d: %s"]
                return template and string.format(template, tonumber(index), lookup(name) or name)
            end
            name = source:match("^(.+) Form$")
            if name then
                local template = addonTable.forever_ui["%s Form"]
                return template and string.format(template, lookup(name) or name)
            end
        end,
    },
    guild = {
        rank_names = {
            ["Guild Master"] = "Розпорядник гільдії",
            ["Officer"] = "Офіцер",
            ["Veteran"] = "Ветеран",
            ["Member"] = "Учасник",
            ["Initiate"] = "Новачок",
        },
    },
    social = {
        friend_menu = function (source)
            local key = friend_menu_ui_keys[source]
            return friend_menu_overrides[source] or key and addonTable.forever_ui[key]
        end,
        pet_menu = {
            ["Dismiss"] = "Відізвати",
            ["Release"] = "Прогнати",
        },
        friend_presence = {
            ["In App"] = "У застосунку",
        },
    },
    channel_panel = {
        name = function (source)
            local color, plain, reset = source:match("^(|[cC]%x%x%x%x%x%x%x%x)(.-)(|[rR])$")
            plain = plain or source
            local prefix, name, trailing = plain:match("^(%d+%.%s*)(.-)(%s*)$")
            if not name then prefix, name, trailing = "", plain, "" end
            local translated = channel_name(name)
            return translated and ((color or "") .. prefix .. translated
                .. trailing .. (reset or "")) or nil
        end,
    },
    inspect = {
        detail = function (source, lookup)
            local count = source:match("^Lifetime: (.+)$")
            if count then return "За весь час: " .. count end
            count = source:match("^Today: (.+)$")
            if count then return "Сьогодні: " .. count end
            count = source:match("^(%d+) Guild Members$")
            if count then return "Учасників гільдії: " .. count end
            local faction = source:match("^(Alliance) Guild$")
                or source:match("^(Horde) Guild$")
            if faction then return "Гільдія: " .. (lookup(faction) or faction) end
        end,
    },
    mail = {
        -- Observed delivery headers; reuse the approved item-name catalog.
        item_deliveries = {
            ["Datto Glowspindle"] = { ["Expert Cookbook"] = 16072 },
        },
        letter_bodies = {
            -- MailTemplate 417.
            ["Our records indicate an item of exceptional value has been requested for you.  You will find it packaged with this message, unaltered and otherwise in pristine condition.\r\n\r\nSincerely,\r\nThe Master of the Vaults"] =
                "За нашими записами, для вас було замовлено предмет виняткової цінності. Його додано до цього листа в первісному й бездоганному стані.\r\n\r\nЗ повагою,\r\nХранитель сховищ",
            -- MailTemplate 641.
            ["Greetings,\r\n\r\nWe were able to provide the restoration you requested. If you need any further assistance with this issue, please don't hesitate to contact us at https://blizzard.com/support with your request.\r\n\r\nWe are happy to be able to provide your restoration, however, please keep in mind that each player is granted a limited number of restorations for virtual property. We understand that accidents can happen, and will assist when we can, but we encourage players to exercise caution to avoid future need of restorations and Game Master assistance. While restoration cannot be guaranteed, and the decision to reimburse is entirely at Blizzard's discretion, we will make every effort to verify losses and provide restoration when players request assistance.\r\n\r\nFor further information please check our Character and Item Restoration Policy at https://battle.net/support/article/34576\r\n\r\nThank you for your time, and we hope you continue to enjoy your experience in World of Warcraft!"] =
                "Вітаємо!\r\n\r\nНам вдалося виконати ваш запит на відновлення. Якщо вам потрібна подальша допомога з цього питання, зверніться до нас через https://blizzard.com/support і вкажіть свій запит.\r\n\r\nМи раді, що змогли вам допомогти. Пам’ятайте, що для кожного гравця кількість відновлень віртуального майна обмежена. Ми розуміємо, що трапляються випадковості, і допомагаємо, коли це можливо, але радимо бути обачними, щоб уникнути нових втрат і звернень до ігрового майстра. Ми не можемо гарантувати відновлення, а рішення про відшкодування Blizzard ухвалює на власний розсуд. Якщо ви звернетеся по допомогу, ми докладемо всіх зусиль, щоб перевірити втрати та відновити майно.\r\n\r\nДокладніше дивіться в правилах відновлення персонажів і предметів на https://battle.net/support/article/34576\r\n\r\nДякуємо за ваш час і бажаємо приємної гри у World of Warcraft!",
            ["It took much time to translate the high chief's text. I was dismayed by what I found. High Chief Winterfall was in an extreme state of paranoia in his last days and was addicted to a substance he called \"firewater.\" He believed that all creatures were his enemies. Well, I will let you read it for yourself -- I have included a translation of his words with this letter. If you are ever in need, please visit me again."] =
                "На переклад записів верховного вождя пішло чимало часу. Мене неабияк стривожив їхній зміст. В останні дні верховний вождь Зимокрай страждав від тяжкої параної й був залежний від речовини, яку називав «огневицею». Він вважав ворогами всіх живих істот. Утім, прочитай і зроби власні висновки. Переклад його слів додаю до листа. Якщо знадобиться допомога, заходь іще.",
            ["We've supplied you with a whole new set of high-level gear, but attached you'll find all the old items and equipment you once carried.\r\n\r\n - The WoW Dev Team"] =
                "Ми підготували для тебе повний комплект спорядження високого рівня. У вкладенні знайдеш усі свої попередні речі та спорядження.\r\n\r\n — Команда розробників WoW",
            -- MailTemplate 107.
            ["Greetings my friend - though my arm is weary from the battle we continue to wage in the ruins of Lordaeron, it is always strong enough to pen this missive to a hero such as you.  It pleases me to know the aid you lent us days ago continues to yield benefits, ones we try to enact upon on a daily basis.\r\n\r\nShould you find yourself in the Western Plaguelands soon, please stop by the camp.  Your seasoned hand would be most welcomed in a cauldron run!\r\n\r\nFor Stormwind!\r\nCommander Ashlam Valorfist"] = {
                sender_id = 10838,
                text = "Вітаю, друже! Хоч моя рука й стомилася від битви, яку ми досі ведемо в руїнах Лордерона, у ній іще стане сили написати цього листа такому героєві, як ти. Мені приємно знати, що твоя недавня допомога й досі дає плоди, якими ми намагаємося скористатися щодня.\r\n\r\nЯкщо незабаром опинишся в Західних Зачумлених землях, зазирни до нашого табору. Твій досвід дуже знадобиться нам у вилазці до котлів Скари!\r\n\r\nЗа Штормовій!\r\nКомандир Ашлам Мужньобій",
            },
        },
    },
    forever_vo = {
        queue_label = function (title, name, color)
            title = title or ""
            if not name then return title end
            return title ~= "" and (title .. "  " .. color .. name .. "|r") or name
        end,
        value = function (source)
            local queued = source:match("^(%d+) more queued$")
            if queued then return "Ще в черзі: " .. queued end
            local more = source:match("^and (%d+) more$")
            if more then return "і ще " .. more end
            local channels = { Master = "Загальна гучність", Dialog = "Діалоги",
                SFX = "Звукові ефекти", Music = "Музика", Ambience = "Звуки оточення" }
            if channels[source] then return channels[source] end
            local count = source:match("^Send (%d+) Quests? to Project$")
            if count then return "Надіслати квести до проєкту: " .. count end
            local race, gender = source:match("^(.+) (male)$")
            if not race then race, gender = source:match("^(.+) (female)$") end
            local races = { Human = "Людина", Dwarf = "Дворф", ["Night elf"] = "Нічний ельф",
                Orc = "Орк", Troll = "Троль", Tauren = "Таурен", Gnome = "Гном",
                Goblin = "Гоблін", ["Blood elf"] = "Кривавий ельф", Undead = "Невмерлий",
                Skyborne = "Небонароджений", Draenei = "Дреней" }
            if races[race] then
                return races[race] .. (gender == "female" and " — жіночий голос" or " — чоловічий голос")
            end
        end,
    },
    social_toast = {
        online = "тепер |cff00ff00у мережі|r.",
        offline = "тепер |cffff0000поза мережею|r.",
    },
    stack_split = {
        count = function (source)
            local stacks = source:match("^(%d+) |4Stack:Stacks;$")
                or source:match("^(%d+) Stacks?$")
            if stacks then return "Стоси: " .. stacks end
            local total = source:match("^(%d+) Total$")
            return total and ("Усього: " .. total) or nil
        end,
    },
    chat_config = {
        channel = function (source)
            local prefix, name = source:match("^(%d+%.%s*)(.+)$")
            if not name then return nil end
            local translated = channel_name(name)
            return translated and (prefix .. translated) or nil
        end,
        header = function (name)
            local defaults = { ["General"] = "Загальний", ["Combat Log"] = "Журнал бою" }
            return "Налаштування чату «" .. (defaults[name] or name) .. "»"
        end,
    },
    character = {
        pet_food = {
            ["Meat"] = "м’ясо",
            ["Fish"] = "риба",
            ["Cheese"] = "сир",
            ["Bread"] = "хліб",
            ["Fungus"] = "гриби",
            ["Fruit"] = "фрукти",
            ["Raw Meat"] = "сире м’ясо",
            ["Raw Fish"] = "сира риба",
        },
        pet_experience = function (source)
            local current, maximum = source:match("^XP ([%d,]+)/([%d,]+)$")
            if current then return "Досвід: " .. current .. "/" .. maximum end
        end,
        pet_level = function (source, lookup)
            local level, description = source:match("^Level (%d+) (.+)$")
            if not level then return nil end
            local family, color, loyalty = description:match(
                "^(.-)%s+(|c%x%x%x%x%x%x%x%x)%((.-)%)|r$")
            family = family or description
            local suffix = ""
            if loyalty then
                local translated_loyalty = lookup(loyalty)
                    or loyalty:gsub("Loyalty: (%d+)", "Лояльність: %1")
                suffix = " " .. color .. "(" .. translated_loyalty .. ")|r"
            end
            return "Рівень " .. level .. ": " .. (lookup(family) or family) .. suffix
        end,
        level = function (level, color, description)
            return "Рівень " .. level .. ": " .. color .. description .. "|r"
        end,
    },
    settings = {
        base_tab = "Основні",
        selected = function (count) return "Вибрано: " .. count end,
        short_labels = {
            ["Controls which interface toasts will appear"] = "Сповіщення інтерфейсу",
            ["Location Visibility"] = "Видимість локації",
            ["Turn Player with Camera"] = "Поворот із камерою",
        },
        -- Only the collapsed selector uses these captions. Menu options and
        -- native setting data retain their complete text and meaning.
        short_values = {
            PROXY_SOCIAL_LOCATION_VISIBILITY = {
                ["Friends and Guildmates"] = "Друзі й гільдія",
                ["Friends, Recent Allies, and Guildmates"] = "Друзі, союзники, гільдія",
            },
            PROXY_GAMEPAD_TURN_WITH_CAMERA = {
                ["Player turns with camera when moving"] = "Під час руху",
                ["Player turns with camera when moving or in combat"] = "Рух або бій",
                ["Player turns with camera when moving, in combat or casting"] = "Рух, бій або закляття",
                ["Player always turns with camera"] = "Завжди",
            },
        },
    },
    skills = {
        pet_actions = {
            ["Attack"] = "Атака",
            ["Stay"] = "Залишатися",
            ["Move To"] = "Перейти до",
            ["Follow"] = "Слідувати",
            ["Passive"] = "Пасивна",
            ["Defensive"] = "Оборонний",
            ["Aggressive"] = "Агресивний",
            ["Assist"] = "Допомога",
            ["Pet Command"] = "Команди для домашніх тварин",
            ["Pet Stance"] = "Ставлення до домашніх тварин",
            ["Orders your pet to attack your current target."] =
                "Наказує вашому вихованцеві атакувати вашу поточну ціль.",
            ["Orders your pet to follow you."] =
                "Наказує вашому улюбленцю йти за вами.",
            ["Orders your pet to move to a target location."] =
                "Наказує вашому улюбленцю переміститися до вказаного місця.",
            ["Orders your pet to stay at its current location."] =
                "Наказує вашому улюбленцю залишатися на місці.",
            ["Your pet will assist you."] =
                "Ваш улюбленець допомагатиме вам у бою.",
            ["Your pet will attack any nearby enemies."] =
                "Ваш улюбленець атакуватиме всіх ворогів поблизу.",
            ["Your pet will only attack enemies that attack you or your pet."] =
                "Ваш улюбленець атакуватиме лише ворогів, які нападуть на вас або на нього.",
            ["Your pet won't attack until ordered to do so."] =
                "Ваш улюбленець не атакуватиме без наказу.",
        },
        armor_category_types = {
            Cloth = "Тканинні", Leather = "Шкіряні",
            Mail = "Кольчужні", Plate = "Латні",
        },
        armor_category_slots = {
            Armor = "обладунки", Belts = "пояси", Boots = "чоботи",
            Bracers = "наручі", Chestguards = "нагрудники",
            Cloaks = "плащі", Gauntlets = "рукавиці",
            Gloves = "рукавички", Helms = "шоломи",
            Helmets = "шоломи", Legguards = "поножі",
            Pants = "штани", Robes = "мантії",
            Shoulders = "наплічники", Vests = "жилети",
        },
        enchant_category = function (target)
            return "Чари: " .. target
        end,
        crafted_recipe = function (name)
            return "Створює «" .. name .. "»."
        end,
        requirement_names = {
            Forge = "кузня",
        },
        required_prefix = "Потрібно:",
        requirements = function (value) return "Потрібно: " .. value end,
        ranked_trainer_requirement = ranked_trainer_requirement,
        trainer_requirements = function (source, translate_name)
            local body = source:match("^Requires: (.+)$")
            if not body then return nil end
            local parts = {}
            for part in body:gmatch("[^,]+") do
                part = part:match("^%s*(.-)%s*$")
                local color, inner, reset = part:match(trainer_color_wrapper)
                local value = inner or part
                if value:match("^Level ") then
                    value = value:gsub("^Level ", "Рівень ")
                else
                    local ranked = ranked_trainer_requirement(value, translate_name)
                    if ranked then
                        value = ranked
                    else
                        local name, suffix = value:match("^(.-)( %(%d+%))$")
                        if not name then
                            name, suffix = value:match(
                                "^(.-)( %(|c%x%x%x%x%x%x%x%x%d+|r%))$")
                        end
                        value = translate_name(name or value, true) .. (suffix or "")
                    end
                end
                parts[#parts + 1] = (color or "") .. value .. (reset or "")
            end
            return "Потрібно: " .. table.concat(parts, ", ")
        end,
    },
    menus = {
        lfg_text = function (source, translate_name)
            local voice_mode = source:match("^Voice Chat: |cnHIGHLIGHT_FONT_COLOR:(.-)|r$")
            if voice_mode then
                return "Голосовий чат: |cnHIGHLIGHT_FONT_COLOR:"
                    .. translate_name(voice_mode) .. "|r"
            end
            local applicants = source:match("^(%d+) Pending Applicant[s]?$")
                or source:match("^(%d+) |4Pending Applicant:Pending Applicants;$")
            if applicants then return "Заявок на розгляді: " .. applicants end
            local count = source:match("^(%d+) activit[yi]e?s? selected$")
                or source:match("^(%d+) |4activity:activities; selected$")
            if count then return "Вибрано активностей: " .. count end
            count = source:match("^(%d+) matching activit[yi]e?s?$")
                or source:match("^(%d+) matching |4activity:activities;$")
            if count then return "Відповідних активностей: " .. count end
            count = source:match("^(%d+) activit[yi]e?s?$")
                or source:match("^(%d+) |4activity:activities;$")
            if count then return "Активностей: " .. count end
            local shown
            count, shown = source:match("^(%d+) %a+ Found%s*%((%d+) displayed%)$")
            if not count then
                count, shown = source:match(
                    "^(%d+) |4Person:People; Found%s*%((%d+) displayed%)$")
            end
            if count then
                return "Знайдено гравців: " .. count .. " (показано: " .. shown .. ")"
            end
            count = source:match("^(%d+) %a+ Found%s*$")
                or source:match("^(%d+) |4Person:People; Found%s*$")
            if count then return "Знайдено гравців: " .. count end
            local members, tank, healer, damage = source:match(
                "^Members: |cffffffff(%d+) %((%d+)/(%d+)/(%d+)%)|r$")
            if members then
                return "Учасники: |cffffffff" .. members .. " (" .. tank
                    .. "/" .. healer .. "/" .. damage .. ")|r"
            end
            members = source:match("^Members: |cffffffff(%d+)|r$")
            if members then return "Учасники: |cffffffff" .. members .. "|r" end
            count = source:match("^Lvl (%d+)$")
            if count then return "Рів. " .. count end
            -- Native activity groups append a colored activity counter.
            local name, color, amount = source:match(
                "^(.-) (|c%x%x%x%x%x%x%x%x)%((%d+) activit[yi]e?s?%)|r$")
            if not name then
                name, color, amount = source:match(
                    "^(.-) (|c%x%x%x%x%x%x%x%x)%((%d+) |4activity:activities;%)|r$")
            end
            if name then
                return translate_name(name) .. " " .. color
                    .. "(активностей: " .. amount .. ")|r"
            end
            local indent, body = source:match("^(%s+)(%S.-)$")
            if indent then
                local translated = translate_name(body)
                if translated ~= body then return indent .. translated end
            end
        end,
        quit_countdown = function (count)
            return "До виходу залишилося " .. count .. " с"
        end,
        death_release_countdown = function (count, unit)
            local forms
            if unit == "Minute" or unit == "Minutes" then
                forms = { "хвилина", "хвилини", "хвилин" }
            elseif unit == "Second" or unit == "Seconds" then
                forms = { "секунда", "секунди", "секунд" }
            else
                return nil
            end
            local amount = tonumber(count)
            if not amount then return nil end
            local last, last_two = amount % 10, amount % 100
            local form = last_two >= 11 and last_two <= 14 and 3
                or last == 1 and 1 or last >= 2 and last <= 4 and 2 or 3
            return count .. " " .. forms[form] .. " до звільнення духу"
        end,
        resurrection = function (name, seconds, sickness)
            local result = name .. " хоче воскресити вас"
            if seconds then
                result = result .. " і зможе це зробити через " .. seconds .. " с"
            end
            if sickness then
                result = result
                    .. ". Після воскресіння ви матимете слабкість воскресіння"
            end
            return result .. "."
        end,
    },
    quest = {
        ABANDON_QUEST_CONFIRM = "Відмовитися від завдання «%s»?",
        ABANDON_QUEST_CONFIRM_WITH_ITEMS =
            "Відмовитися від завдання «%s», знищивши %s?",
        ready_for_turn_in = "Можна здати",
        complete_suffix = " (виконано)",
        objective_complete = "Завдання виконано.",
        slain = "%s: убито",
        player_kills = "Вбиті гравці",
        player_kills_named = "%s: вбиті гравці",
        pet_battle_victories = "Гравці, яких було переможено в битві вихованців",
        timer_units = {
            { source = "Day", translated = "дн" },
            { source = "Hr", translated = "год" },
            { source = "Min", translated = "хв" },
            { source = "Sec", translated = "с" },
        },
    },
    items = {
        merchant_page = function (current, total)
            return "Сторінка " .. current .. " з " .. total
        end,
    },
    map_labels = {
        battlefield_time_units = { Day = "дн", Days = "дн", Hr = "год", Min = "хв", Sec = "с" },
        ui_message_formats = {
            arguments = {
                ERROR_CLUB_ACTION_INVITE_MEMBER = "ui",
                ERROR_CLUB_ACTION_REDEEM_TICKET = "ui",
                ERR_HOUSE_EDITOR_MODE_FAILED_FMT = "ui",
                ERR_HOUSE_RESET_FAILED_FMT = "ui",
                ERR_HOUSING_BLUEPRINT_DELETE_FAILED_FMT = "ui",
                ERR_LEARN_ABILITY_S = "spell",
                ERR_LEARN_PASSIVE_S = "spell",
                ERR_LEARN_SPELL_S = "spell",
                ERR_PET_LEARN_ABILITY_S = "spell",
                ERR_PET_LEARN_SPELL_S = "spell",
                ERR_PET_SPELL_ALREADY_KNOWN_S = "spell",
                ERR_PET_SPELL_UNLEARNED_S = "spell",
                ERR_SPELL_ALREADY_KNOWN_S = "spell",
                ERR_SPELL_UNLEARNED_S = "spell",
                ERR_TAME_FAILED = "ui",
                ERR_USE_LOCKED_WITH_SPELL_KNOWN_SI = "spell",
                HOUSING_BLUEPRINT_COLLECTION_ERROR_FMT = "ui",
                HOUSING_BLUEPRINT_IMPORT_ERROR_FMT = "ui",
                SPELL_FAILED_CANT_UNTALENT = "spell",
                SPELL_FAILED_EXCEEDED_WEEKLY_USAGE = "spell",
                SPELL_FAILED_MIN_SKILL = "skill",
                SPELL_FAILED_NEED_MORE_ITEMS = "item",
                SPELL_FAILED_ONLY_SHAPESHIFT = "spell",
                SPELL_FAILED_OPTIONAL_REAGENTS = "item",
                SPELL_FAILED_REAGENTS = "item",
                SPELL_FAILED_REQUIRES_AREA = "zone",
            },
            -- Direct FrameXML writes may lack an error ID. Cast failures can
            -- also arrive already formatted inside the generic %s message.
            fallback = {
                "ACHIEVEMENT_WATCH_TOO_MANY", "ERROR_CLUB_ACTION_INVITE_MEMBER",
                "ERROR_CLUB_ACTION_REDEEM_TICKET", "ERR_HOUSE_EDITOR_MODE_FAILED_FMT",
                "ERR_HOUSE_RESET_FAILED_FMT", "ERR_HOUSING_BLUEPRINT_DELETE_FAILED_FMT",
                "ERR_LFG_MEMBERS_REQUIRED", "ERR_PET_LEARN_ABILITY_S",
                "ERR_PET_LEARN_SPELL_S", "ERR_PET_SPELL_ALREADY_KNOWN_S",
                "ERR_PET_SPELL_UNLEARNED_S", "ERR_SPELL_ALREADY_KNOWN_S",
                "HOUSING_BLUEPRINT_COLLECTION_ERROR_FMT", "KIOSK_SESSION_EXPIRE_WARNING",
                "QUEST_WATCH_TOO_MANY", "TOO_MANY_WATCHED_TOKENS",
                "SPELL_FAILED_CANT_UNTALENT", "SPELL_FAILED_EQUIPPED_ITEM_CLASS_MAINHAND",
                "SPELL_FAILED_EQUIPPED_ITEM_CLASS_OFFHAND", "SPELL_FAILED_EQUIPPED_ITEM_CLASS",
                "SPELL_FAILED_EXCEEDED_WEEKLY_USAGE", "SPELL_FAILED_FISHING_TOO_LOW",
                "SPELL_FAILED_GLYPH_EXCLUSIVE_CATEGORY", "SPELL_FAILED_GLYPH_INVALID_SPEC",
                "SPELL_FAILED_MIN_SKILL", "SPELL_FAILED_NEED_AMMO_POUCH",
                "SPELL_FAILED_NEED_EXOTIC_AMMO", "SPELL_FAILED_NEED_MORE_ITEMS",
                "SPELL_FAILED_NO_DUNGEON_ENCOUNTER", "SPELL_FAILED_ONLY_SHAPESHIFT",
                "SPELL_FAILED_OPTIONAL_REAGENTS", "SPELL_FAILED_PREVENTED_BY_MECHANIC",
                "SPELL_FAILED_REAGENTS", "SPELL_FAILED_REQUIRES_AREA",
                "SPELL_FAILED_REQUIRES_SPELL_FOCUS", "HOUSING_BLUEPRINT_IMPORT_ERROR_FMT",
            },
        },
        discovered = function (zone)
            return "Відкрито нову територію: " .. zone
        end,
        faction_territory = function (faction)
            local territories = {
                ["Альянс"] = "Територія Альянсу",
                ["Орда"] = "Територія Орди",
            }
            return territories[faction]
        end,
    },
}

