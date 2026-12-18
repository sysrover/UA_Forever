-- Canonical translations, consolidated with the existing winning values.
local _, addonTable = ...

-- Player-visible wording used by tooltip adapters. Runtime code owns safe
-- reads, semantic slots and Blizzard lifecycle; this catalog owns Ukrainian
-- labels, grammar and dynamic formatters.
local tooltip = {
    legacy_reward_descriptions = {
        ["Summons a tiny spectral bear cub as your companion."] =
            "Викликає маленьке примарне ведмежа, яке супроводжуватиме вас.",
        ["Show your dedication with this spectral bear-themed tabard."] =
            "Покажіть свою відданість, одягнувши цю гербову накидку із зображенням примарного ведмедя.",
        ["Summons and dismisses an Epic rideable spectral bear mount that moves at 100% increased speed."] =
            "Викликає або відпускає епічного примарного ведмедя для верхової їзди, який збільшує швидкість пересування на 100%.",
        ["Join a shootout with your air rifle. You and other players with this rifle can Stun each other. Even keeps score!"] =
            "Влаштуйте перестрілку з пневматичної рушниці. Ви та інші гравці з такою рушницею можете приголомшувати одне одного. Вона навіть веде рахунок!",
    },
    legacy_reward_claim_source = "Visit Innkeeper Wiley in Ratchet to claim your reward.",
    legacy_reward_claim = "Відвідайте корчмаря Вайлі в Брашпилі, щоб отримати нагороду.",
    -- AuraUtil's dispel categories in build 1.60.1.70170. Display labels only.
    aura_dispel_names = {
        Magic = "Магія",
        Curse = "Прокляття",
        Disease = "Хвороба",
        Poison = "Отрута",
        Bleed = "Кровотеча",
    },
    dynamic_value_phrases = {
        ["until canceled"] = "до скасування",
    },
    dynamic_value_words = {
        sec = "с", secs = "с", second = "с", seconds = "с",
        min = "хв", mins = "хв", minute = "хв", minutes = "хв",
        hr = "год", hrs = "год", hour = "год", hours = "год",
        day = "дн", days = "дн",
    },
    requirement_names = {
        Shield = "Щит",
        Shields = "Щити",
    },
    power_resources = {
        Rage = "люті",
        Mana = "мани",
        Energy = "енергії",
        Focus = "концентрації",
    },
    item_effect_prefix = {
        learn = "Навчає:",
        use = "Використання:",
        equip = "Екіпірування:",
        hit = "При влучанні:",
    },
    item_name_suffixes = {
        ["of the Bear"] = "ведмедя",
        ["of the Beast"] = "звіра",
        ["of Agility"] = "спритності",
        ["of Strength"] = "сили",
        ["of Eluding"] = "ухилення",
        ["of Intellect"] = "інтелекту",
        ["of Spirit"] = "духу",
        ["of Stamina"] = "витривалості",
        ["of the Owl"] = "сови",
        ["of the Eagle"] = "орла",
        ["of the Whale"] = "кита",
        ["of the Gorilla"] = "горили",
        ["of the Falcon"] = "сокола",
        ["of the Boar"] = "кнура",
        ["of the Wolf"] = "вовка",
        ["of the Tiger"] = "тигра",
        ["of Power"] = "могутності",
        ["of Magic"] = "магії",
        ["of Healing"] = "зцілення",
        ["of Defense"] = "захисту",
        ["of Regeneration"] = "регенерації",
        ["of Concentration"] = "зосередженості",
        ["of Arcane Protection"] = "захисту від аркани",
        ["of Fire Protection"] = "захисту від вогню",
        ["of Frost Protection"] = "захисту від криги",
        ["of Nature Protection"] = "захисту від природи",
        ["of Shadow Protection"] = "захисту від тіні",
        ["of the Sorcerer"] = "чаклуна",
        ["of the Elder"] = "старійшини",
        ["of the Channeler"] = "провідника",
        ["of the Physician"] = "лікаря",
        ["of the Hierophant"] = "ієрофанта",
        ["of the Bandit"] = "бандита",
        ["of the Champion"] = "чемпіона",
        ["of the Defender"] = "захисника",
        ["of the Knight"] = "лицаря",
        ["of Arcane Wrath"] = "арканічного гніву",
        ["of Fiery Wrath"] = "полум'яного гніву",
        ["of Frozen Wrath"] = "морозного гніву",
        ["of Holy Wrath"] = "священного гніву",
        ["of Nature's Wrath"] = "гніву природи",
        ["of Shadow Wrath"] = "гніву тіні",
        ["of Arcane Resistance"] = "опору аркані",
        ["of Fire Resistance"] = "опору вогню",
        ["of Frost Resistance"] = "опору кризі",
        ["of Nature Resistance"] = "опору природі",
        ["of Shadow Resistance"] = "опору тіні",
        ["of the Monkey"] = "мавпи",
        ["of the Prophet"] = "пророка",
    },
    -- Standalone ItemNameDescription labels from build 1.60.1.70862.
    item_name_descriptions = {
        ["Raid Unique (3)"] = "Унікальний для рейду (3)",
        ["Blue"] = "Сині",
        ["Green"] = "Зелений",
        ["White"] = "Білий",
        ["Molten"] = "Розплавлений",
        ["Core Forged"] = "Викуваний у Надрах",
        ["Draconic"] = "Драконічний",
        ["Bloodied"] = "Закривавлений",
        ["Shadowflame"] = "Тіньове полум'я",
        ["Timeworn"] = "Потертий часом",
        ["Void-Touched"] = "Торкнутий Порожнечею",
        ["Sanctified"] = "Освячений",
        ["Rank 1"] = "Ранг 1",
        ["Rank 2"] = "Ранг 2",
        ["Rank 3"] = "Ранг 3",
        ["Rank 4"] = "Ранг 4",
        ["Rank 5"] = "Ранг 5",
        ["Rank 6"] = "Ранг 6",
        ["Rank 7"] = "Ранг 7",
        ["Rank 8"] = "Ранг 8",
        ["Rank 9"] = "Ранг 9",
        ["Rank 10"] = "Ранг 10",
        ["Soulfrost"] = "Мороз душі",
        ["Grey"] = "Сірий",
        ["Season of Discovery"] = "Сезон відкриттів",
        ["Scarlet Uniform"] = "Форма Багряного Походу",
        ["Charm"] = "Оберіг",
        ["Vessel of Transmutation"] = "Посудина трансмутації",
        ["PTR Only"] = "Лише для PTR",
        ["Test"] = "Тест",
        ["Max Rank"] = "Максимальний ранг",
        ["Apprentice"] = "Учень",
        ["Journeyman"] = "Підмайстер",
        ["Expert"] = "Експерт",
        ["Artisan"] = "Ремісник",
        ["Scarce"] = "Дефіцитний",
        ["Crafted"] = "Виготовлений",
    },
    -- ItemLimitCategory names belong only to the Unique/Unique-Equipped payload.
    item_limit_category_names = {
        ["Signet Ring of the Bronze Dragonflight"] = "перстень-печатка бронзових драконів",
        ["Trinket of the Dawn"] = "Аксесуар Світанку",
        ["Supply Shipment"] = "партія припасів",
        ["Waylaid Shipment"] = "Загублена партія припасів",
        ["Void Pearl"] = "Перлина Порожнечі",
        ["Void-Touched"] = "Торкнутий Порожнечею",
        ["Ashenvale Spoils of War"] = "Воєнні трофеї Ясенедолу",
        ["Hypercharged Gear"] = "Гіперзаряджене спорядження",
        ["Blood Moon"] = "Кривавий місяць",
        ["Blazefury"] = "Палюча лють",
        ["Striker"] = "Ударник",
        ["Zila Gular"] = "Зіла Ґулар",
        ["Jeweled Healing Focus"] = "Оздоблений самоцвітами осередок зцілення",
        ["Crystallized Tear"] = "Кристалізована сльоза",
        ["Obsidian Weapon"] = "Обсидіанова зброя",
        ["Desecrated Ring"] = "Осквернений перстень",
        ["Hand of Justice"] = "рука правосуддя",
        ["Sword in the Stone"] = "Меч у камені",
        ["Adaptation"] = "Адаптація",
        ["Bough of the World Tree"] = "Гілка Світового Дерева",
        ["Undermine Trinkets"] = "Аксесуари Підштольні",
        ["Artisan's Tier"] = "Комплект ремісника",
        ["Everlook Prototype"] = "Прототип Завшегляду",
        ["Watcher's Ring"] = "Перстень спостерігача",
        ["Royal Seal"] = "Королівська печатка",
        ["Tusk of Umbrinoth"] = "Бивень Умбрінота",
        ["Rune of Battle"] = "Руна битви",
        ["Seal of Battle"] = "Печатка битви",
        ["Talisman of Battle"] = "Талісман битви",
        ["Arena Master"] = "Майстер арени",
        ["Band of Don"] = "Перстень Дона",
        ["Gift of the Wild Gods"] = "Дар диких богів",
    },
    translated_cast_markers = {
        ["Миттєво"] = true,
    },
    comparison_item_labels = {
        Armor = "Броня", armor = "Броня",
        ["Critical Strike Chance"] = "ймовірність критичного удару",
        Cloth = "Тканина", Leather = "Шкіряний", Mail = "Кольчуга",
        Plate = "Лати", Head = "Голова", Neck = "Шия",
        Shoulder = "Плечі", Shoulders = "Плечі", Back = "Спина",
        Chest = "Груди", Wrist = "Зап'ястя", Hands = "Кисті",
        Waist = "Пояс", Legs = "Ноги", Feet = "Ступні",
        Finger = "Палець", Trinket = "Аксесуар",
        Shirt = "Сорочка", Tabard = "Гербова накидка",
        Sword = "Меч", Dagger = "Кинджал", Staff = "Посох",
        Polearm = "Древкова зброя", Gun = "Рушниця",
        Bow = "Лук", Crossbow = "Арбалет", Wand = "Жезл",
    },
    -- Item tooltip vocabulary emitted by GlobalStrings/TooltipData in client
    -- build 1.60.1.70058. These keys are English client output, never
    -- translated text used for recognition.
    item_line_exact = {
        ["Use: Teaches you how to summon this mount."] =
            "Використання: навчає викликати цю їздову тварину.",
        ["Scarce"] = "Дефіцитний",
        ["|cFF87ABFFScarce|r"] = "|cFF87ABFFДефіцитний|r",
        ["Soulbound"] = "Прив’язано до персонажа",
        ["Binds when picked up"] = "Прив’язується при отриманні",
        ["Binds when equipped"] = "Прив’язується при спорядженні",
        ["Binds when used"] = "Прив’язується при використанні",
        ["Binds to account"] = "Прив’язується до облікового запису",
        ["Quest Item"] = "Предмет завдання",
        ["Unique"] = "Унікальний",
        ["Unique-Equipped"] = "Унікальний споряджений",
        ["<Right Click to Read>"] =
            "<Клацніть правою кнопкою щоб прочитати>",
        ["One-Hand"] = "Одноручна",
        ["Two-Hand"] = "Дворучна",
        ["Main Hand"] = "Основна рука",
        ["Off Hand"] = "Друга рука",
        ["Held In Off-hand"] = "Тримається в другій руці",
        ["Ranged"] = "Дальній бій",
        ["Shield"] = "Щит",
        ["Cloth"] = "Тканина",
        ["Leather"] = "Шкіра",
        ["Mail"] = "Кольчуга",
        ["Plate"] = "Лати",
        ["Axe"] = "Сокира",
        ["Mace"] = "Булава",
        ["Sword"] = "Меч",
        ["Dagger"] = "Кинджал",
        ["Fist Weapon"] = "Кистьова зброя",
        ["Staff"] = "Посох",
        ["Polearm"] = "Древкова зброя",
        ["Bow"] = "Лук",
        ["Crossbow"] = "Арбалет",
        ["Gun"] = "Рушниця",
        ["Wand"] = "Жезл",
        ["Thrown"] = "Метальна зброя",
        -- Remaining weapon/armor DisplayName and VerboseName values from
        -- ItemClass/ItemSubClass in build 1.60.1.70888. Keep these on the
        -- shared exact path for both structured columns and comparison writes.
        ["Weapon"] = "Зброя",
        ["Armor"] = "Броня",
        ["Warglaives"] = "Бойові ґлефи",
        ["Exotic"] = "Екзотичний",
        ["Miscellaneous"] = "Різне",
        ["Spear"] = "Спис",
        ["Fishing Pole"] = "Вудка",
        ["Cosmetic"] = "Косметика",
        ["Libram"] = "Лібрям",
        ["Idol"] = "Ідол",
        ["Totem"] = "Тотем",
        ["One-Handed Axes"] = "Одноручні сокири",
        ["Two-Handed Axes"] = "Дворучні сокири",
        ["Bows"] = "Луки",
        ["Guns"] = "Рушниці",
        ["One-Handed Maces"] = "Одноручні булави",
        ["Two-Handed Maces"] = "Дворучні булави",
        ["Polearms"] = "Древкова зброя",
        ["One-Handed Swords"] = "Одноручні мечі",
        ["Two-Handed Swords"] = "Дворучні мечі",
        ["Staves"] = "Посохи",
        ["One-Handed Exotics"] = "Одноручна екзотична зброя",
        ["Two-Handed Exotics"] = "Дворучна екзотична зброя",
        ["Fist Weapons"] = "Кулачна зброя",
        ["Daggers"] = "Кинджали",
        ["Spears"] = "Списи",
        ["Crossbows"] = "Арбалети",
        ["Wands"] = "Жезли",
        ["Shields"] = "Щити",
        ["Librams"] = "Лібрями",
        ["Idols"] = "Ідоли",
        ["Totems"] = "Тотеми",
        ["Already Known"] = "Уже відомо",
        ["Requires Hated with this faction."] = "Потрібна репутація «Ненависть» із цією фракцією.",
        ["Requires Hostile with this faction."] = "Потрібна ворожа репутація з цією фракцією.",
        ["Requires Unfriendly with this faction."] = "Потрібна недружня репутація з цією фракцією.",
        ["Requires Neutral with this faction."] = "Потрібна нейтральна репутація з цією фракцією.",
        ["Requires Friendly with this faction."] = "Потрібна дружня репутація з цією фракцією.",
        ["Requires Honored with this faction."] = "Потрібна репутація «Повага» з цією фракцією.",
        ["Requires Revered with this faction."] = "Потрібна репутація «Шанований» із цією фракцією.",
        ["Requires Exalted with this faction."] = "Потрібна репутація «Піднесення» з цією фракцією.",
        ["Sell Price:"] = "Ціна продажу:",
        ["Press F6 to submit an issue for this Item"] =
            "F6: повідомити про помилку",
        ["If you replace this item, the following stat changes will occur:"] =
            "Заміна цього предмета призведе до зміни таких характеристик:",
        ["If you replace these items, the following stat changes will occur:"] =
            "Заміна цих предметів призведе до зміни наступних характеристик:",
    },
    -- Class/subclass IDs from ItemClass.db2 and ItemSubClass.db2 in build
    -- 1.60.1.70058. Runtime verifies the visible English label against the
    -- corresponding build row before using these translations.
    item_class_names = {
        [6] = "Снаряд",
    },
    item_subclass_names = {
        [6] = {
            [2] = "Стріла",
            [3] = "Куля",
        },
    },
    resistance_schools = {
        arcane = "таємної магії", fire = "вогню", frost = "криги",
        nature = "природи", shadow = "тіні", holy = "світла",
    },
}

tooltip.item_set_bonus_label = "Набір"

