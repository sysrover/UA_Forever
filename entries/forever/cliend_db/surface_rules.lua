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
        system_headers = {
            ["Steamwheedle Lost and Found"] = {
                sender_id = 248753,
                subjects = { ["Lost Item"] = "Втрачений предмет" },
            },
        },
        letter_bodies = {
            -- Observed server-generated recovery mail.
            ["You seem to have lost something during your recent adventures and we are contractually obligated to return it to you.\r\n\r\nRegards,\r\nRix Xizzix; Steamwheedle Lost and Found\r\n\r\nP.S. This letter will self-destruct. Step away from the mailbox."] =
                "Схоже, ви дещо загубили під час недавніх пригод. За умовами договору ми зобов’язані повернути вам загублене.\r\n\r\nЗ повагою,\r\nРікс Ксіззікс, Бюро знахідок Паровиманювання\r\n\r\nP.S. Цей лист самознищиться. Відійдіть від поштової скриньки.",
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
            -- MailTemplate 84, 85, 88, 89, 90, 92, 95, 96, 97, 124, 125, 126, 127, 128, 129, 130, 168.
            ["Thank you for visiting me, $N. It makes me happy to know we are not forgotten."] =
                "Дякую за візит, $N. Мене тішить, що про нас пам’ятають.",
            -- MailTemplate 86, 91, 121, 132, 137, 138, 139, 140, 141, 142, 153, 154, 155, 156, 157, 160.
            ["This small token will give no answers, but perhaps it will be of some amusement to you."] =
                "Цей невеличкий дарунок не дасть відповідей, зате, можливо, трохи тебе розважить.",
            -- MailTemplate 87.
            ["Hello there again.  I'm Gubber Blump.\r\n\r\nI hope you are doing real well.  I hope you are still fishing too.  I love fishing.  The Blump family is known for fishing.  Here is a bauble, so that you can fish a little better.  I love using them when I fish.  Good luck, and thank you again for helping me catch them groupers from before.\r\n\r\nKeep on fishing!\r\n\r\nGubber Blump"] =
                "Знову привіт! Це Ґабба Бламп.\r\n\r\nСподіваюся, у тебе все гаразд і ти досі рибалиш. Я обожнюю риболовлю. Родина Блампів нею й славиться. Ось тобі блешня, щоб краще клювало. Сам люблю такими користуватися. Успіхів і ще раз дякую за допомогу в ловлі тих морських окунів!\r\n\r\nНе полишай риболовлі!\r\n\r\nҐабба Бламп",
            -- MailTemplate 93.
            ["Esteemed $N,$B$BI went through the stack of texts you brought me and I decoded the attached articles for you.  I carefully selected only those items which I thought would be of use.  It was quite problematic to get to a mailbox without being seen, but months of hiding in the desert have turned me into quite a sneak!$B$BI hope you enjoy these.$B$B-Ortell"] =
                "Вітаю, $N!\r\n\r\nЯ переглянув стос текстів, які я від тебе отримав, і розшифрував статті, що додаю до листа. Ретельно відібрав лише те, що може стати тобі в пригоді. Дістатися поштової скриньки непоміченим було непросто, але за місяці переховування в пустелі я навчився добре скрадатися!\r\n\r\nСподіваюся, тобі сподобається.\r\n\r\n— Ортелл",
            -- MailTemplate 94.
            ["Greetings, $N!$B$BI'm getting pretty good at sneaking into Cenarion Hold to use their mailbox.  Again, I've attached some items that might be of interest.  Hope something in there is of use to you!$B$B-Ortell"] =
                "Вітаю, $N!\r\n\r\nЯ вже добре навчився прокрадатися до Кенарійської цитаделі, щоб скористатися їхньою поштовою скринькою. Знову додаю кілька речей, які можуть тебе зацікавити. Може, щось із цього стане в пригоді!\r\n\r\n— Ортелл",
            -- MailTemplate 99, 100.
            ["Thank you for renewing your membership with the Mechanical Engineering Guild, Associated!  We are delighted to have you as an active member.  Please accept this gift as a token of our appreciation for the wonderful contributions you continue to make to the world of gnome engineering."] =
                "Дякуємо, що поновили членство в Асоціації гільдії механічної інженерії! Ми раді, що ви й далі берете активну участь у нашій роботі. Прийміть цей подарунок на знак вдячності за ваш вагомий внесок у розвиток інженерії гномів.",
            -- MailTemplate 101.
            ["My friend - though my arm is weary from the battle we continue to wage in the Plaguelands, it is always strong enough to pen this missive to a hero such as you.  It pleases me to know the aid you rendered us continues to yield benefits, ones we try to enact upon on a daily basis.\r\n\r\nShould you find yourself in the Western Plaguelands soon, please stop by the Bulwark.  Your seasoned hand would be most welcomed in a cauldron run!\r\n\r\nYours in the Darkness:\r\nHigh Executor Derrington"] =
                "Друже! Хоч моя рука й стомилася від битви, яку ми досі ведемо в Зачумлених землях, у ній іще стане сили написати листа такому героєві, як ти. Мене тішить, що твоя допомога й далі дає плоди, якими ми користуємося щодня.\r\n\r\nЯкщо незабаром опинишся в Західних Зачумлених землях, зазирни на Вал. Твій досвід дуже знадобиться нам у вилазці до котлів Скари!\r\n\r\nТвій у темряві,\r\nВерховний каратель Деррінґтон",
            -- MailTemplate 102, 118.
            ["Ho Ho Hello, $N!  I hope you have a fantastic Feast of Winter Veil!$B$BYou were so nice in helping me out with my sweet tooth, that I wanted to send you a little something extra.  It's a sampler of delicious Smokywood Pastures treats.  If you haven't gotten any yet, be sure to do so before the season ends!$B$BSeasons Greetings...$BGreatfather Winter"] =
                "Хо-хо, вітаю, $N! Бажаю тобі чудового свята Зимової Покрови!\r\n\r\nДякую за допомогу з солодощами. За це надсилаю тобі дещо додатково. Ось добірка смачних гостинців із Пасовищ Димного Лісу. Якщо ще не довелося скуштувати, неодмінно спробуй, доки свята не скінчилися!\r\n\r\nЗі святами!\r\nДідусь Зима",
            -- MailTemplate 103, 104.
            ["Thank you for renewing your membership with the Goblin Experimental Engineering Korporation!  We are delighted to have you as an active member.  Please accept this gift as a token of our appreciation for the wonderful contributions you continue to make to the world of goblin engineering."] =
                "Дякуємо, що поновили членство в Корпорації експериментальної інженерії гоблінів! Ми раді, що ви й далі берете активну участь у нашій роботі. Прийміть цей подарунок на знак вдячності за ваш вагомий внесок у розвиток інженерії гоблінів.",
            -- MailTemplate 106.
            ["Those rabbits came back!  NO!  Oh, don't bother coming back..."] =
                "Ті кролі повернулися! НІ! Ой, та можеш уже не повертатися…",
            -- MailTemplate 108.
            ["Ho ho hello again, $N!$B$BThough I and the good folks of Smokywood Pastures have been quite busy this season, I just wanted to send you something special along to you.  You'll be happy to know what we unfroze Sacks out in the Alterac Mountains; he sends his best.$B$BIn freeing Sacks, we managed to develop a novelty device that I think you might enjoy.  You will need a snowball to power it, but I think you'll enjoy it quite a bit!$B$BGreat-father Winter"] =
                "Хо-хо, знову вітаю, $N!\r\n\r\nХоч у мене й у добрих людей із Пасовищ Димного Лісу цієї пори повно роботи, я вирішив надіслати тобі дещо особливе. Тобі буде приємно дізнатися, що ми розморозили Сакса в Альтерацьких горах. Він передає вітання.\r\n\r\nЗвільняючи Секса, ми змайстрували цікаву забавку. Щоб вона запрацювала, потрібна сніжка. Думаю, вона тобі сподобається!\r\n\r\nДідусь Зима",
            -- MailTemplate 109.
            ["Greetings, my friend!  I hope all is well with you.$B$BI thought I would take this time to thank you once again for aiding us in our struggle against Hakkar.  I look forward to seeing you soon as we rise to the challenge of defeating the Blood God.  Your absence here is sorely felt!$B$BI've enclosed an Honor Token as a small means of thanking you for what you have done for us.  Together we may finally destroy Hakkar once and for all!$B$BMay Zanza always bless you!$BVinchaxa, Servitor of Zanza"] =
                "Вітаю, друже! Сподіваюся, у тебе все гаразд.\r\n\r\nХочу ще раз подякувати за допомогу в нашій боротьбі з Гаккаром. Сподіваюся скоро побачити тебе, коли ми станемо до бою, щоб здолати Бога Крові. Нам тут дуже тебе бракує!\r\n\r\nДо листа додаю жетон честі на знак вдячності за всю твою допомогу. Разом ми нарешті зможемо знищити Гаккара раз і назавжди!\r\n\r\nХай Занза завжди тебе благословляє!\r\nВінчакса, слуга Занзи",
            -- MailTemplate 110.
            ["Esteemed $N,$B$BThe information you brought to my attention earlier has turned out to be extremely valuable.  Already I am calling for changes to our battle plans to account for the new importance we attribute to the Twilight's Hammer presence.$B$BPlease accept this item as a small token of our gratitude.  I hope we can continue to count on you as a valiant ally in our fight in Silithus.$B$BSincerely,$B$BCommander Mar'alith"] =
                "Вітаю, $N!\r\n\r\nВідомості, які я від тебе отримав, виявилися надзвичайно цінними. Я вже наказав змінити наші бойові плани з огляду на загрозу, яку становить присутність Сутінкового Молота.\r\n\r\nПрийми цю річ на знак нашої вдячності. Сподіваюся, що й надалі зможемо розраховувати на тебе як на відважного союзника в битві за Силітус.\r\n\r\nЗ повагою,\r\n\r\nКомандир Мар’аліт",
            -- MailTemplate 111.
            ["I bid you well, my friend.  I hope your fight for the Horde is a glorious one.  I certainly look forward to a time where others will look upon you with a legacy anywhere as rich and as treasured as the one of Grom Hellscream.$B$BI have not forgotten your act of kindness not only to me, but to the memory of Grom during the Harvest Festival.  I've sent you something I hope you might find to your liking.  Use it well.$B$BFor the Horde!$BJavnir"] =
                "Бажаю тобі всього найкращого, друже. Хай твої битви за Орду будуть славними. Сподіваюся дожити до дня, коли люди шануватимуть твою спадщину так само високо, як спадщину Ґрома Пеклокрика.\r\n\r\nЯ пам’ятаю і твою доброту до мене, і твою шану до пам’яті Ґрома на Святі врожаю. Надсилаю дещо, що, сподіваюся, припаде тобі до душі. Користуйся з розумом.\r\n\r\nЗа Орду!\r\nЯвнір",
            -- MailTemplate 112.
            ["Greetings, young druid!\r\n\r\nI'm quite proud of the effort you put into the training given to you thus far.  You should feel proud to have become one with the Claw.  More such lessons will be given; the next of your lessons will be available once you have reached at least 14th level.  When you are ready at that time, seek me out in the Cenarion Enclave of Darnassus.\r\n\r\nMathrengyl Bearwalker"] =
                "Вітаю, юний друїде!\r\n\r\nЯ пишаюся твоїм старанням у навчанні. Опанувати силу Кігтя — привід для гордощів. Попереду ще чимало уроків. Наступний зможеш почати, щойно досягнеш 14-го рівня. Тоді знайди мене в Кенарійському анклаві Дарнаса.\r\n\r\nМатренґіл Ведмелик",
            -- MailTemplate 113.
            ["I bid you well, my friend.  I hope your fight on behalf of the Alliance goes to your satisfaction.  I certainly look forward to a time where others will look upon you with a legacy anywhere as rich and as treasured as the one of Uther Lightbringer.$B$BI have not forgotten your act of kindness not only to me, but to the memory of Uther during the Harvest Festival.  I've sent you something I hope you might find to your liking.  Use it well.$B$BBy Bronzebeard's Hammer,$BWagner"] =
                "Бажаю тобі всього найкращого, друже. Сподіваюся, твої битви за Альянс ідуть вдало. Чекаю дня, коли люди шануватимуть твою спадщину так само високо, як спадщину Утера Світлоносного.\r\n\r\nЯ пам’ятаю і твою доброту до мене, і твою шану до пам’яті Утера на Святі врожаю. Надсилаю дещо, що, сподіваюся, припаде тобі до душі. Користуйся з розумом.\r\n\r\nМолотом Бронзоборода клянуся!\r\nВаґнер",
            -- MailTemplate 114.
            ["Greetings, young druid!\r\n\r\nI've sent you this note as a reminder to check in with me from time to time as you advance through the ranks.  There is much to learn as a druid in the service of Cenarius, and I am only happy to help you along the way.  Soon you will be ready to learn about your aquatic form; seek me out when you reach 16th level and I'll get you started along the path of knowledge.\r\n\r\nTurak Runetotem"] =
                "Вітаю, юний друїде!\r\n\r\nЦим листом хочу нагадати, щоб ти час від часу навідувався до мене, поки вдосконалюєш свої вміння. Друїдам на службі в Кенарія є чого навчитися, і я охоче допоможу тобі на цьому шляху. Незабаром зможеш опанувати водну подобу. Знайди мене, коли досягнеш 16-го рівня, і я допоможу тобі зробити перший крок.\r\n\r\nТурак Рунний Тотем",
            -- MailTemplate 115.
            ["Greetings, young druid!\r\n\r\nI've sent you this note as a reminder to check in with me from time to time as you advance through the ranks.  There is much to learn as a druid in the service of Cenarius, and I am only happy to help you along the way.  Soon you will be ready to learn about your aquatic form; seek me out when you reach 16th level and I'll get you started along the path of knowledge.\r\n\r\nMathrengyl Bearwalker"] =
                "Вітаю, юний друїде!\r\n\r\nЦим листом хочу нагадати, щоб ти час від часу навідувався до мене, поки вдосконалюєш свої вміння. Друїдам на службі в Кенарія є чого навчитися, і я охоче допоможу тобі на цьому шляху. Незабаром зможеш опанувати водну подобу. Знайди мене, коли досягнеш 16-го рівня, і я допоможу тобі зробити перший крок.\r\n\r\nМатренґіл Ведмелик",
            -- MailTemplate 116.
            ["Greetings, young druid!\r\n\r\nI'm quite proud of the effort you put into the training given to you thus far.  You should feel proud to have become one with the Claw.  More such lessons will be given; the next of your lessons will be available once you have reached at least 14th level.  When you are ready at that time, seek me out on the Elder Rise of Thunder Bluff.\r\n\r\nTurak Runetotem"] =
                "Вітаю, юний друїде!\r\n\r\nЯ пишаюся твоїм старанням у навчанні. Опанувати силу Кігтя — привід для гордощів. Попереду ще чимало уроків. Наступний зможеш почати, щойно досягнеш 14-го рівня. Тоді знайди мене на Верхів’ї Старійшин в Громовому Бескиді.\r\n\r\nТурак Рунний Тотем",
            -- MailTemplate 117.
            ["Ho ho hello again, $N!$B$BThough I and the good folks of Smokywood Pastures have been quite busy this season, I just wanted to send you something special along to you.  You'll be happy to know what we unfroze Sacks out in the Alterac Mountains; he sends his best.$B$BIn freeing Sacks, we managed to develop a novelty device that I think you might enjoy.  You will need a snowball to power it, but I think you'll enjoy it quite a bit!$B$BGreatfather Winter"] =
                "Хо-хо, знову вітаю, $N!\r\n\r\nХоч у мене й у добрих людей із Пасовищ Димного Лісу цієї пори повно роботи, я вирішив надіслати тобі дещо особливе. Тобі буде приємно дізнатися, що ми розморозили Сакса в Альтерацьких горах. Він передає вітання.\r\n\r\nЗвільняючи Секса, ми змайстрували цікаву забавку. Щоб вона запрацювала, потрібна сніжка. Думаю, вона тобі сподобається!\r\n\r\nДідусь Зима",
            -- MailTemplate 119.
            ["Hello again - I just wanted to drop you a note that things here in Feathermoon Stronghold are fine.  I've managed to make several new pieces of leather items, thanks in no small part to the help you gave me!$B$BI had some extra bits of leather left over, so I thought I'd send you something extra for all the help you've given me.  If you're ever by the Stronghold again, be sure to look us up!$B$BYour friend,$BPratt"] =
                "Знову привіт! Хотів сповістити, що тут, у фортеці Перомісяць, усе гаразд. Мені вдалося виготовити кілька нових шкіряних речей, і значною мірою завдяки тобі!\r\n\r\nУ мене лишилося трохи шкіри, тож надсилаю тобі дещо в подяку за допомогу. Якщо знову будеш біля фортеці, неодмінно завітай!\r\n\r\nТвій друг,\r\nПратт",
            -- MailTemplate 120.
            ["Greetings once again - I just wanted to send you word that things here in Camp Mojache are going well.  I've managed to make several new pieces of leather items, thanks in no small part to your aid!$B$BI had some extra bits of leather left over, so I thought I'd send you something extra as a way of saying thank you once more.  If you're ever by the Camp again, be sure to visit!$B$BPeace to you and your ancestors,$BJangdor"] =
                "Знову вітаю! Хотів сповістити, що тут, у таборі Мохаче, все гаразд. Мені вдалося виготовити кілька нових шкіряних речей, і значною мірою завдяки твоїй допомозі!\r\n\r\nУ мене лишилося трохи шкіри, тож надсилаю тобі дещо, щоб іще раз подякувати. Якщо знову будеш поблизу табору, неодмінно завітай!\r\n\r\nМиру тобі й твоїм предкам,\r\nДжанґдор",
            -- MailTemplate 122.
            ["$N -$B$BI just wanted to say once again thanks for rescuing Metzen from his kidnappers.  Believe me when I say you've got a friend for life at Smokywood Pastures.$B$BSpeaking of which... Master Chef Graccu has been working on a new recipe here, and I thought you might like a little sample of what he has been whipping up!  Have a wondrous Winter Veil!$B$BMay your cash box always jingle,$BKaymard Copperpinch"] =
                "$N!\r\n\r\nХочу ще раз подякувати за порятунок Метцена від викрадачів. Повір, на Пасовищах Димного Лісу в тебе тепер є друг на все життя.\r\n\r\nДо речі, шеф-кухар Ґракку працював над новим рецептом. Гадаю, тобі буде цікаво скуштувати, що в нього вийшло. Чудової Зимової Покрови!\r\n\r\nХай у твоїй касі завжди дзвенять монети!\r\nЯкоб Хапмідяк",
            -- MailTemplate 123.
            ["Champion,$B$BThe Blue Dragonflight believes that you are fated for greater things than even I could predict.$B$BDespite what some would have you believe, our world needs heroes. In your darkest hour, when you face the blight of Kalimdor, recall the epic journies, trials, and tribulations that you undertook for an old gnome and let those memories lift your spirits.$B$BHumbly,$B$BNarain Soothfancy$B$BP.S. Sorry about the repair costs."] =
                "Чемпіоне!\r\n\r\nСиня драконяча зграя вірить, що на тебе чекають звершення, яких навіть я не міг передбачити.\r\n\r\nХоч дехто переконує в протилежному, нашому світу потрібні герої. У найтемнішу годину, коли ти станеш віч-на-віч із лихом Калімдору, згадай усі великі мандри, випробування й поневіряння заради старого гнома. Хай ці спогади додадуть тобі духу.\r\n\r\nЗі смиренням,\r\n\r\nНараін Тихомрій\r\n\r\nP.S. Вибач за витрати на ремонт.",
            -- MailTemplate 131, 133, 134, 135, 136, 143, 144, 145, 146, 147, 148, 149, 150, 151, 152, 158, 159.
            ["I was grateful for your visit today, take this as a gift for your Lunar Festival."] =
                "Дякую за сьогоднішній візит. Прийми цей подарунок до Свята Місяця.",
            -- MailTemplate 161.
            ["$N -$B$BI just wanted to say once again thanks for rescuing Metzen from his kidnappers.  Believe me when I say you've got a friend for life at Smokywood Pastures.$B$BSpeaking of which... Master Chef Graccu has been working on a new recipe here, and I thought you might like a little sample of what he has been whipping up!  Have a wondrous Winter Veil!$B$BMay your cash box always jingle,$BWulmort Jinglepocket"] =
                "$N!\r\n\r\nХочу ще раз подякувати за порятунок Метцена від викрадачів. Повір, на Пасовищах Димного Лісу в тебе тепер є друг на все життя.\r\n\r\nДо речі, шеф-кухар Ґракку працював над новим рецептом. Гадаю, тобі буде цікаво скуштувати, що в нього вийшло. Чудової Зимової Покрови!\r\n\r\nХай у твоїй касі завжди дзвенять монети!\r\nХотайн Злотодзвін",
            -- MailTemplate 171.
            ["$N$B$BWith all haste, please open and heed the attached letter.  The Argent Dawn needs your help!"] =
                "$N!\r\n\r\nЯкнайшвидше відкрий і прочитай вкладеного листа. Сріблястий Світанок потребує твоєї допомоги!",
            -- MailTemplate 172, 173, 174, 175, 176, 177.
            ["$n,$B$BI received this report regarding the document you retrieved from the Scourge. While not pressing, you may find it of interest.$B$BThank you again for your service.$BKeeper of the Rolls$BThe Argent Dawn"] =
                "$n!\r\n\r\nМені надійшла ця доповідь про документ, здобутий у Скари. Вона не термінова, та, можливо, тебе зацікавить.\r\n\r\nЩе раз дякую за службу.\r\nАрхіваріус\r\nСріблястий Світанок",
            -- MailTemplate 178.
            ["Thanks for playing World of Warcraft!"] =
                "Дякуємо, що граєте у World of Warcraft!",
            -- MailTemplate 179.
            ["Here's your reward, you lucky stiff!  Don't spend it all in one auction house...."] =
                "Ось тобі нагорода, щасливчику! Гляди, не спусти все в одному аукціонному домі…",
            -- MailTemplate 612.
            ["Greetings $n,\r\n\r\nI've been observing your handiwork for some time now. I must say, I'm impressed. You're clearly no mere street urchin.\r\n\r\nThere's a job I'd like you to do for me; the retrieval of a certain treasure. I assure you the pay is lucrative.\r\n\r\nIf you're interested, I've left a dead drop in a cabin beside Pyrewood Village. You'll find more information within.\r\n\r\nRegards, \r\nC"] =
                "Вітаю, $n!\r\n\r\nЯ вже якийсь час спостерігаю за твоєю роботою. Маю визнати, вона вражає. Ти явно не простий вуличний шибеник.\r\n\r\nМаю для тебе роботу. Потрібно роздобути один скарб. Обіцяю щедру платню.\r\n\r\nЯкщо тебе це цікавить, я залишив записку в схованці в хатині біля села Поховальні Вогнища. Там знайдеш подробиці.\r\n\r\nЗ повагою,\r\nC",
            -- MailTemplate 613.
            ["$n,\r\n\r\nYour work has been most satisfactory. The Horn of Xelthos is every bit as marvelous as I'd hoped.\r\n\r\nYou will find your payment at the same dead drop as before, in the cabin beside Pyrewood Village.\r\n\r\nI look forward to doing business with you in the future.\r\n\r\nRegards, \r\nC"] =
                "$n!\r\n\r\nТвоя робота цілком мене задовольнила. Ріг Кселтоса саме такий дивовижний, як я й гадав.\r\n\r\nПлатня чекає на тебе в тій самій схованці, в хатині біля села Поховальні Вогнища.\r\n\r\nСподіваюся, нам ще доведеться мати справу.\r\n\r\nЗ повагою,\r\nC",
            -- MailTemplate 614.
            ["Hello again, $n,\r\n\r\nI'm sure a rogue of your talents stays quite busy these days, so I'll get right to the point.\r\n\r\nI have another job for you. This one is a touch more involved than your foray into Shadowfang Keep, but your pay will be raised accordingly.\r\n\r\nIf you're interested, return to the cabin beside Pyrewood Village. You'll find your briefing in the same dead drop as before.\r\n\r\nRegards, \r\nC"] =
                "Знову вітаю, $n!\r\n\r\nПевен, у пройдисвіта з такими здібностями тепер чимало справ, тож одразу до діла.\r\n\r\nМаю для тебе ще одну роботу. Вона трохи складніша за вилазку до фортеці Тіньового Ікла, але й платня буде відповідною.\r\n\r\nЯкщо тебе це цікавить, повернися до хатини біля села Поховальні Вогнища. Вказівки знайдеш у тій самій схованці.\r\n\r\nЗ повагою,\r\nC",
            -- MailTemplate 615.
            ["$n,\r\n\r\nYou have truly outdone yourself. Never would I have dreamed of possessing such an exquisitely morbid trophy as the Eye of Bhossca! You have my sincere thanks.\r\n\r\nYou know where to find your payment by now; in the cabin beside Pyrewood Village. I hope it fully conveys my gratitude.\r\n\r\nRegards, \r\nC"] =
                "$n!\r\n\r\nЦього разу тобі вдалося перевершити себе. Ніколи б не подумав, що матиму такий вишуканий і моторошний трофей, як Око Бхоски! Щиро дякую.\r\n\r\nТи вже знаєш, де шукати платню. Вона в хатині біля села Поховальні Вогнища. Сподіваюся, вона належно засвідчить мою вдячність.\r\n\r\nЗ повагою,\r\nC",
            -- MailTemplate 616.
            ["Greetings $n,\r\n\r\nRaszel and I have a plan and we are ready for your assistance. Meet us in the Barrens and we can discuss it with you."] =
                "Вітаю, $n!\r\n\r\nМи з Раззелом маємо план і потребуємо твоєї допомоги. Зустрінься з нами в Степах, і ми все обговоримо.",
            -- MailTemplate 623.
            ["$n,\r\n\r\nRavenholdt's agents have learned that you are delivering artifacts to an entity known, to you, only as \"C\".\r\n\r\nI'm afraid you are being played for a fool. \r\n\r\nCome to Ravenholdt Manor at once. We do not begrudge you for your errors, but the situation must be dealt with swiftly.\r\n\r\nI cannot say more in this letter. You will be given more information when you arrive. \r\n\r\nRegards,\r\nFahrad"] =
                "$n!\r\n\r\nАгенти Рейвенхольдта дізналися, що ти передаєш артефакти особі, яку знаєш лише як «C».\r\n\r\nБоюся, тебе водять за ніс.\r\n\r\nНегайно прибудь до маєтку Рейвенхольдт. Ми не дорікаємо тобі за помилки, та з цією справою треба покінчити якнайшвидше.\r\n\r\nБільше в цьому листі сказати не можу. Подробиці дізнаєшся на місці.\r\n\r\nЗ повагою,\r\nФаград",
            -- MailTemplate 624.
            ["Shaw's agents have been as yet unable to find our mutual friend, but they have reported to me that he was last seen riding northeast from Astranaar in Ashenvale. It's not much, but at least he's alive.\r\n\r\nLight be with you.\r\n\r\n-Katherine"] =
                "Агенти Шоу досі не знайшли нашого спільного друга. Вони повідомили, що востаннє його бачили верхи на північний схід від Астранаара в Ясенедолі. Відомостей небагато, та він принаймні живий.\r\n\r\nХай Світло буде з тобою.\r\n\r\n— Катерина",
            -- MailTemplate 642.
            ["The Lich King's unholy reign has gone on long enough. If Azeroth is to be saved, it must end now!\r\n\r\nThe Crusade needs strong men and women like you to fight the scourge of Northrend. We will show those abominations that no matter how far they run, the Light will strike them down! \r\n\r\nJoin us, and help forge a pure and holy Azeroth!"] =
                "Нечестиве правління Короля-ліча затяглося. Щоб урятувати Азерот, йому треба покласти край негайно!\r\n\r\nПоходу потрібні відважні чоловіки та жінки, як-от ти, щоб битися зі Скарою в Нордсколі. Ми покажемо цим потворам, що хоч би як далеко вони втекли, Світло їх уразить!\r\n\r\nПриєднуйся до нас і допоможи створити чистий і святий Азерот!",
            -- MailTemplate 643.
            ["Every day, the scourge bring destruction and pestilence to our homelands. Faced with such a threat, will you not take up arms for your fellow man?\r\n\r\nWith your help, the Scarlet Crusade will deliver salvation unto Azeroth, and the undead will be reduced to ash before the holy Light!  \r\n\r\nJoin us, champion, for the good of all humanity !"] =
                "Щодня Скара несе на наші землі спустошення й пошесть. Хіба перед такою загрозою ти не візьмешся до зброї, щоб захистити своїх ближніх?\r\n\r\nЗ твоєю допомогою Багряний Похід принесе Азероту порятунок, а невмерлі обернуться на попіл перед святим Світлом!\r\n\r\nПриєднуйся до нас, чемпіоне, заради всього людства!",
            -- MailTemplate 644.
            ["The scourge are all around us. As the undead menace grows, it is imperative that we preserve whatever bastions of humanity we can.\r\n\r\nIt is no accident that the grass of Tyr's Hand is the only greenery in the Plaguelands. Our crusade fights tirelessly to protect all that is good in this world, and eradicate that which is wicked and corrupt.\r\n\r\nOnly through our crusade will salvation be brought to Azeroth, and the undead vermin be driven out!\r\n\r\nJoin us, so that together we may save our homes!"] =
                "Скара оточила нас. Загроза від невмерлих зростає, тож ми мусимо зберегти ті твердині людства, які ще можемо вберегти.\r\n\r\nНедарма в Зачумлених землях зелена трава залишилася лише в Десниці Тіра. Наш Похід невтомно захищає все добре в цьому світі й викорінює зло та скверну.\r\n\r\nЛише наш Похід принесе порятунок Азероту й вижене невмерлих потвор!\r\n\r\nПриєднуйся до нас, щоб разом урятувати наші домівки!",
            -- MailTemplate 652.
            ["Greetings $n,\r\n\r\nI hope this letter finds you well. I wanted to thank you for speaking to Ur'seris and taking on his request. Through your deeds the forest has now become much safer for both wildlife and shen'dorei.\r\n\r\nI am unsure where the winds will lead you, but I believe you will go on to do great things. I hope you are able to find further druidic instruction on your adventures.\r\n\r\nAeesha'el banu zepharaalis,\r\nLotheluum Starbreeze"] =
                "Вітаю, $n!\r\n\r\nСподіваюся, у тебе все гаразд. Дякую за розмову з Ур’серісом і за згоду йому допомогти. Завдяки твоїм діям у лісі стало безпечніше і для диких тварин, і для шен’дорай.\r\n\r\nНе знаю, куди тебе занесуть вітри, але вірю, що на тебе чекають великі звершення. Сподіваюся, у своїх мандрах ти зможеш продовжити навчання друїдизму.\r\n\r\nAeesha'el banu zepharaalis,\r\nЛотелуум Зоревій",
            -- MailTemplate 661.
            ["Greetings, $n. I just wanted to let you know that I've made my way to Dalaran and retrieved Randal. He's a spirited boy, and I'll do my best to ensure that he grows up strong.\r\n\r\nAria tells me that Randal shows some aptitude for magic, so I intend to transfer my commission from Nethergarde to Dalaran City so I can see to his education.\r\n\r\nThank you again for saving me, $n. Both Randal and I are in your debt.\r\n\r\n-Danneth"] =
                "Вітаю, $n! Хочу сповістити, що вже дістався Даларана і забрав Рендала. Він жвавий хлопчина, і я зроблю все, щоб він виріс міцним.\r\n\r\nАрія каже, що Рендал має хист до магії. Тому збираюся перевестися зі служби в Підсвітній Варті до Даларана, щоб подбати про його освіту.\r\n\r\nЩе раз дякую за порятунок, $n. Ми обоє з Рендалом перед тобою в боргу.\r\n\r\n— Даннет",
            -- MailTemplate 662.
            ["Greetings, $n.\r\n\r\nThe Supreme Magister has need of your aid. Please take the attached missive and follow the instructions contained within."] =
                "Вітаю, $n!\r\n\r\nВерховний магістр потребує твоєї допомоги. Візьми вкладене послання й виконай наведені в ньому вказівки.",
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