tooltip.format = {
    -- Optional Blizzard_PTRFeedback owns the report type and actual keybind.
    ptr_feedback = function (shortcut)
        return shortcut .. ": повідомити про помилку"
    end,
    item_set_name = function (name, equipped, total)
        return name .. " (" .. equipped .. "/" .. total .. ")"
    end,
    item_set_bonus = function (count, description)
        if not count then return tooltip.item_set_bonus_label .. ": " .. description end
        return "(" .. count .. ") Комплект: " .. description
    end,
    dynamic_value_range = function (value)
        return (value:gsub("([%d%.,]+)%s+to%s+([%d%.,]+)", "%1–%2"))
    end,
    dynamic_token_value = function (identity, value, previous_text)
        if identity ~= "$z" then return nil end
        local translated = addonTable.zone and addonTable.zone[value]
        if type(translated) ~= "string" then return value end
        if previous_text:match("^до%s*$") or previous_text:match("%sдо%s*$") then
            return addonTable.use("ukrainian_grammar").location_genitive(translated)
                or ("локації «" .. translated .. "»")
        end
        return translated
    end,
    aura_time_remaining = function (amount, unit)
        local translated_unit = tooltip.dynamic_value_words[unit:lower()]
        if not translated_unit then return nil end
        return "Залишилося " .. amount .. " " .. translated_unit
    end,
    spell_cooldown = function (source)
        local amount, unit = source:match("^(%d[%d.,]*) (%a+) cooldown$")
        local translated_unit = unit and tooltip.dynamic_value_words[unit:lower()]
        if translated_unit then return "Час відновлення: " .. amount .. " " .. translated_unit end
    end,
    item_use = function (description, cooldown, unit)
        local result = "Використання: " .. description
        if cooldown then
            result = result .. " (Перезарядка: " .. cooldown
                .. (unit == "min" and " хв.)" or " с)")
        end
        return result
    end,
    item_cooldown = function (amount, unit)
        local translated_unit = tooltip.dynamic_value_words[unit:lower()]
        if not translated_unit then return nil end
        return " (Перезарядка: " .. amount .. " " .. translated_unit .. ")"
    end,
    item_skill_requirement = function (skill, rank)
        return "Необхідно: " .. skill .. " (" .. rank .. ")"
    end,
    player_identity = function (level, race)
        return "Рівень " .. level .. ": " .. race .. " (Гравець)"
    end,
    talent_points = function (count, form, tree)
        return "Вкладіть ще " .. count .. " " .. form
            .. " у гілку талантів «" .. tree .. "»."
    end,
    resistance = function (school, level, average)
        return "Підвищує опір атакам, заклинанням і здібностям школи "
            .. school .. ".\n\nСередній опір проти ворога " .. level
            .. "-го рівня: |cffffffff" .. average .. "%|r"
    end,
}

-- Names verified against GlobalStrings and ChrTitles in 1.60.1.70170;
-- wording is retained from factions-taxi-titles/titles_uk.json.
tooltip.pvp_rank_names = {
    Private = "Рядовий", Corporal = "Капрал", Sergeant = "Сержант",
    ["Master Sergeant"] = "Майстер-сержант", ["Sergeant Major"] = "Старший сержант",
    Knight = "Лицар", ["Knight-Lieutenant"] = "Лицар-лейтенант",
    ["Knight-Captain"] = "Лицар-капітан", ["Knight-Champion"] = "Лицар-чемпіон",
    ["Lieutenant Commander"] = "Лейтенант-командир", Commander = "Командир",
    Marshal = "Маршал", ["Field Marshal"] = "Фельдмаршал",
    ["Grand Marshal"] = "Великий маршал", Scout = "Розвідник", Grunt = "Рубайло",
    ["Senior Sergeant"] = "Старший сержант", ["First Sergeant"] = "Перший сержант",
    ["Stone Guard"] = "Кам'яний вартовий", ["Blood Guard"] = "Кривавий вартовий",
    Legionnaire = "Легіонер", Centurion = "Центуріон", Champion = "Чемпіон",
    ["Lieutenant General"] = "Генерал-лейтенант", General = "Генерал",
    Warlord = "Воєначальник", ["High Warlord"] = "Верховний воєвода",
}

tooltip.item_set_names = {
    ["Wildheart Raiment"] = "Вбрання дикого серця",
    ["Feralheart Raiment"] = "Вбрання лютого серця",
    ["Beaststalker Armor"] = "Обладунок ловця звірів",
    ["Beastmaster Armor"] = "Обладунок володаря звірів",
    ["Magister's Regalia"] = "Регалії магістра",
    ["Sorcerer's Regalia"] = "Регалії чаклуна",
    ["Lightforge Armor"] = "Світлокований обладунок",
    ["Soulforge Armor"] = "Духокований обладунок",
    ["Vestments of the Devout"] = "Шати відданості",
    ["Vestments of the Virtuous"] = "Шати доброчесності",
    ["Shadowcraft Armor"] = "Обладунок тіньового ремесла",
    ["Darkmantle Armor"] = "Обладунок покрову темряви",
    ["The Elements"] = "Стихії",
    ["The Five Thunders"] = "П'ять громів",
    ["Dreadmist Raiment"] = "Вбрання імли жаху",
    ["Deathmist Raiment"] = "Вбрання імли смерті",
    ["Battlegear of Valor"] = "Бойове спорядження доблесті",
    ["Battlegear of Heroism"] = "Бойове спорядження героїзму",
    ["Partners in Crime"] = "Спільники",
    ["Krol'dok Battlegear"] = "Бойове спорядження Крол’дока",
    ["Lieutenant Commander's Battlegear"] = "Бойове спорядження лейтенанта-командира",
    ["Rotmender's Raiment"] = "Шати гнилоцілителя",
    ["Stormcaller's Garb"] = "Вбрання бурезова",
    ["Arcanist Regalia"] = "Регалії чародія потаємних знань",
    ["Felheart Raiment"] = "Вбрання скверносерця",
    ["Vestments of Prophecy"] = "Шати пророцтва",
    ["Nightslayer Armor"] = "Обладунок нічного вбивці",
    ["Cenarion Raiment"] = "Кенарієве вбрання",
    ["The Earthfury"] = "Лють землі",
    ["Giantstalker Armor"] = "Обладунок велетнелова",
    ["Lawbringer Armor"] = "Обладунок Законника",
    ["Battlegear of Might"] = "Бойове спорядження могутності",
    ["Volcanic Armor"] = "Вулканічний обладунок",
    ["Imperial Plate"] = "Імперські лати",
    ["Vindicator's Battlegear"] = "Бойове спорядження поборника",
    ["Freethinker's Armor"] = "Обладунок вільнодумця",
    ["Augur's Regalia"] = "Регалії авгура",
    ["Predator's Armor"] = "Обладунок хижака",
    ["Madcap's Outfit"] = "Вбрання зірвиголови",
    ["Haruspex's Garb"] = "Вбрання гаруспіка",
    ["Confessor's Raiment"] = "Шати сповідника",
    ["Demoniac's Threads"] = "Шати одержимого",
    ["Illusionist's Attire"] = "Вбрання ілюзіоніста",
    ["Twilight Trappings"] = "Сутінкове спорядження культиста",
    ["Genesis Raiment"] = "Вбрання буття",
    ["Battlegear of Unyielding Strength"] = "Бойове спорядження непохитної сили",
    ["Conqueror's Battlegear"] = "Бойове спорядження завойовника",
    ["Deathdealer's Embrace"] = "Обійми смертоносця",
    ["Emblems of Veiled Shadows"] = "Відзнаки прихованих тіней",
    ["Doomcaller's Attire"] = "Вбрання згубоклича",
    ["Implements of Unspoken Names"] = "Знаряддя невимовних імен",
    ["Gift of the Gathering Storm"] = "Дар прийдешньої бурі",
    ["Enigma Vestments"] = "Шати таїнства",
    ["Trappings of Vaulted Secrets"] = "Спорядження похованих таємниць",
    ["Avenger's Battlegear"] = "Бойове спорядження месника",
    ["Garments of the Oracle"] = "Шати оракула",
    ["Finery of Infinite Wisdom"] = "Оздоби нескінченної мудрості",
    ["Striker's Garb"] = "Вбрання нападника",
    ["Trappings of the Unseen Path"] = "Спорядження Незримого Шляху",
    ["Dreamwalker Raiment"] = "Вбрання сноходця",
    ["Dreadnaught's Battlegear"] = "Бойове спорядження безстрашності",
    ["Bonescythe Armor"] = "Обладунок кістяної коси",
    ["Vestments of Faith"] = "Шати віри",
    ["Frostfire Regalia"] = "Регалії крижаного вогню",
    ["The Earthshatterer"] = "Землетрощитель",
    ["Redemption Armor"] = "Обладунок спокути",
    ["Plagueheart Raiment"] = "Вбрання чумного серця",
    ["Cryptstalker Armor"] = "Обладунок склепного ловця",
    ["Battlegear of Undead Slaying"] = "Бойове спорядження для знищення невмерлих",
    ["Undead Slayer's Armor"] = "Обладунок винищувача невмерлих",
    ["Garb of the Undead Slayer"] = "Вбрання винищувача невмерлих",
    ["Regalia of Undead Cleansing"] = "Регалії винищення невмерлих",
    ["The Gladiator"] = "Гладіатор",
    ["Dal'Rend's Arms"] = "Зброя Дал’Ренда",
    ["Spider's Kiss"] = "Поцілунок павука",
    ["The Postmaster"] = "Листоноша",
    ["Cadaverous Garb"] = "Трупне вбрання",
    ["Necropile Raiment"] = "Вбрання некрокупи",
    ["Bloodmail Regalia"] = "Криваві кольчужні регалії",
    ["Deathbone Guardian"] = "Вартовий кістки смерті",
    ["Devilsaur Armor"] = "Обладунок дияволозавра",
    ["Ironfeather Armor"] = "Залізноперий обладунок",
    ["Defias Leather"] = "Шкіряний обладунок Непокірних",
    ["Chain of the Scarlet Crusade"] = "Кольчуга Багряного Походу",
    ["Garb of Thero-shan"] = "Вбрання Теро-шан",
    ["Bloodvine Garb"] = "Вбрання з кривавої лози",
    ["Primal Batskin"] = "Первісна кажаняча шкіра",
    ["Blood Tiger Harness"] = "Обладунок кривавого тигра",
    ["Bloodsoul Embrace"] = "Обійми кривавої душі",
    ["The Darksoul"] = "Темна душа",
    ["Black Dragon Mail"] = "Кольчуга з луски чорного дракона",
    ["Green Dragon Mail"] = "Кольчуга із зеленої драконячої луски",
    ["Blue Dragon Mail"] = "Кольчуга із синьої драконячої луски",
    ["The Highlander's Resolution"] = "Непохитність горця",
    ["The Highlander's Resolve"] = "Рішучість горця",
    ["The Highlander's Determination"] = "Цілеспрямованість горця",
    ["The Highlander's Fortitude"] = "Стійкість горця",
    ["The Highlander's Purpose"] = "Мета горця",
    ["The Highlander's Will"] = "Воля горця",
    ["The Highlander's Intent"] = "Намір горця",
    ["The Defiler's Resolution"] = "Непохитність осквернителя",
    ["The Defiler's Determination"] = "Цілеспрямованість осквернителя",
    ["The Defiler's Fortitude"] = "Стійкість осквернителя",
    ["The Defiler's Purpose"] = "Мета осквернителя",
    ["The Defiler's Will"] = "Воля осквернителя",
    ["The Defiler's Intent"] = "Намір осквернителя",
    ["Champion's Battlegear"] = "Бойове спорядження чемпіона",
    ["Champion's Earthshaker"] = "Землетрус чемпіона",
    ["Champion's Regalia"] = "Регалії чемпіона",
    ["Champion's Raiment"] = "Вбрання чемпіона",
    ["Lieutenant Commander's Regalia"] = "Регалії лейтенанта-командира",
    ["Lieutenant Commander's Raiment"] = "Вбрання лейтенанта-командира",
    ["Champion's Threads"] = "Стрій чемпіона",
    ["Lieutenant Commander's Threads"] = "Стрій лейтенанта-командира",
    ["Champion's Vestments"] = "Шати чемпіона",
    ["Lieutenant Commander's Vestments"] = "Шати лейтенанта-командира",
    ["Champion's Pursuit"] = "Погоня чемпіона",
    ["Lieutenant Commander's Pursuit"] = "Погоня лейтенанта-командира",
    ["Lieutenant Commander's Sanctuary"] = "Святилище лейтенанта-командира",
    ["Champion's Sanctuary"] = "Святилище чемпіона",
    ["Warlord's Battlegear"] = "Бойове спорядження воєначальника",
    ["Field Marshal's Battlegear"] = "Бойове спорядження фельдмаршала",
    ["Warlord's Earthshaker"] = "Землетрус воєначальника",
    ["Warlord's Regalia"] = "Регалії воєначальника",
    ["Field Marshal's Regalia"] = "Регалії фельдмаршала",
    ["Field Marshal's Raiment"] = "Вбрання фельдмаршала",
    ["Warlord's Raiment"] = "Вбрання воєначальника",
    ["Warlord's Threads"] = "Стрій воєначальника",
    ["Field Marshal's Threads"] = "Стрій фельдмаршала",
    ["Warlord's Vestments"] = "Шати воєначальника",
    ["Field Marshal's Vestments"] = "Шати фельдмаршала",
    ["Field Marshal's Pursuit"] = "Погоня фельдмаршала",
    ["Warlord's Pursuit"] = "Погоня воєначальника",
    ["Field Marshal's Sanctuary"] = "Святилище фельдмаршала",
    ["Warlord's Sanctuary"] = "Святилище воєначальника",
    ["Lieutenant Commander's Aegis"] = "Егіда лейтенанта-командира",
    ["Field Marshal's Aegis"] = "Егіда фельдмаршала",
    ["Champion's Battlearmor"] = "Бойовий обладунок чемпіона",
    ["Champion's Stormcaller"] = "Бурезов чемпіона",
    ["Champion's Refuge"] = "Прихисток чемпіона",
    ["Champion's Investiture"] = "Облачення чемпіона",
    ["Champion's Dreadgear"] = "Спорядження жаху чемпіона",
    ["Champion's Arcanum"] = "Арканум чемпіона",
    ["Champion's Pursuance"] = "Переслідування чемпіона",
    ["Lieutenant Commander's Redoubt"] = "Редут лейтенанта-командира",
    ["Lieutenant Commander's Battlearmor"] = "Бойовий обладунок лейтенанта-командира",
    ["Lieutenant Commander's Dreadgear"] = "Спорядження жаху лейтенанта-командира",
    ["Lieutenant Commander's Guard"] = "Захист лейтенанта-командира",
    ["Lieutenant Commander's Pursuance"] = "Переслідування лейтенанта-командира",
    ["Lieutenant Commander's Refuge"] = "Прихисток лейтенанта-командира",
    ["Blood Guard's Plate"] = "Лати кривавого вартового",
    ["Knight-Lieutenant's Plate"] = "Лати лицаря-лейтенанта",
    ["Knight-Lieutenant's Imbued Plate"] = "Загартовані лати лицаря-лейтенанта",
    ["Knight-Lieutenant's Lamellar Plate"] = "Пластинчасті лати лицаря-лейтенанта",
    ["Blood Guard's Mail"] = "Кольчуга кривавого вартового",
    ["Blood Guard's Pulsing Mail"] = "Пульсуюча кольчуга кривавого вартового",
    ["Blood Guard's Inscribed Mail"] = "Гравійована кольчуга кривавого вартового",
    ["Blood Guard's Chain"] = "Плетена кольчуга кривавого вартового",
    ["Knight-Lieutenant's Chain"] = "Плетена кольчуга лицаря-лейтенанта",
    ["Blood Guard's Leather"] = "Шкіряний обладунок кривавого вартового",
    ["Knight-Lieutenant's Leather"] = "Шкіряний обладунок лицаря-лейтенанта",
    ["Blood Guard's Restored Leather"] = "Відновлений шкіряний обладунок кривавого вартового",
    ["Knight-Lieutenant's Restored Leather"] = "Відновлений шкіряний обладунок лицаря-лейтенанта",
    ["Blood Guard's Crackling Leather"] = "Тріскучий шкіряний обладунок кривавого вартового",
    ["Knight-Lieutenant's Crackling Leather"] = "Тріскучий шкіряний обладунок лицаря-лейтенанта",
    ["Blood Guard's Dreadweave"] = "Жахоткане вбрання кривавого вартового",
    ["Knight-Lieutenant's Dreadweave"] = "Жахоткане вбрання лицаря-лейтенанта",
    ["Blood Guard's Satin"] = "Атласний обладунок кривавого вартового",
    ["Knight Lieutenant's Satin"] = "Атласний обладунок лицаря-лейтенанта",
    ["Knight-Lieutenant's Mail"] = "Кольчуга лицаря-лейтенанта",
    ["Warlord's Wildhide"] = "Дика шкура воєначальника",
    ["Warlord's Refuge"] = "Прихисток воєначальника",
    ["Warlord's Prowess"] = "Майстерність воєначальника",
    ["Warlord's Investiture"] = "Облачення воєначальника",
    ["Warlord's Thunderfist"] = "Громовий кулак воєначальника",
    ["Warlord's Wartide"] = "Хвиля війни воєначальника",
    ["Field Marshal's Wildhide"] = "Дика шкура фельдмаршала",
    ["Field Marshal's Refuge"] = "Прихисток фельдмаршала",
    ["Field Marshal's Prowess"] = "Майстерність фельдмаршала",
    ["Field Marshal's Investiture"] = "Облачення фельдмаршала",
    ["Field Marshal's Vindication"] = "Відплата фельдмаршала",
    ["Field Marshal's Redemption"] = "Спокута фельдмаршала",
    ["Champion's Wildhide"] = "Дика шкура чемпіона",
    ["Champion's Prowess"] = "Майстерність чемпіона",
    ["Champion's Thunderfist"] = "Громовий кулак чемпіона",
    ["Champion's Wartide"] = "Хвиля війни чемпіона",
    ["Lieutenant Commander's Wildhide"] = "Дика шкура лейтенанта-командира",
    ["Lieutenant Commander's Prowess"] = "Майстерність лейтенанта-командира",
    ["Lieutenant Commander's Investiture"] = "Облачення лейтенанта-командира",
    ["Lieutenant Commander's Redemption"] = "Спокута лейтенанта-командира",
    ["Lieutenant Commander's Vindication"] = "Відплата лейтенанта-командира",
    ["Champion's Aegis"] = "Егіда чемпіона",
    ["Warlord's Aegis"] = "Егіда воєначальника",
    ["Champion's Vindication"] = "Відплата чемпіона",
    ["Warlord's Vindication"] = "Відплата воєначальника",
    ["Lieutenant Commander's Earthshaker"] = "Землетрус лейтенанта-командира",
    ["Field Marshal's Earthshaker"] = "Землетрус фельдмаршала",
    ["Lieutenant Commander's Wartide"] = "Хвиля війни лейтенанта-командира",
    ["Field Marshal's Wartide"] = "Хвиля війни фельдмаршала",
    ["Lieutenant Commander's Thunderfist"] = "Громовий кулак лейтенанта-командира",
    ["Field Marshal's Thunderfist"] = "Громовий кулак фельдмаршала",
    ["Lightbreaker's Warplate"] = "Бойові лати губителя Світла",
    ["Lightbreaker's Battlegear"] = "Бойове спорядження губителя Світла",
    ["Duskwraith Armor"] = "Обладунок сутінкового привида",
    ["Duskwraith Leathers"] = "Шкіряне вбрання сутінкового привида",
    ["Dawnstalker Prowess"] = "Майстерність світанкового ловця",
    ["Dawnstalker Armor"] = "Обладунок світанкового ловця",
    ["Raiments of Revelation"] = "Вбрання одкровення",
    ["Vestments of Revelation"] = "Шати одкровення",
    ["Inquisition Warplate"] = "Бойові лати інквізиції",
    ["Inquisition Armor"] = "Обладунок інквізиції",
    ["Inquisition Bulwark"] = "Оплот інквізиції",
    ["Fireleaf Regalia"] = "Регалії Вогнелиста",
    ["Fireleaf Vestments"] = "Шати Вогнелиста",
    ["Waywatcher Ferocity"] = "Лють стража шляхів",
    ["Waywatcher Eclipse"] = "Затемнення стража шляхів",
    ["Waywatcher Raiment"] = "Вбрання стража шляхів",
    ["Waywatcher Guardian"] = "Охоронець стража шляхів",
    ["The Soulcrusher's Resolve"] = "Рішучість душогубця",
    ["The Soulcrusher"] = "Душогубець",
    ["The Soulcrusher's Rage"] = "Гнів душогубця",
    ["The Soulcrusher's Storm"] = "Буря душогубця",
    ["Heretic Stitchings"] = "Шати єретика",
    ["Heretic Raiment"] = "Вбрання єретика",
    ["Inquisition Shockplate"] = "Ударні лати інквізиції",
    ["Blessed Plate"] = "Благословенні лати",
    ["Stormcloth Regalia"] = "Регалії зі штормотканини",
    ["Rider of the Plaguelands"] = "Вершник Зачумлених земель",
    ["Blessing of Kalimdor"] = "Благословення Калімдору",
    ["Violet Sorcerer's Vestments"] = "Шати Фіолетового чародія",
    ["Defias Enforcer's Garb"] = "Вбрання карателя Непокірних",
    ["Manaflare Regalia"] = "Регалії спалаху мани",
    ["Grimstitch Armor"] = "Обладунок похмурого шва",
    ["Demonheart Raiment"] = "Вбрання демонічного серця",
    ["Wildstalker Armor"] = "Обладунок дикого ловця",
    ["Battlegear of Glory"] = "Бойове спорядження слави",
    ["Battleplate of Glory"] = "Бойові лати слави",
    ["Vestments of Conviction"] = "Шати переконання",
    ["Raiments of Conviction"] = "Вбрання переконання",
    ["Justice Battlegear"] = "Бойове спорядження справедливості",
    ["Justice Armor"] = "Обладунок справедливості",
    ["Justice Battleplate"] = "Бойові лати справедливості",
    ["The Spiritcaller"] = "Духоклич",
    ["The Spiritcaller's Rage"] = "Гнів духоклича",
    ["The Spiritcaller's Storm"] = "Буря духоклича",
    ["Grovekeeper Raiment"] = "Вбрання гайового вартового",
    ["Grovekeeper Rage"] = "Гнів гайового вартового",
    ["Grovekeeper Eclipse"] = "Затемнення гайового вартового",
    ["Grovekeeper Ferocity"] = "Лють гайового вартового",
}

-- Observed inspect-tooltip names that differ from ItemSparse in 70170.
-- Keep aliases scoped to their set; translate through the approved item ID.
tooltip.item_set_member_aliases = {
    [2133] = { ["Rotmender's Garb"] = 286978 },
}

tooltip.item_transmog_header = "Transmogrified to:"

local item_stat_names = {
    Strength = "сили", Stamina = "витривалості",
    Agility = "спритності", Intellect = "інтелекту", Spirit = "духу",
    ["Spell Power"] = "сили заклинань",
    ["Spell Damage"] = "шкоди заклинань",
    ["Attack Power"] = "сили атаки",
    ["ranged Attack Power"] = "сили дальньої атаки",
    ["Ranged Attack Power"] = "сили дальньої атаки",
    Armor = "броні", ["Weapon Damage"] = "шкоди зброї",
    ["All Resistances"] = "всіх видів опору",
}

local item_resistance_names = {
    Arcane = "таємної магії", Fire = "вогню", Frost = "криги",
    Nature = "природи", Shadow = "тіні", Holy = "світла",
}

-- Numeric equip effects from Spell.db2:Description_lang in 1.60.1.70170.
-- Match the complete stat label, including school and creature restrictions.
local item_attack_power_targets = {
    Demons = "демонів", Undead = "нежиті", Beasts = "звірів",
    Giants = "велетнів", Dragonkin = "драконідів",
    Elementals = "елементалів", ["Mechanical units"] = "механізмів",
    Humanoids = "гуманоїдів",
}

local function item_stat_name(stat)
    local name = item_stat_names[stat]
    if name then return name end
    local school = stat:match("^([A-Za-z]+) Resistance$")
    name = school and item_resistance_names[school]
    if name then return "опору " .. name end
    local target = stat:match("^Attack Power against (.+)$")
    name = target and item_attack_power_targets[target]
    return name and ("сили атаки проти " .. name) or nil
end

-- Rendered SpellItemEnchantment names in 1.60.1.70124. The client can
-- emit these without an enchantment ID, including on inspected equipment.
-- Recognition is whole-name only; this is not a substring/glossary search.
local item_modification_names = {
    ["Predatory Instincts"] = "Хижацькі інстинкти",
    ["Poultry Precision Scope"] = "Приціл пташиної точності",
    ["Abyssal Essence"] = "Сутність безодні",
    ["Aftershock"] = "Післяшок",
    ["Agonizing Torcher"] = "Мучитель вогнем",
    ["Alpha Tamer"] = "Приборкувач ватажків",
    ["Alternator"] = "Перемикач",
    ["Altruist"] = "Альтруїст",
    ["Amplification"] = "Підсилення",
    ["Ancestral Invigoration"] = "Бадьорість предків",
    ["Ancestral Warden"] = "Вартовий предків",
    ["Animalistic Expertise"] = "Звіряча майстерність",
    ["Annhilator"] = "Винищувач",
    ["Arbiter"] = "Арбітр",
    ["Arcane Specialization"] = "Спеціалізація на таємній магії",
    ["Arcanist"] = "чародій потаємних знань",
    ["Archbishop"] = "Архієпископ",
    ["Ardent Defender"] = "Палкий захисник",
    ["Arsonist"] = "Палій",
    ["Ascendant"] = "Вознесений",
    ["Astral Ascendant"] = "Астральний вознесений",
    ["Astral Shift"] = "Астральний зсув",
    ["Atonement"] = "Спокута",
    ["Augmented Seals"] = "Посилені печатки",
    ["Avoidant"] = "Спритний ухильник",
    ["Barbaric"] = "Варварський",
    ["Battle Forecaster"] = "Провісник бою",
    ["Beast Tender"] = "Доглядач звірів",
    ["Beastly"] = "Звірячий",
    ["Benevolent Seer"] = "Милосердний провидець",
    ["Black Belt"] = "Чорний пояс",
    ["Black Powder"] = "Чорний порох",
    ["Black and White"] = "Чорне та біле",
    ["Bloodseeker"] = "Шукач крові",
    ["Body and Soul"] = "Тіло та душа",
    ["Bounty Hunter"] = "Мисливець за головами",
    ["Breakthrough"] = "Прорив",
    ["Butcher"] = "Різник",
    ["Cannonball Barrage"] = "Гарматний обстріл",
    ["Celebrant"] = "Служитель обрядів",
    ["Chaos Harbinger"] = "Провісник хаосу",
    ["Chieftain"] = "вождь",
    ["Chillknife"] = "Крижаний ніж",
    ["Chronohealer"] = "Хронозцілювач",
    ["Clarity of Pain"] = "Ясність болю",
    ["Cometcaller"] = "Закликач комет",
    ["Contemnor"] = "Зневажник",
    ["Crimson Vial"] = "Багряна ампула",
    ["Cryomancer"] = "Кріомант",
    ["Damaged Rune"] = "Пошкоджена руна",
    ["Deadly Striker"] = "Смертоносний ударник",
    ["Death Strike"] = "Удар смерті",
    ["Deathbound"] = "Скутий смертю",
    ["Deathdealer"] = "Сівач смерті",
    ["Decimator"] = "Спустошувач",
    ["Deflective Tendencies"] = "Схильність до відбиття",
    ["Demonic Circle"] = "Демонічне коло",
    ["Demonic Exorcist"] = "Вигнач демонів",
    ["Demonlord"] = "Повелитель демонів",
    ["Demonslaying"] = "Винищення демонів",
    ["Destroyer"] = "Руйнівник",
    ["Devotee"] = "Відданий",
    ["Divine Illumination"] = "Божественне осяяння",
    ["Divine Plea"] = "Божественне благання",
    ["Dominus"] = "Володар",
    ["Drill Master"] = "Майстер муштри",
    ["Echoing Strikes"] = "Лункі удари",
    ["Efficient Striking"] = "Ефективні удари",
    ["Elder"] = "Старійшина",
    ["Elemental Master"] = "Володар стихій",
    ["Elemental Seer"] = "Провидець стихій",
    ["Elementalist"] = "Маг стихій",
    ["Empowered Flames"] = "Посилене полум’я",
    ["Empowered Frostbolt"] = "Посилена крижана стріла",
    ["Equilibrist"] = "Еквілібрист",
    ["Eternal Caretaker"] = "Вічний доглядач",
    ["Eternium Line"] = "Етернієва волосінь",
    ["Excommunicator"] = "Відлучувач",
    ["Executioner"] = "Кат",
    ["Exemplar"] = "Взірець",
    ["Exile"] = "Вигнанець",
    ["Exsanguinator"] = "Знекровлювач",
    ["Faded Rune"] = "Згасла руна",
    ["Faithful"] = "Вірний",
    ["Feathered Sage"] = "Пернатий мудрець",
    ["Fencer"] = "Фехтувальник",
    ["Ferocious Focus"] = "Люта зосередженість",
    ["Fiery Convergence"] = "Вогняне злиття",
    ["Flagellant's Whip"] = "Батіг бичувальника",
    ["Flamebringer"] = "Носій полум’я",
    ["Flamewraith"] = "Привид полум’я",
    ["Fleet Footed"] = "Прудконогий",
    ["Fleshfeaster"] = "Пожирач плоті",
    ["Font of Life"] = "Джерело життя",
    ["Forbidden Knowledge"] = "Заборонене знання",
    ["Frenetic"] = "Шалений",
    ["Frozen Power"] = "Крижана сила",
    ["Furious"] = "Лютий",
    ["Furycharged"] = "Сповнений люті",
    ["Gentle Paw"] = "Лагідна лапа",
    ["Ghost World"] = "Примарний світ",
    ["Gladiator"] = "Гладіатор",
    ["Graceful"] = "Граційний",
    ["Grant Life"] = "Дарування життя",
    ["Grove Defender"] = "Захисник гаю",
    ["Grove Tender"] = "Доглядач гаю",
    ["Harpoon"] = "Гарпун",
    ["Harvest of Souls"] = "Жнива душ",
    ["Hastened Healer"] = "Стрімкий цілитель",
    ["Hazard Harrier"] = "Переслідувач небезпек",
    ["Heir of the Elements"] = "Спадкоємець стихій",
    ["Heroic Leap"] = "Героїчний стрибок",
    ["Heroic Throw"] = "Героїчний кидок",
    ["Horn of Winter"] = "Ріг зими",
    ["Hound Master"] = "Повелитель гончаків",
    ["Huntsman"] = "Ловець",
    ["Icy Weapon"] = "Крижана зброя",
    ["Igniter"] = "Запалювач",
    ["Illuminator"] = "Осяювач",
    ["Incessant Attacker"] = "Невпинний нападник",
    ["Increased Stealth"] = "Посилена непомітність",
    ["Infernal Shepherd"] = "Пекельний пастир",
    ["Innervator"] = "Натхненник",
    ["Inquisitor"] = "Інквізитор",
    ["Ironclad"] = "Залізний панцир",
    ["Judicator"] = "Суддя",
    ["Justicar"] = "Юстиціар",
    ["Keeper of the Grove"] = "Хранитель гаю",
    ["Kindler"] = "Розпалювач",
    ["Kineticist"] = "Кінетик",
    ["Knife Juggler"] = "Жонглер ножами",
    ["Lacerator"] = "Роздирач",
    ["Lava Sage"] = "Мудрець лави",
    ["Lavawalker"] = "Лавоходець",
    ["Leeching Poisons"] = "Висмоктувальні отрути",
    ["Lethal Lasher"] = "Смертоносний бичувальник",
    ["Lifestealing"] = "Викрадення життя",
    ["Lifeweaver"] = "Ткач життя",
    ["Lightbringer"] = "Світлоносець",
    ["Lightwarden"] = "Вартовий світла",
    ["Long Reach"] = "Довга досяжність",
    ["Longbowman"] = "Стрілець із довгим луком",
    ["Lunatic"] = "Лунатик",
    ["Maelstrombringer"] = "Носій виру",
    ["Magical Armaments"] = "Магічне озброєння",
    ["Malevolent"] = "Зловмисний",
    ["Mangler"] = "Калічник",
    ["Master of the Elements"] = "Володар стихій",
    ["Mastermind"] = "Натхненник задумів",
    ["Melt"] = "Розплавлення",
    ["Mercy of the Claw"] = "Милість пазура",
    ["Mind Breaker"] = "Руйнівник розуму",
    ["Minor Mount Speed Increase"] = "Слабке збільшення швидкості їзди",
    ["Minor Speed Increase"] = "Слабке збільшення швидкості",
    ["Misdirection"] = "Перенаправлення",
    ["Misleader"] = "Обманщик",
    ["Night"] = "Ніч",
    ["Nullification"] = "Зведення нанівець",
    ["Nurturer"] = "Опікун",
    ["Nurturing Instinct"] = "Інстинкт турботи",
    ["Opportunist"] = "Ловець нагоди",
    ["Pain Siphon"] = "Висмоктування болю",
    ["Pain Spreader"] = "Поширювач болю",
    ["Paw and Claw"] = "Лапа та пазур",
    ["Peacekeeper"] = "Миротворець",
    ["Penitent"] = "Покутник",
    ["Perpetual Blaze"] = "Невгасний вогонь",
    ["Phantom"] = "Фантом",
    ["Pillar of Enmity"] = "Стовп ворожнечі",
    ["Plaguebringer"] = "Носій чуми",
    ["Poised Brawler"] = "Зібраний забіяка",
    ["Power Bargain"] = "Угода про силу",
    ["Power Corrupt"] = "Зіпсована сила",
    ["Precognition"] = "Передбачення",
    ["Predatory Swiftness"] = "Хижа стрімкість",
    ["Preyseeker"] = "Шукач здобичі",
    ["Prideful"] = "Гордовитий",
    ["Pristine Blocker"] = "Бездоганний блокувальник",
    ["Pyromaniac"] = "Піроман",
    ["Radiant Defender"] = "Сяйний захисник",
    ["Raging Flame"] = "Люте полум’я",
    ["Rapture"] = "Захват",
    ["Reckoner"] = "Вершитель відплати",
    ["Recuperate"] = "Відновлення сил",
    ["Refined Spells"] = "Витончені закляття",
    ["Resilient Earth"] = "Непохитна земля",
    ["Resonant"] = "Резонансний",
    ["Retaliator"] = "Месник",
    ["Retributor"] = "Каратель",
    ["Return to the Shadows"] = "Повернення в тіні",
    ["Reverberant"] = "Відлунний",
    ["Rip and Tear"] = "Рви та шматуй",
    ["Ritualist"] = "Ритуаліст",
    ["Rotbringer"] = "Носій гнилі",
    ["Run and Gun"] = "Біг і стрільба",
    ["Sanguinist"] = "Кривавий адепт",
    ["Savage"] = "Лютий дикун",
    ["Scoundrel"] = "Негідник",
    ["Sealbearer"] = "Носій печаток",
    ["Seed of Corruption"] = "Зерно скверни",
    ["Seismic Smasher"] = "Сейсмічний громила",
    ["Sentinel"] = "Вартовий",
    ["Serendipitous"] = "Осяяний удачею",
    ["Shadow Master"] = "Повелитель тіней",
    ["Shadow and Light"] = "Тінь і світло",
    ["Shadowmancer"] = "Тінемант",
    ["Sharpshooter"] = "Влучний стрілець",
    ["Sheath of Light"] = "Піхви Світла",
    ["Shield Master"] = "Майстер щита",
    ["Shieldbearer"] = "Щитоносець",
    ["Shiv Savant"] = "Майстер підступного удару",
    ["Shock-Absorber"] = "Поглинач ударів",
    ["Soul Leech"] = "Висмоктування душі",
    ["Soul Sacrifice"] = "Жертвування душею",
    ["Soul Warder"] = "Вартовий душ",
    ["Southpaw"] = "Лівша",
    ["Sovereign"] = "Суверен",
    ["Spellbider"] = "Очікувач заклять",
    ["Spellfrost Orb"] = "Сфера чарокриги",
    ["Spirit Font"] = "Джерело духу",
    ["Spirit Guide"] = "Провідник духів",
    ["Spirithealer"] = "Цілитель духу",
    ["Spiritual Bulwark"] = "Духовний бастіон",
    ["Spiritweaver"] = "Ткач духів",
    ["Starcaller"] = "Закликач зірок",
    ["Stormbreaker"] = "Руйнівник бурі",
    ["Stormtender"] = "Приборкувач бурі",
    ["Strategist"] = "Стратег",
    ["Swashbuckler"] = "Відчайдушний дуелянт",
    ["Swift Kick"] = "Стрімкий стусан",
    ["Swift Revenge"] = "Стрімка помста",
    ["Swipe (Cat)"] = "Розмах (кіт)",
    ["Temporal Echoes"] = "Часові відлуння",
    ["Temporal Longing"] = "Часова туга",
    ["Territorial"] = "Територіальний",
    ["Thornkeeper"] = "Хранитель шипів",
    ["Thrill Seeker"] = "Шукач гострих відчуттів",
    ["Thunderbringer"] = "Носій грому",
    ["Thunderstorm"] = "Гроза",
    ["Titan"] = "титан",
    ["Titan's Grip"] = "Хватка титана",
    ["Totemic Protector"] = "Тотемний захисник",
    ["Totemkeeper"] = "Хранитель тотемів",
    ["Toxicologist"] = "Токсиколог",
    ["Toxinologist"] = "Знавець токсинів",
    ["Tranquil"] = "Спокійний",
    ["Transfusionist"] = "Майстер переливання",
    ["Tribesman"] = "Одноплемінник",
    ["Trick Shooter"] = "Майстер хитрих пострілів",
    ["Tricks of the Trade"] = "Хитрощі ремесла",
    ["True Alpha"] = "Справжній ватажок",
    ["Twilight Walker"] = "Сутінковий мандрівник",
    ["Two-Handed Specialist"] = "Фахівець дворучної зброї",
    ["Umbral Blade"] = "Тіньовий клинок",
    ["Unholy Weapon"] = "Нечестива зброя",
    ["Unwavering Defiler"] = "Непохитний осквернитель",
    ["Vitalist"] = "Життєдавець",
    ["Voidborne"] = "Народжений порожнечею",
    ["Volcano"] = "Вулкан",
    ["War Veteran"] = "Ветеран війни",
    ["Wardshaper"] = "Творець захисних чарів",
    ["Waterwalker"] = "Водоходець",
    ["Weapon Chain - Immune Disarm"] = "Ланцюг для зброї — захист від роззброєння",
    ["Windwalker"] = "Вітроходець",
    ["Winter's Grasp"] = "Хватка зими",
    ["Wrath of the Forest"] = "Гнів лісу",
    ["Wrathful"] = "Гнівний",
    ["Zealot"] = "Ревнитель",
    Sharpened = "Загострення", Weighted = "Обтяження",
    Beastslaying = "Винищення звірів",
    ["Fishing Lure"] = "Рибальська приманка",
    Rockbiter = "Каменолом", Frostbrand = "Крижане тавро",
    Flametongue = "Язик полум'я", Windfury = "Буревій",
    ["Flametongue Totem"] = "Тотем вогняного язика",
    ["Windfury Totem"] = "Тотем люті вітру",
    Windwrath = "Гнів вітру", Feedback = "Відгомін",
    Firestone = "Камінь вогню", Spellstone = "Камінь чарів",
    ["Earthliving Weapon"] = "Зброя життя землі",
    ["Deadly Poison"] = "Смертельна отрута",
    ["Instant Poison"] = "Миттєва отрута",
    ["Crippling Poison"] = "Отрута каліцтва",
    ["Wound Poison"] = "Отрута ран",
    ["Mind Numbing Poison"] = "Отрута затуманення розуму",
    ["Mind-numbing Poison"] = "Отрута затуманення розуму",
    ["Mind-Numbing Poison"] = "Отрута затуманення розуму",
    ["Numbing Poison"] = "Знеболювальна отрута",
    ["Atrophic Poison"] = "Атрофічна отрута",
    ["Occult Poison"] = "Окультна отрута",
    ["Sebacious Poison"] = "Їдка отрута",
    ["Venomhide Poison"] = "Отрута отрутошкіра",
    ["Shadow Oil"] = "Тіньова олія", ["Frost Oil"] = "Крижана олія",
    ["Wizard Oil"] = "Чарівницьке мастило",
    ["Minor Wizard Oil"] = "Слабке чарівницьке мастило",
    ["Lesser Wizard Oil"] = "Мале чарівницьке мастило",
    ["Brilliant Wizard Oil"] = "Блискуче чарівницьке мастило",
    ["Minor Mana Oil"] = "Слабке мастило мани",
    ["Lesser Mana Oil"] = "Мале мастило мани",
    ["Brilliant Mana Oil"] = "Блискуче мастило мани",
    ["Blackfathom Mana Oil"] = "Олія мани Чорноводдя",
    ["Conductive Shield Coating"] = "Провідне покриття для щита",
    ["Enchanted Repellent"] = "Зачарований відлякувач",
    ["Magnificent Trollshine"] = "Величне тролесвітло",
    ["Omen of Clarity"] = "Знамення ясності",
    ["Wild Strikes"] = "Дикі удари",
    Accuracy = "Влучність", Precision = "Точність",
    Quickening = "Прискорення", Striking = "Удар",
    Sundered = "Розколювання", Cleaned = "Очищення",
    Flame = "Полум'я", ["Lesser Flame"] = "Мале полум'я",
    ["Greater Flame"] = "Велике полум'я",
    Frost = "Крига", ["Greater Frost"] = "Велика крига",
    Spark = "Іскра", Baleflame = "Зловісне полум'я",
    Balefrost = "Зловісна крига", Iceknife = "Крижаний ніж",
    Manablade = "Лезо мани",
    ["Speed Increase"] = "Збільшення швидкості",
}

local item_modification_stats = {
    Armor = "броні", Damage = "шкоди", HP = "здоров'я",
    ["Attack Power"] = "сили атаки", ["Spell Damage"] = "шкоди заклинань",
    ["Healing Power"] = "сили зцілення", ["All Resistances"] = "всіх опорів",
    ["Defense Skill"] = "навички захисту", Defense = "захисту",
    Critical = "критичного удару", ["Critical Strike"] = "критичного удару",
    Hit = "влучності", Dodge = "ухилення", Block = "блокування",
    Haste = "швидкості",
    Mana = "мани", Health = "здоров’я", ["All Stats"] = "всіх характеристик",
    ["to all attributes"] = "всіх характеристик",
    ["Healing Spells"] = "зцілення закляттями", Healing = "зцілення",
    ["Damage Spells"] = "шкоди закляттями",
    ["Healing and Spell Damage"] = "зцілення та шкоди закляттями",
    ["Spell Damage and Healing"] = "шкоди та зцілення закляттями",
    ["Damage and Healing Spells"] = "шкоди та зцілення закляттями",
    ["Critical Hit"] = "ймовірності критичного удару", Crit = "ймовірності критичного удару",
    ["Critical Strike Chance"] = "ймовірності критичного удару",
    ["Spell Critical Strike"] = "ймовірності критичного удару закляттями",
    ["Spell Hit"] = "влучності закляттями", ["Attack Speed"] = "швидкості атаки",
    ["Block Chance"] = "ймовірності блокування", Blocking = "ймовірності блокування",
    ["Block Value"] = "обсягу блокування", Stealth = "непомітності",
    Threat = "загрози", Thorns = "шкоди від шипів",
    Mining = "гірництва", Herbalism = "травництва", Skinning = "шкуродерства",
    Fishing = "рибальства", ["Mana Regen"] = "відновлення мани",
    ["Sword Skill"] = "навички мечів", ["Two-Handed Sword Skill"] = "навички дворучних мечів",
    ["Axe Skill"] = "навички сокир", ["Ase Skill"] = "навички сокир",
    ["Two-Handed Axe Skill"] = "навички дворучних сокир",
    ["Mace Skill"] = "навички булав", ["Two-Handed Mace Skill"] = "навички дворучних булав",
    ["Dagger Skill"] = "навички кинджалів", ["Gun Skill"] = "навички рушниць",
    ["Bow Skill"] = "навички луків", ["Beast Slaying"] = "сили атаки проти звірів",
    ["Elemental Slayer"] = "сили атаки проти елементалів",
}

local function modification_stat_name(stat)
    local name = item_stat_name(stat) or item_modification_stats[stat]
    if name then return name end
    local school = stat:match("^([A-Za-z]+) Resistance$")
    if school and item_resistance_names[school] then
        return "опору " .. item_resistance_names[school]
    end
    school = stat:match("^([A-Za-z]+) Spell Damage$")
    if school and item_resistance_names[school] then
        return "шкоди заклинань " .. item_resistance_names[school]
    end
    school = stat:match("^Weapon ([A-Za-z]+) Damage$")
    if school and item_resistance_names[school] then return "шкоди зброї від " .. item_resistance_names[school] end
    school = stat:match("^([A-Za-z]+) Damage$")
    if school and item_resistance_names[school] then return "шкоди від " .. item_resistance_names[school] end
    school = stat:match("^Resist ([A-Za-z]+)$")
    if school and item_resistance_names[school] then return "опору " .. item_resistance_names[school] end
    local kind, target = stat:match("^(.-) vs (.+)$")
    if target and item_attack_power_targets[target] then
        name = item_stat_names[kind] or item_modification_stats[kind]
        return name and (name .. " проти " .. item_attack_power_targets[target]) or nil
    end
end

local function modification_name(source)
    return item_modification_names[source]
        or addonTable.use("entries").lookup_name("spell", source)
        or addonTable.use("spell_client_db").get_name_by_english(source)
end

local function translate_modification_part(source)
    local translated = modification_name(source)
    if translated then return translated end
    local name, sign, amount, percent = source:match(
        "^([A-Za-z '%-]+) ([%+%-])([%d%.,%$A-Za-z]+)(%%?)$")
    if not name then
        sign, amount, percent, name = source:match(
            "^([%+%-])([%d%.,%$A-Za-z]+)(%%?) ([A-Za-z '%-]+)$")
    end
    if name and (amount:match("^[%d%.,]+$") or amount:match("^%$%d*[A-Za-z]%d*$")) then
        -- Numeric stat bonuses take precedence over identically named spells.
        -- For example, Armor is also a spell translated as «Обладунок».
        translated = modification_stat_name(name)
        if translated then return sign .. amount .. percent .. " до " .. translated end
        translated = modification_name(name)
        if translated then
            return translated .. " " .. sign .. amount .. percent
        end
    end
    local rank
    name, rank = source:match("^([A-Za-z '%-]+) (%d+)$")
    if not name then name, rank = source:match("^([A-Za-z '%-]+) ([IVX]+)$") end
    translated = name and modification_name(name)
    if translated then return translated .. " " .. rank end
    amount = source:match("^Scope %(%+(%d+) Damage%)$")
    if amount then return "Приціл (+" .. amount .. " до шкоди)" end
    amount = source:match("^Absorption %((%d+)%)$")
    if amount then return "Поглинання (" .. amount .. ")" end
    amount = source:match("^Poison %((%d+) Dmg%)$")
    if amount then return "Отрута (" .. amount .. " шкоди)" end
    amount = source:match("^Poison %(Instant (%d+)%)$")
    if amount then return "Отрута (миттєво " .. amount .. ")" end
    local resource, interval
    amount, resource, interval = source:match("^%+([%d%$A-Za-z]+) (health) every (%d+) sec%.$")
    if not amount then amount, resource, interval = source:match("^%+([%d%$A-Za-z]+) (mana) every (%d+) sec%.$") end
    if amount then return "+" .. amount .. " " .. (resource == "mana" and "мани" or "здоров’я") .. " кожні " .. interval .. " с." end
    amount, interval = source:match("^Mana Regen (%d+) per (%d+) sec%.$")
    if not amount then amount, interval = source:match("^%+?([%d%$A-Za-z]+) mana per (%d+) sec%.$") end
    if amount then return "Відновлення " .. amount .. " мани кожні " .. interval .. " с." end
    local effect, value = source:match("^Increases? (.-) %+([%d%.,]+)$")
    if effect then
        local stat = effect == "Healing" and "Healing Spells" or effect:gsub(" Effects$", " Spell Damage")
        translated = modification_stat_name(stat)
        return translated and ("+" .. value .. " до " .. translated) or nil
    end
    amount = source:match("^Block Level (%d+)$")
    if amount then return "Рівень блокування " .. amount end
    amount = source:match("^Counterweight %+(%d+)%% Attack Speed$")
    if amount then return "Противага: +" .. amount .. "% до швидкості атаки" end
    local metal, low, high = source:match("^([A-Za-z]+) Spike %((%d+)%-(%d+)%)$")
    local metals = { Iron = "Залізний", Mithril = "Мітриловий", Thorium = "Торієвий" }
    if metal and metals[metal] then return metals[metal] .. " шип (" .. low .. "–" .. high .. ")" end
    local chance, damage = source:match("^(%d+)%% On Get Hit: Shadow Bolt %((%d+) Damage%)$")
    if chance then return chance .. "% при отриманні удару: Стріла тіні (" .. damage .. " шкоди)" end
    local scope, bonus, stat = source:match("^(.- Scope) %(%+(%d+%%?) ([A-Za-z]+)%)$")
    if scope then
        local scope_name = addonTable.use("item_client_db").get_name_by_english(scope)
            or modification_name(scope)
        local stat_name = modification_stat_name(stat)
        if scope_name and stat_name then return scope_name .. " (+" .. bonus .. " до " .. stat_name .. ")" end
    end
    local codes, amounts = source:match("^([A-Z/]+) %+([%d/]+)$")
    if codes then
        local labels = { AC = "броні", FR = "опору вогню", HP = "здоров’я", MANA = "мани",
            STR = "сили", STA = "витривалості", AGI = "спритності", INT = "інтелекту", SPI = "духу" }
        local values, result = {}, {}
        for value in amounts:gmatch("%d+") do values[#values + 1] = value end
        for code in codes:gmatch("[^/]+") do
            if not labels[code] or not values[#result + 1] then return nil end
            result[#result + 1] = "+" .. values[#result + 1] .. " до " .. labels[code]
        end
        if #result == #values then return table.concat(result, " / ") end
    end
    amount = source:match("^MHTest(%d+)$")
    if amount then return "Тест основної руки " .. amount end
    amount = source:match("^REUSE Random %- (%d+) Spells All$")
    if amount then return "Повторне використання: " .. amount .. " випадкових заклять" end
end

local function translate_modification_duration(source)
    local remaining = source
    local result = {}
    -- Native duration only, including compound day/hour/minute/second text.
    -- Preserve displayed values; never calculate time from an effect's DB row.
    for _ = 1, 4 do
        local amount, unit, tail = remaining:match(
            "^([%d%.,]+)%s+([A-Za-z]+)(.*)$")
        local translated_unit = unit
            and tooltip.dynamic_value_words[unit:lower()]
        if not translated_unit then return nil end
        result[#result + 1] = amount .. " " .. translated_unit
        if tail == "" then return table.concat(result, " ") end
        remaining = tail:match("^,?%s+(.+)$")
        if not remaining then return nil end
    end
    return nil
end

function tooltip.translate_item_modification(source)
    if type(source) ~= "string" or source == "" then return nil end
    local color, body = source:match("^(|c%x%x%x%x%x%x%x%x)(.-)|r$")
    body = body or source
    local enchanted = body:match("^Enchanted: (.+)$") or body:match("^Enchant: (.+)$")
    body = enchanted or body
    local duration
    if body:sub(-1) == ")" then
        local name, native_duration = body:match("^(.+) %(([^()]*)%)$")
        duration = native_duration
            and translate_modification_duration(native_duration)
        if duration then body = name end
    end
    local translated = translate_modification_part(body)
    if not translated then
        if not body:find(" and ", 1, true)
            and not body:find(" / ", 1, true)
            and not body:find("/", 1, true)
            and not body:find(", ", 1, true)
            and not body:find(" & ", 1, true) then return nil end
        -- Bounded, all-or-nothing compound bonuses. Never drop an unknown
        -- component, reinterpret client tokens or manufacture numeric values.
        local parts = body:gsub("%s*/%s*", "\031"):gsub(" & ", "\031")
            :gsub(", ", "\031"):gsub("([%d%%]) and ", "%1\031")
            :gsub("(%$%w+%%?) and ", "%1\031")
        local result = {}
        local start = 1
        while #result < 4 do
            local boundary = parts:find("\031", start, true)
            local part = parts:sub(start, boundary and boundary - 1 or #parts)
            local value = translate_modification_part(part)
            if not value then return nil end
            result[#result + 1] = value
            if not boundary then
                translated = table.concat(result, " та ")
                break
            end
            start = boundary + 1
        end
        if not translated then return nil end
    end
    if enchanted then translated = "Зачарування: " .. translated end
    if duration then translated = translated .. " (" .. duration .. ")" end
    if color then translated = color .. translated .. "|r" end
    return translated
end

-- BAG_FILTER_* values used by ContainerFrameSettingsManager in build
-- 1.60.1.70058. Genitive forms fit BAG_FILTER_ASSIGNED_TO directly.
local bag_filter_names = {
    Equipment = "спорядження",
    Consumables = "витратних предметів",
    ["Profession Goods"] = "ремісничих товарів",
    Junk = "мотлоху",
    ["Quest Items"] = "предметів завдань",
    Reagents = "реагентів",
}

local function translate_bag_filter_list(source)
    local translated = {}
    for part in source:gmatch("[^,]+") do
        local name = part:match("^%s*(.-)%s*$")
        local value = bag_filter_names[name]
        if not value then return nil end
        translated[#translated + 1] = value
    end
    if #translated == 0 then return nil end
    return table.concat(translated, ", ")
end

local function translate_bag_assignment(filters)
    local color, body = filters:match("^(|c%x%x%x%x%x%x%x%x)(.-)|r$")
    if not color then
        color, body = filters:match("^(|cn[%w_]+:)(.-)|r$")
    end
    local translated = translate_bag_filter_list(body or filters)
    return translated and ("Призначено для: " .. (color or "")
        .. translated .. (color and "|r" or "")) or nil
end

-- Rendered food/drink effects vary by amount, stat and server bonuses.
-- Consume the entire effect; an unknown suffix must never be discarded.
local function translate_consumable_use(source)
    local body = source:match("^Use:%s*(.+)$")
    if not body then return nil end
    local cooldown = ""
    local core, amount, unit = body:match(
        "^(.-)%s*%(([%d%.,]+)%s+([%a]+)%s+[Cc]ooldown%)$")
    if not core then
        local singular, plural
        core, amount, singular, plural = body:match(
            "^(.-)%s*%(([%d%.,]+)%s+|4([^:;]+):([^;]+);%s+[Cc]ooldown%)$")
        if core then
            unit = tonumber((amount:gsub(",", "."))) == 1 and singular or plural
        end
    end
    if core then
        cooldown = tooltip.format.item_cooldown(amount, unit)
        if not cooldown then return nil end
        body = core
    end

    local restored, resource, duration, rest = body:match(
        "^Restores ([%d%.,]+) ([%a]+) over ([%d%.,]+) sec%.%s*(.*)$")
    local resource_name = resource == "health" and "здоров’я"
        or resource == "mana" and "мани"
    if not resource_name then return nil end
    local action, tail = rest:match("^Must remain seated while ([%a]+)%.%s*(.*)$")
    local action_name = action == "eating" and "їжі"
        or action == "drinking" and "пиття"
    if not action_name then return nil end
    local result = "Використання: відновлює " .. restored .. " " .. resource_name
        .. " протягом " .. duration .. " с. Під час " .. action_name
        .. " потрібно сидіти."

    if tail:match("^If you spend at least ") then
        local wait, wait_unit, eating, bonus, stats, minutes, remaining = tail:match(
            "^If you spend at least ([%d%.,]+) ([%a]+) ([%a]+),? you will become well fed and gain ([%d%.,]+) (.-) for ([%d%.,]+) min%.%s*(.*)$")
        local movement_zone
        if not wait then
            wait, wait_unit, eating, bonus, movement_zone, minutes, remaining = tail:match(
                "^If you spend at least ([%d%.,]+) ([%a]+) ([%a]+),? you will become well fed and gain ([%d%.,]+)%% movement speed while in (.-) for ([%d%.,]+) min%.%s*(.*)$")
        end
        if not wait or (wait_unit ~= "sec" and wait_unit ~= "seconds"
            and wait_unit ~= "second") or (eating ~= "eating" and eating ~= "drinking") then
            return nil
        end
        result = result .. " Якщо " .. (eating == "eating" and "їсти" or "пити")
            .. " щонайменше " .. wait .. " с, ви насититеся й отримаєте "
        if movement_zone then
            local zone = addonTable.zone and addonTable.zone[movement_zone]
            if type(zone) ~= "string" then return nil end
            result = result .. "збільшення швидкості руху на " .. bonus
                .. "% у зоні «" .. zone .. "» на " .. minutes .. " хв."
        else
            local translated_stats = {}
            for stat in (stats .. " and "):gmatch("(.-) and ") do
                local name = item_stat_name(stat)
                    or (stat == "Healing Power" and "сили зцілення")
                if not name then return nil end
                translated_stats[#translated_stats + 1] = name
            end
            if #translated_stats == 0 then return nil end
            result = result .. bonus .. " од. " .. table.concat(translated_stats, " та ")
                .. " на " .. minutes .. " хв."
        end
        tail = remaining
    end
    if tail ~= "" then
        local experience = tail:match(
            "^Additionally, experience gained from kills is increased by ([%d%.,]+)%%%.$")
        if not experience then return nil end
        result = result .. " Крім того, досвід за вбивства збільшується на "
            .. experience .. "%."
    end
    return result .. cooldown
end

-- Resolve the full product name before removing English recipe articles.
-- Only known modifiers and complete suffixes are accepted: extra flavor text
-- must be translated, never silently removed from the learn instruction.
local recipe_actions = {
    cook = "готувати", craft = "виготовляти", make = "виготовляти", sew = "шити",
}
local recipe_suffixes = {
    [""] = "",
    ["Don't ask, you don't want to know."] = " Не питайте — краще вам не знати.",
}

local function translate_recipe_use(action, body)
    local verb = recipe_actions[action]
    if not verb then return nil end
    local name, suffix = body:match("^(.*)%.%s*(Don't ask, you don't want to know%.)$")
    if not name then name, suffix = body:match("^(.*)%.$"), "" end
    if not name or recipe_suffixes[suffix] == nil then return nil end
    local function lookup(value)
        return addonTable.use("item_client_db").get_name_by_english(value)
            or addonTable.use("entries").lookup_name("item", value)
    end
    local translated = lookup(name)
    local delicious = false
    if not translated then
        name = name:gsub("^an ", ""):gsub("^a ", "")
        translated = lookup(name)
        if not translated and action == "cook" then
            local dish = name:match("^delicious (.+)$")
            if dish then translated, delicious = lookup(dish), true end
        end
    end
    if not translated then return nil end
    return "Використання: навчає " .. verb
        .. (delicious and " смачну страву «" or " «") .. translated .. "»."
        .. recipe_suffixes[suffix]
end

-- CONTAINER_SLOTS (%d Slot %s) and current ItemSubClass labels in
-- build 1.60.1.70205, classes 1 (containers) and 11 (quivers).
local container_names = {
    Bag = "Сумка",
    Quiver = "Сагайдак",
    ["Ammo Pouch"] = "Сумка для набоїв",
    ["Soul Bag"] = "Сумка душ",
    ["Herb Bag"] = "Сумка для трав",
    ["Enchanting Bag"] = "Сумка для зачарування",
    ["Engineering Bag"] = "Інженерна сумка",
    ["Mining Bag"] = "Сумка для гірництва",
    ["Leatherworking Bag"] = "Сумка для шкірництва",
    ["Tackle Box"] = "Скринька для рибальського приладдя",
    ["Cooking Bag"] = "Кулінарна сумка",
    ["Reagent Bag"] = "Сумка для реагентів",
    ["Trinket Bag"] = "Сумка для аксесуарів",
}

tooltip.item_line_patterns = {
    { "^([%+%-]?[%d%.,]+)%% Chance to Parry$", function (value)
        return value .. "% до ймовірності парирування"
    end },
    { "^DURA (%d+)$", function (amount) return "МІЦН " .. amount end },
    { "^(%d+) Ranks:$", function (amount)
        local n = tonumber(amount)
        local form = n % 10 == 1 and n % 100 ~= 11 and "ранг"
            or n % 10 >= 2 and n % 10 <= 4 and (n % 100 < 12 or n % 100 > 14)
                and "ранги" or "рангів"
        return amount .. " " .. form .. ":"
    end },
    { "^(%d+) [Cc]harges?$", function (amount)
        local n = tonumber(amount)
        local form = n % 10 == 1 and n % 100 ~= 11 and "заряд"
            or n % 10 >= 2 and n % 10 <= 4 and (n % 100 < 12 or n % 100 > 14)
                and "заряди" or "зарядів"
        return amount .. " " .. form
    end },
    { "^Duration: (.+)$", function (duration)
        local value = translate_modification_duration(duration)
        return value and ("Тривалість: " .. value) or nil
    end },
    { "^Socket Bonus: (.+)$", function (bonus)
        local value = tooltip.translate_item_modification(bonus)
        return value and ("Бонус гнізд: " .. value) or nil
    end },
    { "^Equip: ([%+%-])([%d%.,]+) ([A-Za-z ]+)%.$",
        function (sign, amount, stat)
            local name = item_stat_name(stat)
            return name and (tooltip.item_effect_prefix.equip .. " "
                .. sign .. amount .. " до " .. name .. ".") or nil
        end },
    -- GlobalStrings:BIND_TRADE_TIME_REMAINING in 1.60.1.70170;
    -- %s contains one or more rendered INT_*_DURATION components.
    { "^You may trade this item with players that were also eligible to loot this item for the next (.+) %(including time offline%)%.$",
        function (remaining)
            local known = true
            remaining = remaining:gsub("([A-Za-z]+)", function (word)
                local translated = tooltip.dynamic_value_words[word:lower()]
                if not translated then known = false end
                return translated or word
            end)
            if not known then return nil end
            return "Протягом наступних " .. remaining
                .. " цей предмет можна передати гравцям, які також мали право на нього"
                .. " (час поза грою також враховується)."
        end },
    { "^Requires (.-)%s*%(%s*Rank%s+(%d+)%s*%)$", function (names, rank)
        local translated = {}
        for name in names:gmatch("[^/]+") do
            name = name:match("^%s*(.-)%s*$")
            local value = tooltip.pvp_rank_names[name]
            if not value then return nil end
            translated[#translated + 1] = value
        end
        if #translated == 0 then return nil end
        return "Необхідно: " .. table.concat(translated, " / ")
            .. " (ранг " .. rank .. ")"
    end },
    { "^Equip: Improves your chance to get a critical strike by ([%d%.,]+)%%%.$",
        function (value)
            return "Екіпірування: збільшує ймовірність критичного удару на " .. value .. "%."
        end },
    -- Random enchantments can supply this effect without an ItemEffect row.
    { "^Equip: Increases your chance to [Dd]odge an attack by ([%d%.,]+)%%%.$",
        function (value)
            return tooltip.item_effect_prefix.equip
                .. " Збільшує шанс ухилитися від атаки на " .. value .. "%."
        end },
    { "^([%+%-]?[%d%.,]+)%% Critical Strike Chance$", function (value)
        return value .. "% до ймовірності критичного удару"
    end },
    { "^([%+%-]?%d+) Armor$", function (value)
        return value .. " броні"
    end },
    { "^(%d+) Block$", function (value)
        return value .. " блокування"
    end },
    { "^([%d%.,]+) %- ([%d%.,]+) Damage$", function (minimum, maximum)
        return minimum .. "–" .. maximum .. " шкоди"
    end },
    { "^Speed ([%d%.,]+)$", function (value)
        return "Швидкість " .. value
    end },
    { "^%(([%d%.,]+) damage per second%)$", function (value)
        return "(" .. value .. " шкоди за секунду)"
    end },
    { "^([%+%-]?[%d%.,]+) damage per second$", function (value)
        return value .. " шкоди за секунду"
    end },
    { "^Adds ([%d%.,]+) damage per second$", function (value)
        return "Додає " .. value .. " шкоди за секунду"
    end },
    { "^Adds ([%d%.,]+) ([A-Za-z]+) damage per second$",
        function (value, school)
            local name = item_resistance_names[school]
            return name and ("Додає " .. value .. " шкоди від "
                .. name .. " за секунду") or nil
        end },
    { "^Durability (%d+) / (%d+)$", function (current, maximum)
        return "Міцність " .. current .. " / " .. maximum
    end },
    { "^Requires Level (%d+)$", function (level)
        return "Необхідний рівень " .. level
    end },
    { "^Item Level (%d+)$", function (level)
        return "Рівень предмета " .. level
    end },
    { "^(%d+) Slot (.+)$", function (slots, kind)
        local name = container_names[kind]
        return name and (name .. " на " .. slots .. " комірок") or nil
    end },
    { "^Assigned to: (.+)$", translate_bag_assignment },
    { "^<Made by (.+)>$", function (name)
        return "<Виготовлено: " .. name .. ">"
    end },
    { "^Sell Price: (.+)$", function (price)
        return "Ціна продажу: " .. price
    end },
    { "^Cooldown remaining: (.+)$", function (remaining)
        remaining = remaining:gsub("([A-Za-z]+)", function (word)
            return tooltip.dynamic_value_words[word:lower()] or word
        end)
        return "Залишилося до відновлення: " .. remaining
    end },
    { "^([%+%-])(%d+) ([A-Za-z ]+)$",
        function (sign, amount, stat)
            local name = item_stat_name(stat)
            return name and (sign .. amount .. " до " .. name) or nil
        end },
    { "^[Aa]rmor ([%+%-][%d,.]+)$", function (amount)
        return "Броня " .. amount
    end },
    -- TOOLTIP_ITEM_STAT_RANGE_FORMAT; accept only known stat labels.
    { "^([%+%-])([%d,.]+)%-([%d,.]+) (.+)$",
        function (sign, minimum, maximum, stat)
            local name = item_stat_name(stat)
            return name and (sign .. minimum .. "–" .. maximum .. " до " .. name) or nil
        end },
    { "^Equip: Increases damage and healing done by magical spells and effects by up to (%d+)%.$",
        function (amount)
            return "Екіпірування: збільшує шкоду та зцілення від магічних заклять і ефектів на "
                .. amount .. "."
        end },
    { "^Equip: Increases damage done by ([A-Za-z]+) spells and effects by up to (%d+)%.$",
        function (school, amount)
            local name = item_resistance_names[school]
            return name and ("Екіпірування: збільшує шкоду від заклять та ефектів "
                .. name .. " на " .. amount .. ".") or nil
        end },
    { "^Equip: Decreases damage done by ([A-Za-z]+) spells and effects by up to (%d+)%.$",
        function (school, amount)
            local name = item_resistance_names[school]
            return name and ("Екіпірування: зменшує шкоду від заклять та ефектів "
                .. name .. " на " .. amount .. ".") or nil
        end },
    { "^Equip: Increases healing done by up to (%d+) and damage done by up to (%d+) for all magical spells and effects%.$",
        function (healing, damage)
            return "Екіпірування: збільшує зцілення від усіх магічних заклять та ефектів на "
                .. healing .. ", а шкоду — на " .. damage .. "."
        end },
    { "^Use: Teaches you how to ([a-z]+) (.+)$", translate_recipe_use },
    { "^%+(%d+) ([A-Za-z]+) Resistance$",
        function (amount, school)
            local name = item_resistance_names[school]
            return name and ("+" .. amount .. " до опору " .. name) or nil
        end },
}

function tooltip.translate_spell_requirements(source, translate_names)
    local label, body = source:match("^(%a+):(.*)$")
    local labels = { Tools = "Інструменти:", Reagents = "Реагенти:" }
    if not labels[label] then return nil end
    return labels[label] .. translate_names(body)
end

-- Exact GlobalStrings formats from 1.60.1.70170. Ukrainian wording is resolved
-- from the existing UI catalogs; rendered numbers are never dictionary keys.
local item_client_formats = {
    { "EQUIPMENT_SETS", "Equipment Sets: |cFFFFFFFF%s|r" },
    { "ITEM_CLASSES_ALLOWED", "Classes: %s" },
    { "ITEM_COOLDOWN_TIME_MIN", "Cooldown remaining: %d min" },
    { "ITEM_LEVEL", "Item Level %d" },
    { "ITEM_MIN_SKILL", "Requires %s (%d)" },
    { "ITEM_MOD_MANA", "%c%s Mana" },
    { "ITEM_MOD_HEALTH", "%c%s Health" },
    { "ITEM_MOD_AGILITY", "%c%s Agility" },
    { "ITEM_MOD_STRENGTH", "%c%s Strength" },
    { "ITEM_MOD_SPIRIT", "%c%s Spirit" },
    { "ITEM_MOD_STAMINA", "%c%s Stamina" },
    { "ITEM_PROPOSED_ENCHANT", "Will receive %s." },
    { "ITEM_REQ_SKILL", "Requires %s" },
    { "ITEM_RESIST_ALL", "%c%d to All Resistances" },
    { "ITEM_RESIST_SINGLE", "%c%d %s Resistance" },
    { "ITEM_SPELL_CHARGES", "%d |4Charge:Charges;" },
    { "ITEM_UNIQUE_MULTIPLE", "Unique (%d)" },
    { "ITEM_LEVEL_AND_MIN", "Level %d (min %d)" },
    { "ITEM_CREATED_BY", "|cff00ff00<Made by %s>|r" },
    { "ITEM_DURATION_MIN", "Duration: %d min" },
    { "ITEM_DURATION_SEC", "Duration: %d sec" },
    { "ITEM_RACES_ALLOWED", "Races: %s" },
    { "ITEM_SPELL_EFFECT", "Effect: %s" },
    { "BIND_KEY_TO_COMMAND", "Press Key to Bind to Command -> %s" },
    { "ITEM_SUFFIX_TEMPLATE", "%s %s" },
    { "ITEM_MIN_LEVEL", "Requires Level %d" },
    { "ITEM_WRAPPED_BY", "|cff00ff00<Gift from %s>|r" },
    { "BIND_ZONE_DISPLAY", "You are bound in %s." },
    { "ITEM_MOD_INTELLECT", "%c%s Intellect" },
    { "ITEM_WRITTEN_BY", "Written by %s" },
    { "ITEM_COOLDOWN_TIME_SEC", "Cooldown remaining: %d sec" },
    { "ITEM_ENCHANT_TIME_LEFT_MIN", "%s (%d min)" },
    { "DURABILITY_TEMPLATE", "Durability %d / %d" },
    { "ITEM_ENCHANT_TIME_LEFT_HOURS", "%s (%d |4hour:hours;)" },
    { "ITEM_ENCHANT_TIME_LEFT_DAYS", "%s (%d |4day:days;)" },
    { "ITEM_COOLDOWN_TIME_HOURS", "Cooldown remaining: %d |4hour:hours;" },
    { "ITEM_COOLDOWN_TIME_DAYS", "Cooldown remaining: %d |4day:days;" },
    { "ITEM_DURATION_HOURS", "Duration: %d |4hour:hrs;" },
    { "ITEM_DURATION_DAYS", "Duration: %d |4day:days;" },
    { "ITEM_SET_BONUS", "Set: %s" },
    { "ITEM_ENCHANT_TIME_LEFT_SEC", "%s (%d sec)" },
    { "ITEM_SET_NAME", "%s (%d/%d)" },
    { "DURABILITYDAMAGE_DEATH", "Your equipped items suffer a %d%% durability loss." },
    { "ITEM_REQ_REPUTATION", "Requires %s - %s" },
    { "ITEM_SET_BONUS_GRAY", "(%d) Set: %s" },
    { "ITEM_MOD_DEFENSE_SKILL_RATING", "Increases defense skill by %s." },
    { "ITEM_MOD_DODGE_RATING", "Increases your dodge by %s." },
    { "ITEM_MOD_PARRY_RATING", "Increases your parry by %s." },
    { "ITEM_MOD_BLOCK_RATING", "Increases your shield block by %s." },
    { "ITEM_MOD_HIT_MELEE_RATING", "Improves melee hit by %s." },
    { "ITEM_MOD_HIT_RANGED_RATING", "Improves ranged hit by %s." },
    { "ITEM_MOD_HIT_SPELL_RATING", "Improves spell hit by %s." },
    { "ITEM_MOD_CRIT_MELEE_RATING", "Improves melee critical strike by %s." },
    { "ITEM_MOD_CRIT_RANGED_RATING", "Improves ranged critical strike by %s." },
    { "ITEM_MOD_CRIT_SPELL_RATING", "Improves spell critical strike by %s." },
    { "ITEM_MOD_HIT_TAKEN_MELEE_RATING", "Improves melee hit avoidance by %s." },
    { "ITEM_MOD_HIT_TAKEN_RANGED_RATING", "Improves ranged hit avoidance by %s." },
    { "ITEM_MOD_HIT_TAKEN_SPELL_RATING", "Improves spell hit avoidance by %s." },
    { "ITEM_MOD_CRIT_TAKEN_MELEE_RATING", "Improves melee critical avoidance by %s." },
    { "ITEM_MOD_CRIT_TAKEN_RANGED_RATING", "Improves ranged critical avoidance by %s." },
    { "ITEM_MOD_CRIT_TAKEN_SPELL_RATING", "Improves spell critical avoidance by %s." },
    { "ITEM_MOD_HIT_RATING", "Increases your hit by %s." },
    { "ITEM_MOD_CRIT_RATING", "Increases your critical strike by %s." },
    { "ITEM_MOD_HIT_TAKEN_RATING", "Improves hit avoidance by %s." },
    { "ITEM_MOD_CRIT_TAKEN_RATING", "Improves critical avoidance by %s." },
    { "ITEM_MOD_RESILIENCE_RATING", "Increases your PvP resilience by %s." },
    { "ITEM_MOD_HASTE_RATING", "Increases your haste by %s." },
    { "ITEM_SOCKET_BONUS", "Socket Bonus: %s" },
    { "ITEM_DISENCHANT_MIN_SKILL", "Disenchanting requires %s (%d)" },
    { "ITEM_MOD_EXPERTISE_RATING", "Increases your expertise by %s." },
    { "ITEM_REQ_ARENA_RATING", "Requires personal arena rating of %d" },
    { "ITEM_COOLDOWN_TOTAL_DAYS", "(%d |4Day:Days; Cooldown)" },
    { "ITEM_COOLDOWN_TOTAL_HOURS", "(%d |4Hour:Hours; Cooldown)" },
    { "ITEM_COOLDOWN_TOTAL_MIN", "(%d Min Cooldown)" },
    { "ITEM_COOLDOWN_TOTAL_SEC", "(%d Sec Cooldown)" },
    { "ITEM_COOLDOWN_TIME", "Cooldown remaining: %s" },
    { "ITEM_COOLDOWN_TOTAL", "(%s Cooldown)" },
    { "ITEM_QUANTITY_TEMPLATE", "%1$d %2$s" },
    { "ITEM_LIMIT_CATEGORY_MULTIPLE", "Unique-Equipped: %s (%d)" },
    { "ITEM_LIMIT_CATEGORY", "Unique: %s (%d)" },
    { "ITEM_MOD_SPELL_HEALING_DONE", "Increases healing done by magical spells and effects by up to %s." },
    { "ITEM_MOD_SPELL_DAMAGE_DONE", "Increases damage done by magical spells and effects by up to %s." },
    { "ITEM_MOD_ATTACK_POWER", "Increases attack power by %s." },
    { "ITEM_MOD_RANGED_ATTACK_POWER", "Increases ranged attack power by %s." },
    { "ITEM_MOD_MANA_REGENERATION", "Restores %s mana per 5 sec." },
    { "ITEM_MOD_FERAL_ATTACK_POWER", "Increases attack power by %s in Cat, Bear, Dire Bear, and Moonkin forms only." },
    { "ITEM_LEVEL_RANGE", "Requires level %d to %d" },
    { "ITEM_MOD_ARMOR_PENETRATION_RATING", "Increases your armor piercing by %s." },
    { "ITEM_MOD_SPELL_POWER", "Increases spell power by %s." },
    { "ITEM_LEVEL_RANGE_CURRENT", "Requires level %d to %d (%d)" },
    { "SOCKET_ITEM_MIN_SKILL", "Socket Requires %s (%d)" },
    { "SOCKET_ITEM_REQ_SKILL", "Socket Requires %s" },
    { "SOCKET_ITEM_REQ_LEVEL", "Socket Requires Level %d" },
    { "REFUND_TIME_REMAINING", "You may sell this item to a vendor within %s (including time offline) for a full refund." },
    { "ITEM_MOD_HEALTH_REGENERATION", "Restores %s health per 5 sec." },
    { "ITEM_MOD_SPELL_PENETRATION", "Increases spell piercing by %s." },
    { "ITEM_MOD_BLOCK_VALUE", "Increases the block value of your shield by %s." },
    { "BIND_TRADE_TIME_REMAINING", "You may trade this item with players that were also eligible to loot this item for the next %s (including time offline)." },
    { "ITEM_REQ_ARENA_RATING_3V3", "Requires personal arena rating of %d|nin the 3v3 bracket." },
    { "ITEM_REQ_ARENA_RATING_5V5", "Requires personal arena rating of %d|nin 5v5 brackets" },
    { "ITEM_SLOTS_IGNORED", "%d |4slot:slots; ignored" },
    { "ITEM_MOD_HEALTH_REGEN", "Restores %s health per 5 sec." },
    { "ITEM_MISSING", "%s missing" },
    { "ITEM_MOD_MASTERY_RATING", "Increases your mastery by %s." },
    { "ITEM_REQ_PURCHASE_GUILD_LEVEL", "Requires guild level %d" },
    { "ITEM_REQ_PURCHASE_ACHIEVEMENT", "Requires achievement: %s" },
    { "ITEM_MOD_MASTERY_RATING_SPELL", "(%s)" },
    { "ITEM_MOD_MASTERY_RATING_TWO_SPELLS", "(%s/%s)" },
    { "ITEM_REQ_ARENA_RATING_3V3_BG", "Requires battleground rating of %d or|npersonal arena rating of %d|nin the 3v3  bracket." },
    { "ITEM_REQ_ARENA_RATING_BG", "Requires battleground rating of %d or|npersonal arena rating of %d" },
    { "ITEM_REQ_AMOUNT_EARNED", "Requires earning a total of %1$d\\n%2$s for the season." },
    { "ITEM_MOD_PVP_POWER", "Increases your PvP power by %s." },
    { "ITEM_LEVEL_ALT", "Item Level %d (%d)" },
    { "ITEM_PET_KNOWN", "Collected (%d/%d)" },
    { "ITEM_UPGRADE_TOOLTIP_FORMAT", "Upgrade Level: %d/%d" },
    { "ITEM_CHARGEUP_TOTAL", "(Requires %s)" },
    { "ITEM_CHARGEUP_TOTAL_DAYS", "(Requires %d |4Day:Days;)" },
    { "ITEM_CHARGEUP_TOTAL_HOURS", "(Requires %d |4Hour:Hours;)" },
    { "ITEM_CHARGEUP_TOTAL_MIN", "(Requires %d Min)" },
    { "ITEM_CHARGEUP_TOTAL_SEC", "(Requires %d Sec)" },
    { "ITEM_UPGRADE_BONUS_FORMAT", "(+%d) " },
    { "ITEM_MOD_EXTRA_ARMOR", "Increases your armor by %s." },
    { "ITEM_DELTA_DUAL_WIELD_COMPARISON_OFFHAND_DESCRIPTION", "(With |c%s%s|r equipped in your off-hand)" },
    { "ITEM_DELTA_DUAL_WIELD_COMPARISON_MAINHAND_DESCRIPTION", "(With |c%s%s|r equipped in your main-hand)" },
    { "ITEM_COMPARISON_SWAP_ITEM_OFFHAND_DESCRIPTION", "Press %s to cycle through your off-hand items." },
    { "ITEM_COMPARISON_SWAP_ITEM_MAINHAND_DESCRIPTION", "Press %s to cycle through your main-hand items." },
    { "ITEM_REQ_SPECIALIZATION", "Requires: %s" },
    { "ITEM_SPELL_MAX_USABLE_LEVEL", " (Requires level %d or below)" },
    { "DURABILITY_LCD", "DURA %d" },
    { "ITEM_COMPARISON_RELIC_BONUS_RANKS", "%d |4Rank:Ranks;:" },
    { "ITEM_LEVEL_PLUS", "Item Level %d+" },
    { "ITEM_CREATE_LOOT_SPEC_ITEM", "Use: Create a soulbound item appropriate for your loot specialization (%s)." },
    { "ITEM_CORRUPTION_BONUS_STAT", "+%d Corruption" },
    { "ITEM_UPGRADE_FRAME_CURRENT_UPGRADE_FORMAT", "Upgrade Level: %s/%s" },
    { "ITEM_UPGRADE_BONUS_STAT_FORMAT", "|cff20ff20%1$d (+%2$d)|r %3$s" },
    { "ITEM_UPGRADE_STAT_FORMAT", "%1$d %2$s" },
    { "ITEM_UPGRADE_BONUS_DAMAGE_TEMPLATE", "|cff20ff20%1$s - %2$s|r Damage" },
    { "ITEM_UPGRADE_DROPDOWN_LEVEL_FORMAT", "Level %d/%d" },
    { "ITEM_UPGRADE_ITEM_LEVEL_BONUS_STAT_FORMAT", "Item Level |cff20ff20%1$d (+%2$d)|r" },
    { "ITEM_UPGRADE_ITEM_LEVEL_STAT_FORMAT", "Item Level %d" },
    { "ITEM_UPGRADE_INACTIVE_BONUS_STAT_FORMAT", "|cff7f7f7f%1$d (+%2$d) %3$s|r" },
    { "ITEM_UPGRADE_INACTIVE_STAT_FORMAT", "|cff7f7f7f%1$d %2$s|r" },
    { "ITEM_UPGRADE_PVP_ITEM_LEVEL_STAT_FORMAT", "PvP Item Level %d" },
    { "ITEM_UPGRADE_PVP_ITEM_LEVEL_BONUS_STAT_FORMAT", "PvP Item Level |cff20ff20%1$d (+%2$d)|r" },
    { "ITEM_UPGRADE_BONUS_FORMAT_COLORIZED", "|cff20ff20%s (+%d)|r" },
    { "ITEM_UPGRADE_TOOLTIP_FORMAT_STRING", "Upgrade Level: %s %d/%d" },
    { "ITEM_UPGRADE_DROPDOWN_LEVEL_FORMAT_STRING", "%s %d/%d" },
    { "ITEM_UPGRADE_FRAME_CURRENT_UPGRADE_FORMAT_STRING", "Upgrade Level: %s %s/%s" },
    { "ITEM_UPGRADE_PROGRESS_LEVEL_FORMAT", "Level %d/%d  %d |cnDISABLED_FONT_COLOR:(%d-%d)|r" },
    { "ITEM_UPGRADE_PROGRESS_LEVEL_FORMAT_STRING", "%s %d/%d  %d |cnDISABLED_FONT_COLOR:(%d-%d)|r" },
    { "ITEM_UPGRADE_PROGRESS_ITEM_LEVEL_FORMAT", "%d |cnDISABLED_FONT_COLOR:(%d-%d)|r" },
    { "ITEM_UPGRADE_ERROR_NOT_ENOUGH_CURRENCY", "Not enough %s." },
    { "ITEM_UPGRADE_ERROR_NOT_ENOUGH_CURRENCY_TWO", "Not enough %s and %s." },
    { "ITEM_LEVEL_UPGRADE_MAX", "Item Level %d" },
    { "ITEM_UPGRADE_DISCOUNT_TOOLTIP_CURRENT_CHARACTER", "This upgrade costs fewer %s because you have already acquired an item with higher item level (%d) in this slot." },
    { "ITEM_UPGRADE_DISCOUNT_TOOLTIP_OTHER_CHARACTER", "This upgrade costs fewer %s because a character on your Account has already acquired an item with higher item level (%d) in this slot." },
    { "ITEM_UPGRADE_DISCOUNT_TOOLTIP_TWO_SLOT_CURRENT_CHARACTER", "This upgrade costs fewer %s because you have already acquired two %s with higher item level (%d)." },
    { "ITEM_UPGRADE_DISCOUNT_TOOLTIP_TWO_SLOT_OTHER_CHARACTER", "This upgrade costs fewer %s because a character on your Account has already acquired two %s with higher item level (%d)." },
    { "ITEM_UPGRADE_DISCOUNT_TOOLTIP_PARTIAL_TWO_HAND_CURRENT_CHARACTER", "This upgrade costs fewer %s because you have already acquired a weapon set with higher item level (%d)." },
    { "ITEM_UPGRADE_DISCOUNT_TOOLTIP_PARTIAL_TWO_HAND_OTHER_CHARACTER", "This upgrade costs fewer %s because a character on your Account has already acquired a weapon set with higher item level (%d)." },
    { "ITEM_UPGRADE_DISCOUNT_TOOLTIP_TITLE", "%s Discount" },
    { "ITEM_UPGRADE_FRAGMENTS_TOTAL", "Fragments Earned: |c%s%s/%s|r" },
    { "ITEM_MOD_PHYSICAL_DAMAGE_DONE", "Increases physical damage done by up to %s." },
    { "ITEM_MOD_HOLY_DAMAGE_DONE", "Increases holy damage done by up to %s." },
    { "ITEM_MOD_FIRE_DAMAGE_DONE", "Increases fire damage done by up to %s." },
    { "ITEM_MOD_NATURE_DAMAGE_DONE", "Increases nature damage done by up to %s." },
    { "ITEM_MOD_FROST_DAMAGE_DONE", "Increases frost damage done by up to %s." },
    { "ITEM_MOD_SHADOW_DAMAGE_DONE", "Increases shadow damage done by up to %s." },
    { "ITEM_MOD_ARCANE_DAMAGE_DONE", "Increases arcane damage done by up to %s." },
    { "ITEM_MOD_TWOHANDED_AXES", "Increases two-handed axes skill by %s." },
    { "ITEM_MOD_TWOHANDED_MACES", "Increases two-handed maces skill by %s." },
    { "ITEM_MOD_TWOHANDED_SWORDS", "Increases two-handed swords skill by %s." },
    { "ITEM_MOD_AXES", "Increases axes skill by %s." },
    { "ITEM_MOD_BOWS", "Increases bows skill by %s." },
    { "ITEM_MOD_CROSSBOWS", "Increases crossbows skill by %s." },
    { "ITEM_MOD_DAGGERS", "Increases daggers skill by %s." },
    { "ITEM_MOD_DUAL_WIELD", "Increases dual wield skill by %s." },
    { "ITEM_MOD_FIST_WEAPONS", "Increases fist weapons skill by %s." },
    { "ITEM_MOD_GUNS", "Increases guns skill by %s." },
    { "ITEM_MOD_MACES", "Increases maces skill by %s." },
    { "ITEM_MOD_POLEARMS", "Increases polearms skill by %s." },
    { "ITEM_MOD_STAVES", "Increases staves skill by %s." },
    { "ITEM_MOD_SWORDS", "Increases swords skill by %s." },
    { "ITEM_MOD_THROWN", "Increases thrown skill by %s." },
    { "ITEM_MOD_WANDS", "Increases wands skill by %s." },
    { "ITEM_MOD_ALCHEMY", "Increases alchemy skill by %s." },
    { "ITEM_MOD_BLACKSMITHING", "Increases blacksmithing skill by %s." },
    { "ITEM_MOD_ENCHANTING", "Increases enchanting skill by %s." },
    { "ITEM_MOD_ENGINEERING", "Increases engineering skill by %s." },
    { "ITEM_MOD_JEWELCRAFTING", "Increases jewelcrafting skill by %s." },
    { "ITEM_MOD_LEATHERWORKING", "Increases leatherworking skill by %s." },
    { "ITEM_MOD_HERBALISM", "Increases herbalism skill by %s." },
    { "ITEM_MOD_MINING", "Increases mining skill by %s." },
    { "ITEM_MOD_SKINNING", "Increases skinning skill by %s." },
    { "ITEM_MOD_COOKING", "Increases cooking skill by %s." },
    { "ITEM_MOD_FIRST_AID", "Increases first aid skill by %s." },
    { "ITEM_MOD_FISHING", "Increases fishing skill by %s." },
    { "ITEM_MOD_TAILORING", "Increases tailoring skill by %s." },
    { "ITEM_MOD_FIRE_PENETRATION", "Increases fire piercing by %s." },
    { "ITEM_MOD_NATURE_PENETRATION", "Increases nature piercing by %s." },
    { "ITEM_MOD_FROST_PENETRATION", "Increases frost piercing by %s." },
    { "ITEM_MOD_SHADOW_PENETRATION", "Increases shadow piercing by %s." },
    { "ITEM_MOD_ARCANE_PENETRATION", "Increases arcane piercing by %s." },
    { "ITEM_MOD_SPELL_RESISTANCE_ALL_SCHOOLS", "Increases spell resistance by %s." },
    -- Numeric item-stat descriptions, including decreases, from 70170.
    { "TOOLTIP_ITEM_STAT_SPELL_HEALING_INCREASE", "Equip: Increases healing done by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SPELL_HEALING_DECREASE", "Equip: Decreases healing done by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SPELL_POWER_INCREASE", "Equip: Increases damage and healing done by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SPELL_POWER_DECREASE", "Equip: Decreases damage and healing done by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SPELL_DAMAGE_INCREASE", "Equip: Increases damage done by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SPELL_DAMAGE_DECREASE", "Equip: Decreases damage done by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_HOLY_DAMAGE_INCREASE", "Equip: Increases damage done by Holy spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_HOLY_DAMAGE_DECREASE", "Equip: Decreases damage done by Holy spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_FIRE_DAMAGE_INCREASE", "Equip: Increases damage done by Fire spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_FIRE_DAMAGE_DECREASE", "Equip: Decreases damage done by Fire spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_NATURE_DAMAGE_INCREASE", "Equip: Increases damage done by Nature spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_NATURE_DAMAGE_DECREASE", "Equip: Decreases damage done by Nature spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_FROST_DAMAGE_INCREASE", "Equip: Increases damage done by Frost spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_FROST_DAMAGE_DECREASE", "Equip: Decreases damage done by Frost spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_ARCANE_DAMAGE_INCREASE", "Equip: Increases damage done by Arcane spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_ARCANE_DAMAGE_DECREASE", "Equip: Decreases damage done by Arcane spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SHADOW_DAMAGE_INCREASE", "Equip: Increases damage done by Shadow spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SHADOW_DAMAGE_DECREASE", "Equip: Decreases damage done by Shadow spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_WEAPON_DAMAGE_INCREASE", "Equip: +%1$d Weapon Damage." },
    { "TOOLTIP_ITEM_STAT_HIT_PERCENT_INCREASE", "Equip: Improves your chance to hit by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_HIT_PERCENT_DECREASE", "Equip: Decreases your chance to hit by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_CRIT_PERCENT_INCREASE", "Equip: Improves your chance to get a critical strike by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_CRIT_PERCENT_DECREASE", "Equip: Decreases your chance to get a critical strike by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_MANA_REGEN_INCREASE", "Equip: Restores %1$d Mana per 5 sec." },
    { "TOOLTIP_ITEM_STAT_MANA_REGEN_DECREASE", "Equip: Reduces Mana Regen by %1$d Mana per 5 sec." },
    { "TOOLTIP_ITEM_STAT_HEALTH_REGEN_INCREASE", "Equip: Restores %1$d Health per 5 sec." },
    { "TOOLTIP_ITEM_STAT_HEALTH_REGEN_DECREASE", "Equip: Reduces Health Regen by %1$d Health per 5 sec." },
    { "TOOLTIP_ITEM_STAT_DEFENSE_INCREASE", "Equip: Increased Defense +%1$d." },
    { "TOOLTIP_ITEM_STAT_DEFENSE_DECREASE", "Equip: Decreased Defense -%1$d." },
    { "TOOLTIP_ITEM_STAT_WEAPON_DAMAGE_DECREASE", "Equip: -%1$d Weapon Damage." },
    { "TOOLTIP_ITEM_STAT_BLOCK_VALUE_INCREASE", "Equip: Increases the Block Value of your shield by %1$d." },
    { "TOOLTIP_ITEM_STAT_BLOCK_VALUE_DECREASE", "Equip: Decreases the Block Value of your shield by %1$d." },
    { "TOOLTIP_ITEM_STAT_BLOCK_CHANCE_INCREASE", "Equip: Increases your chance to Block attacks with a shield by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_BLOCK_CHANCE_DECREASE", "Equip: Decreases your chance to Block attacks with a shield by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_SPELL_PENETRATION_INCREASE", "Equip: Your spells pierce %1$d Magical Resistance." },
    { "TOOLTIP_ITEM_STAT_SPELL_PENETRATION_DECREASE", "Equip: Your spells pierce %1$d less Magical Resistance." },
    { "TOOLTIP_ITEM_STAT_FIRE_PENETRATION_INCREASE", "Equip: Your spells pierce %1$d Fire Resistance." },
    { "TOOLTIP_ITEM_STAT_FIRE_PENETRATION_DECREASE", "Equip: Your spells pierce %1$d less Fire Resistance." },
    { "TOOLTIP_ITEM_STAT_NATURE_PENETRATION_INCREASE", "Equip: Your spells pierce %1$d Nature Resistance." },
    { "TOOLTIP_ITEM_STAT_NATURE_PENETRATION_DECREASE", "Equip: Your spells pierce %1$d less Nature Resistance." },
    { "TOOLTIP_ITEM_STAT_FROST_PENETRATION_INCREASE", "Equip: Your spells pierce %1$d Frost Resistance." },
    { "TOOLTIP_ITEM_STAT_FROST_PENETRATION_DECREASE", "Equip: Your spells pierce %1$d less Frost Resistance." },
    { "TOOLTIP_ITEM_STAT_ARCANE_PENETRATION_INCREASE", "Equip: Your spells pierce %1$d Arcane Resistance." },
    { "TOOLTIP_ITEM_STAT_ARCANE_PENETRATION_DECREASE", "Equip: Your spells pierce %1$d less Arcane Resistance." },
    { "TOOLTIP_ITEM_STAT_SHADOW_PENETRATION_INCREASE", "Equip: Your spells pierce %1$d Shadow Resistance." },
    { "TOOLTIP_ITEM_STAT_SHADOW_PENETRATION_DECREASE", "Equip: Your spells pierce %1$d less Shadow Resistance." },
    { "TOOLTIP_ITEM_STAT_ARMOR_PENETRATION_INCREASE", "Equip: Your attacks pierce up to %1$d Armor." },
    { "TOOLTIP_ITEM_STAT_ARMOR_PENETRATION_DECREASE", "Equip: Your attacks pierce up to %1$d less Armor." },
    { "TOOLTIP_ITEM_STAT_ATTACK_POWER_INCREASE", "Equip: +%1$d Attack Power." },
    { "TOOLTIP_ITEM_STAT_ATTACK_POWER_DECREASE", "Equip: -%1$d Attack Power." },
    { "TOOLTIP_ITEM_STAT_RANGED_ATTACK_POWER_INCREASE", "Equip: +%1$d Ranged Attack Power." },
    { "TOOLTIP_ITEM_STAT_RANGED_ATTACK_POWER_DECREASE", "Equip: -%1$d Ranged Attack Power." },
    { "TOOLTIP_ITEM_STAT_EXPERTISE_PCT_INCREASE", "Equip: Reduces chance to be Dodged or Parried by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_EXPERTISE_PCT_DECREASE", "Equip: Increases chance to be Dodged or Parried by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_HASTE_PCT_INCREASE", "Equip: Increases your attack speed and casting speed by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_HASTE_PCT_DECREASE", "Equip: Decreases your attack speed and casting speed by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_ARMOR_INCREASE", "+%1$d Armor" },
    { "TOOLTIP_ITEM_STAT_ARMOR_DECREASE", "-%1$d Armor" },
    { "TOOLTIP_ITEM_STAT_DODGE_PCT_INCREASE", "Equip: Increases your chance to Dodge an attack by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_DODGE_PCT_DECREASE", "Equip: Decreases your chance to Dodge an attack by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_PARRY_PCT_INCREASE", "Equip: Increases your chance to Parry an attack by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_PARRY_PCT_DECREASE", "Equip: Decreases your chance to Parry an attack by %1$.1f%%." },
    { "TOOLTIP_ITEM_STAT_SKILL_SWORDS_INCREASE", "Equip: Increased Swords +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_SWORDS_DECREASE", "Equip: Decreased Swords -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_MACES_INCREASE", "Equip: Increased Maces +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_MACES_DECREASE", "Equip: Decreased Maces -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_AXES_INCREASE", "Equip: Increased Axes +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_AXES_DECREASE", "Equip: Decreased Axes -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_FIST_WEAPONS_INCREASE", "Equip: Increased Fist Weapons +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_FIST_WEAPONS_DECREASE", "Equip: Decreased Fist Weapons -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_DAGGERS_INCREASE", "Equip: Increased Daggers +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_DAGGERS_DECREASE", "Equip: Decreased Daggers -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_STAVES_INCREASE", "Equip: Increased Staves +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_STAVES_DECREASE", "Equip: Decreased Staves -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_TWO-HANDED_SWORDS_INCREASE", "Equip: Increased Two-Handed Swords +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_TWO-HANDED_SWORDS_DECREASE", "Equip: Decreased Two-Handed Swords -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_TWO-HANDED_MACES_INCREASE", "Equip: Increased Two-Handed Maces +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_TWO-HANDED_MACES_DECREASE", "Equip: Decreased Two-Handed Maces -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_TWO-HANDED_AXES_INCREASE", "Equip: Increased Two-Handed Axes +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_TWO-HANDED_AXES_DECREASE", "Equip: Decreased Two-Handed Axes -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_POLEARMS_INCREASE", "Equip: Increased Polearms +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_POLEARMS_DECREASE", "Equip: Decreased Polearms -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_BOWS_INCREASE", "Equip: Increased Bows +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_BOWS_DECREASE", "Equip: Decreased Bows -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_CROSSBOWS_INCREASE", "Equip: Increased Crossbows +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_CROSSBOWS_DECREASE", "Equip: Decreased Crossbows -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_GUNS_INCREASE", "Equip: Increased Guns +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_GUNS_DECREASE", "Equip: Decreased Guns -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_WANDS_INCREASE", "Equip: Increased Wands +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_WANDS_DECREASE", "Equip: Decreased Wands -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_THROWN_WEAPONS_INCREASE", "Equip: Increased Thrown Weapons +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_THROWN_WEAPONS_DECREASE", "Equip: Decreased Thrown Weapons -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_ALCHEMY_INCREASE", "Equip: Increased Alchemy +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_ALCHEMY_DECREASE", "Equip: Decreased Alchemy -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_DUAL_WIELDING_INCREASE", "Equip: Increased Dual Wielding +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_DUAL_WIELDING_DECREASE", "Equip: Decreased Dual Wielding -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_JEWELCRAFTING_INCREASE", "Equip: Increased Jewelcrafting +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_JEWELCRAFTING_DECREASE", "Equip: Decreased Jewelcrafting -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_BLACKSMITHING_INCREASE", "Equip: Increased Blacksmithing +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_BLACKSMITHING_DECREASE", "Equip: Decreased Blacksmithing -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_ENCHANTING_INCREASE", "Equip: Increased Enchanting +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_ENCHANTING_DECREASE", "Equip: Decreased Enchanting -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_ENGINEERING_INCREASE", "Equip: Increased Engineering +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_ENGINEERING_DECREASE", "Equip: Decreased Engineering -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_LEATHERWORKING_INCREASE", "Equip: Increased Leatherworking +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_LEATHERWORKING_DECREASE", "Equip: Decreased Leatherworking -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_HERBALISM_INCREASE", "Equip: Increased Herbalism +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_HERBALISM_DECREASE", "Equip: Decreased Herbalism -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_MINING_INCREASE", "Equip: Increased Mining +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_MINING_DECREASE", "Equip: Decreased Mining -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_SKINNING_INCREASE", "Equip: Increased Skinning +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_SKINNING_DECREASE", "Equip: Decreased Skinning -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_COOKING_INCREASE", "Equip: Increased Cooking +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_COOKING_DECREASE", "Equip: Decreased Cooking -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_FIRST_AID_INCREASE", "Equip: Increased First Aid +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_FIRST_AID_DECREASE", "Equip: Decreased First Aid -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE", "Equip: Increased Fishing +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_FISHING_DECREASE", "Equip: Decreased Fishing -%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_TAILORING_INCREASE", "Equip: Increased Tailoring +%1$d." },
    { "TOOLTIP_ITEM_STAT_SKILL_TAILORING_DECREASE", "Equip: Decreased Tailoring -%1$d." },
    { "TOOLTIP_ITEM_STAT_SPELL_RESISTANCE_ALL_SCHOOLS_INCREASE", "+%1$d to All Resistances" },
    { "TOOLTIP_ITEM_STAT_SPELL_RESISTANCE_ALL_SCHOOLS_DECREASE", "-%1$d to All Resistances" },
    { "TOOLTIP_ITEM_STAT_AP_VS_HUMANOID_INCREASE", "Equip: +%1$d Attack Power against Humanoids." },
    { "TOOLTIP_ITEM_STAT_AP_VS_HUMANOID_DECREASE", "Equip: -%1$d Attack Power against Humanoids." },
    { "TOOLTIP_ITEM_STAT_AP_VS_ELEMENTAL_INCREASE", "Equip: +%1$d Attack Power against Elementals." },
    { "TOOLTIP_ITEM_STAT_AP_VS_ELEMENTAL_DECREASE", "Equip: -%1$d Attack Power against Elementals." },
    { "TOOLTIP_ITEM_STAT_AP_VS_DEMON_INCREASE", "Equip: +%1$d Attack Power against Demons." },
    { "TOOLTIP_ITEM_STAT_AP_VS_DEMON_DECREASE", "Equip: -%1$d Attack Power against Demons." },
    { "TOOLTIP_ITEM_STAT_AP_VS_UNDEAD_INCREASE", "Equip: +%1$d Attack Power against Undead." },
    { "TOOLTIP_ITEM_STAT_AP_VS_UNDEAD_DECREASE", "Equip: -%1$d Attack Power against Undead." },
    { "TOOLTIP_ITEM_STAT_AP_VS_DRAGONKIN_INCREASE", "Equip: +%1$d Attack Power against Dragonkin." },
    { "TOOLTIP_ITEM_STAT_AP_VS_DRAGONKIN_DECREASE", "Equip: -%1$d Attack Power against Dragonkin." },
    { "TOOLTIP_ITEM_STAT_AP_VS_GIANT_INCREASE", "Equip: +%1$d Attack Power against Giants." },
    { "TOOLTIP_ITEM_STAT_AP_VS_GIANT_DECREASE", "Equip: -%1$d Attack Power against Giants." },
    { "TOOLTIP_ITEM_STAT_AP_VS_BEAST_INCREASE", "Equip: +%1$d Attack Power against Beasts." },
    { "TOOLTIP_ITEM_STAT_AP_VS_BEAST_DECREASE", "Equip: -%1$d Attack Power against Beasts." },
    { "TOOLTIP_ITEM_STAT_AP_VS_MECHANICAL_INCREASE", "Equip: +%1$d Attack Power against Mechanical units." },
    { "TOOLTIP_ITEM_STAT_AP_VS_MECHANICAL_DECREASE", "Equip: -%1$d Attack Power against Mechanical units." },
    { "TOOLTIP_ITEM_STAT_SD_VS_HUMANOID_INCREASE", "Equip: Increases damage done to Humanoids by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_HUMANOID_DECREASE", "Equip: Decreases damage done to Humanoids by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_ELEMENTAL_INCREASE", "Equip: Increases damage done to Elementals by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_ELEMENTAL_DECREASE", "Equip: Decreases damage done to Elementals by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_DEMON_INCREASE", "Equip: Increases damage done to Demons by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_DEMON_DECREASE", "Equip: Decreases damage done to Demons by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_UNDEAD_INCREASE", "Equip: Increases damage done to Undead by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_UNDEAD_DECREASE", "Equip: Decreases damage done to Undead by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_DRAGONKIN_INCREASE", "Equip: Increases damage done to Dragonkin by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_DRAGONKIN_DECREASE", "Equip: Decreases damage done to Dragonkin by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_GIANT_DECREASE", "Equip: Decreases damage done to Giants by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_GIANT_INCREASE", "Equip: Increases damage done to Giants by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_BEAST_INCREASE", "Equip: Increases damage done to Beasts by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_BEAST_DECREASE", "Equip: Decreases damage done to Beasts by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_MECHANICAL_INCREASE", "Equip: Increases damage done to Mechanical units by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SD_VS_MECHANICAL_DECREASE", "Equip: Decreases damage done to Mechanical units by magical spells and effects by up to %1$d." },
    { "TOOLTIP_ITEM_STAT_SPELL_HEALING_INCREASE_DAMAGE_INCREASE", "Equip: Increases healing done by up to %1$d and damage done by up to %2$d for all magical spells and effects." },
    { "TOOLTIP_ITEM_STAT_SPELL_HEALING_INCREASE_DAMAGE_DECREASE", "Equip: Increases healing done by up to %1$d and decreases damage done by up to %2$d for all magical spells and effects." },
    { "TOOLTIP_ITEM_STAT_SPELL_HEALING_DECREASE_DAMAGE_INCREASE", "Equip: Decreases healing done by up to %1$d and increases damage done by up to %2$d for all magical spells and effects." },
    { "TOOLTIP_ITEM_STAT_SPELL_HEALING_DECREASE_DAMAGE_DECREASE", "Equip: Decreases healing done by up to %1$d and damage done by up to %2$d for all magical spells and effects." },
}

local item_format_cache, item_format_cache_count = {}, 0
local function translate_format_capture(value, kind, limit_category)
    if kind ~= "s" then return value end
    local clean = value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local strings = addonTable.use("strings")
    local name = limit_category and tooltip.item_limit_category_names[clean]
        or tooltip.translate_item_modification(clean)
        or addonTable.use("item_client_db").get_name_by_english(clean)
        or addonTable.use("faction_client_db").get_name(clean)
        or strings.find_ui_translation(clean)
    if not name then
        if clean:find(",", 1, true) then
            local names, complete = {}, true
            for part in clean:gmatch("[^,]+") do
                local label = part:match("^%s*(.-)%s*$")
                local translated = strings.find_ui_translation(label)
                if not translated then complete = false; break end
                names[#names + 1] = translated
            end
            if complete and #names > 0 then name = table.concat(names, ", ") end
        end
        local known = true
        local duration = clean:gsub("([A-Za-z]+)", function (word)
            local unit = tooltip.dynamic_value_words[word:lower()]
            if not unit then known = false end
            return unit or word
        end)
        if not name and known and duration ~= clean then name = duration end
    end
    return name and tooltip.restore_item_markup(value, name) or value
end

local function translate_limit_category_capture(value, kind)
    return translate_format_capture(value, kind, true)
end

local function item_format_matches(renderer, format, source)
    if renderer.matches_format(format[2], source) then return true end
    if format[1] ~= "EQUIPMENT_SETS" then return false end
    local plain = format[2]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    return renderer.matches_format(plain, source)
end

local function translate_client_item_format(source)
    local cached = item_format_cache[source]
    if cached ~= nil then return cached ~= false and cached or nil end
    local strings = addonTable.use("strings")
    local renderer = addonTable.use("spell_template_renderer")
    local translated
    for _, format in ipairs(item_client_formats) do
        -- All-placeholder formats have no semantic identity. Item names,
        -- set names and stat arguments have dedicated domain handlers.
        -- Reject unrelated formats before traversing UI context dictionaries.
        if format[1] ~= "ITEM_SUFFIX_TEMPLATE" and format[1] ~= "ITEM_SET_NAME"
            and format[1] ~= "ITEM_QUANTITY_TEMPLATE" and format[1] ~= "ITEM_CLASSES_ALLOWED"
            and item_format_matches(renderer, format, source) then
            local ukrainian = strings.find_ui_translation(format[2])
            if ukrainian then
                local preserve = format[1] == "ITEM_CREATED_BY"
                    or format[1] == "ITEM_WRAPPED_BY" or format[1] == "ITEM_WRITTEN_BY"
                    or format[1] == "EQUIPMENT_SETS"
                local translate_capture = (format[1] == "ITEM_LIMIT_CATEGORY"
                    or format[1] == "ITEM_LIMIT_CATEGORY_MULTIPLE")
                    and translate_limit_category_capture or translate_format_capture
                local candidate = renderer.render_format(format[2], ukrainian, source,
                    not preserve and translate_capture or nil)
                if not candidate and format[1] == "EQUIPMENT_SETS" then
                    -- Only the label is localized; saved set names and their
                    -- markup remain intact even when the client omits color.
                    local plain_english = format[2]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                    local plain_ukrainian = ukrainian:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                    candidate = renderer.render_format(plain_english, plain_ukrainian, source)
                end
                if candidate and candidate ~= source then translated = candidate; break end
            end
        end
    end
    if item_format_cache_count >= 512 then item_format_cache, item_format_cache_count = {}, 0 end
    item_format_cache[source] = translated or false
    item_format_cache_count = item_format_cache_count + 1
    return translated
end

local function translate_plain_item_line(source)
    if type(source) ~= "string" or source == "" then return nil end
    local translated = translate_consumable_use(source)
        or tooltip.item_line_exact[source]
        or tooltip.item_name_descriptions[source]
        or tooltip.comparison_item_labels[source]
    if translated then return translated end
    local reference = tonumber(source:match("^%$@spelldesc(%d+)$"))
    if reference then return addonTable.use("spell_client_db").get_description(reference) end
    translated = tooltip.translate_item_modification(source)
    if translated then return translated end
    local spell_db = addonTable.use("spell_client_db")
    local renderer = addonTable.use("spell_template_renderer")
    -- Engineering enchantments refer to descriptions instead of short names.
    for _, id in ipairs({ 1225951, 1225982, 1226001 }) do
        local english, ukrainian = spell_db.get_english_description(id), spell_db.get_description(id)
        if english and ukrainian then
            translated = renderer.render(id, "spell", english, ukrainian, source)
            if translated then return translated end
        end
    end
    for _, rule in ipairs(tooltip.item_line_patterns) do
        local captures = { source:match(rule[1]) }
        if #captures > 0 then
            translated = rule[2](unpack(captures))
            if translated then return translated end
        end
    end
    return translate_client_item_format(source)
end

function tooltip.restore_item_markup(source, translated)
    if type(source) ~= "string" or type(translated) ~= "string" then return translated end
    local color, body, reset = source:match("^(|c%x%x%x%x%x%x%x%x)(.-)(|r)$")
    if color and not body:find("|r", 1, true) then
        if translated:sub(1, #color) == color then return translated end
        return color .. translated .. reset
    end
    for prefix, payload, suffix in source:gmatch("(|c%x%x%x%x%x%x%x%x)(.-)(|r)") do
        local token = payload
        if token == "" or not translated:find(token, 1, true) then
            token = tooltip.pvp_rank_names[payload]
                or tooltip.item_line_exact[payload]
                or tooltip.comparison_item_labels[payload]
                or payload:match("([%+%-]?%d[%d%.,]*%%?)")
        end
        if token and token ~= "" and not translated:find(prefix .. token .. suffix, 1, true) then
            local first, last = translated:find(token, 1, true)
            if first then
                translated = translated:sub(1, first - 1) .. prefix .. token .. suffix
                    .. translated:sub(last + 1)
            end
        end
    end
    return translated
end

function tooltip.translate_item_line(source)
    if type(source) ~= "string" or source == "" then return nil end
    local translated = translate_plain_item_line(source)
    if not translated then
        local clean = source:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        if clean ~= source then translated = translate_plain_item_line(clean) end
    end
    return tooltip.restore_item_markup(source, translated)
end

tooltip.talent_description_overrides = {
    [12298] = {
        pattern = "^Increases your chance to Block attacks with your shield by ([%d,.]+)%% and grants you a ([%d,.]+)%% chance to generate ([%d,.]+) Rage when you Block%.$",
        replace = function (block, chance, rage)
            return "Збільшує ймовірність блокування атак щитом на " .. block
                .. "% і дає " .. chance .. "% ймовірності отримати " .. rage
                .. " од. люті під час блокування."
        end,
    },
    [12321] = {
        pattern = "^Increases the radius of your Battle Shout and Demoralizing Shout abilities by ([%d,.]+)%%%.$",
        replace = function (radius)
            return "Збільшує радіус дії «Бойового кличу» та «Деморалізуючого кличу» на "
                .. radius .. "%."
        end,
    },
}

function tooltip.points_form(amount)
    local last_two, last = amount % 100, amount % 10
    if last_two < 11 or last_two > 14 then
        if last == 1 then return "очко" end
        if last >= 2 and last <= 4 then return "очки" end
    end
    return "очок"
end

function tooltip.legacy_reward_description(source)
    local body, claim = source:match("^(.-)|n|n(.*)$")
    local translated = tooltip.legacy_reward_descriptions[body or source]
    if not claim then return translated end
    local color, text, reset = claim:match("^(|[cC]%x%x%x%x%x%x%x%x)(.-)(|[rR])$")
    text = text or claim
    if text ~= tooltip.legacy_reward_claim_source then return nil end
    -- Translate the shared claim instruction even for a new reward body.
    return (translated or body) .. "|n|n" .. (color or "")
        .. tooltip.legacy_reward_claim .. (reset or "")
end

addonTable.forever_tooltip_ui = tooltip

