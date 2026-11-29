--[[
    Config.luau
    -----------------------------------------------------------------------
    Единый источник правды для клиента и сервера.
    Здесь живут: шансы, экономика, улучшения, квестовые зоны, ID монетизации,
    настройки UI и звуков.

    ВАЖНО:
    * Все ID геймпассов и developer products по умолчанию = 0 (заглушки).
      После создания товаров в Roblox замените нули на реальные ID.
    * Веса редкостей в сумме дают ровно 10 000, то есть 100.00%.
    * Никогда не доверяйте клиенту: шансы и цены считаются только на сервере,
      но этот модуль безопасно шарится с клиентом для отображения.
--]]

local Config = {}

Config.Meta = {
    GameName = "БЛАТНЫЕ НОМЕРА",
    Version = "1.0.0",

    -- DataStore
    DataStoreName = "PlateRNG_Profiles",
    DataStoreScope = "v1",
    AutoSaveInterval = 90,          -- секунд между автосейвами
    SaveAttempts = 4,               -- попыток записи при ошибке
    SaveRetryDelay = 1.5,           -- базовая пауза между попытками (умножается на номер попытки)
    AllowMockDataStoreInStudio = true, -- в Studio без API Access играем без сохранений, а не падаем

    -- Защита от абсурдных значений в сохранении
    MaxInventoryHardCap = 200,
}

Config.Player = {
    StartingMoney = 250,
    MaxMoney = 1e15,
    StartingZone = 1,
}

Config.Rolling = {
    BaseCooldown = 3.0,             -- секунд на старте
    CooldownPerSpeedLevel = 0.25,
    MinCooldown = 1.0,

    BaseSlots = 20,
    SlotsPerSlotLevel = 5,
}

Config.Luck = {
    Base = 1.0,
    PerLuckLevel = 0.18,
    MaxLevel = 20,

    -- Геймпасс «Удача x2»: множитель к итоговой удаче
    GamepassMultiplier = 2.0,

    -- Developer Product «Зелье мега-удачи»
    MegaPotion = {
        DurationSeconds = 15 * 60,
        LuckBonus = 2.0,            -- прибавляется к удаче на время действия
        -- 1.0 = только удача. Можно поднять на ивент, но следите за шансом блатных.
        BlatWeightMultiplier = 1.0,
        MaxStackSeconds = 2 * 60 * 60,
    },
}

--[[
    РЕДКОСТИ.
    weight — «сырой» вес, сумма всех весов = 10 000.
    luckFactor — насколько сильно удача разгоняет именно этот тир:
        effectiveWeight = weight * (1 + (luck - 1) * luckFactor)
    У обычных luckFactor = 0: их вес не растёт, поэтому доля редких растёт.
    sellPrice — базовая цена продажи NPC (до множителей зоны и VIP).
--]]
Config.RarityOrder = { "common", "neat", "digits", "letters", "blat" }

Config.Rarities = {
    common = {
        id = "common",
        index = 1,
        name = "Обычный",
        short = "ОБЫЧНЫЙ",
        tag = "СЕРИЯ",
        description = "Обычный номер из потока регистрации. Основа коллекции и доход на старте.",
        weight = 7992,
        color = Color3.fromRGB(166, 181, 201),
        accent = Color3.fromRGB(224, 232, 242),
        sellPrice = 30,
        luckFactor = 0,
        announce = false,
    },
    neat = {
        id = "neat",
        index = 2,
        name = "Зеркальный",
        short = "ЗЕРКАЛЬНЫЙ",
        tag = "ЗЕРКАЛО",
        description = "Ровные и зеркальные комбинации: 100, 505, 717.",
        weight = 1598,
        color = Color3.fromRGB(86, 204, 242),
        accent = Color3.fromRGB(180, 240, 255),
        sellPrice = 150,
        luckFactor = 0.60,
        announce = false,
    },
    digits = {
        id = "digits",
        index = 3,
        name = "Одинаковые цифры",
        short = "ТРИПЛ",
        tag = "ТРИПЛ",
        description = "Три одинаковые цифры: 111, 555, 888.",
        weight = 320,
        color = Color3.fromRGB(168, 108, 255),
        accent = Color3.fromRGB(220, 190, 255),
        sellPrice = 1200,
        luckFactor = 0.90,
        announce = false,
    },
    letters = {
        id = "letters",
        index = 4,
        name = "Одинаковые буквы",
        short = "БУКВЕННЫЙ",
        tag = "БУКВЫ",
        description = "Одинаковые буквы: А123АА, В456ВВ.",
        weight = 64,
        color = Color3.fromRGB(255, 88, 176),
        accent = Color3.fromRGB(255, 190, 225),
        sellPrice = 6000,
        luckFactor = 1.25,
        announce = false,
    },
    blat = {
        id = "blat",
        index = 5,
        name = "Блатной",
        short = "БЛАТНОЙ",
        tag = "СПЕЦСЕРИЯ",
        description = "Спецсерии, которые знает вся трасса: А777АА 77, Е001КХ 99.",
        weight = 26,
        color = Color3.fromRGB(255, 196, 64),
        accent = Color3.fromRGB(255, 235, 160),
        sellPrice = 200000,
        luckFactor = 1.60,
        announce = true,
    },
}

Config.TotalWeight = 10000

Config.Economy = {
    VIPMoneyMultiplier = 2.0,
    -- «Мусор» для авто-продажи и кнопки «Продать всё лишнее»
    JunkRarities = {
        common = true,
        neat = true,
    },
}

--[[
    ЗОНЫ / ЛОКАЦИИ.
    Индекс зоны = 1 + количество сданных квестов (но не больше #Zones).
    Бонусы применяются автоматически ко всем прокруткам и продажам.
]]
Config.Zones = {
    {
        index = 1,
        name = "Ржавый гараж",
        tagline = "Тут всё и начинается",
        luckBonus = 0.00,
        moneyBonus = 0.00,
    },
    {
        index = 2,
        name = "Гараж 2.0",
        tagline = "Свет, верстак и запах победы",
        luckBonus = 0.05,
        moneyBonus = 0.05,
    },
    {
        index = 3,
        name = "Автомойка «Блеск»",
        tagline = "Чистые номера, грязные схемы",
        luckBonus = 0.10,
        moneyBonus = 0.10,
    },
    {
        index = 4,
        name = "МРЭО №77",
        tagline = "Очередь идёт, номера решаются",
        luckBonus = 0.15,
        moneyBonus = 0.15,
    },
    {
        index = 5,
        name = "Автосалон «Люкс»",
        tagline = "Клиенты с деньгами и без совести",
        luckBonus = 0.20,
        moneyBonus = 0.25,
    },
    {
        index = 6,
        name = "Тюнинг-ателье «Барс»",
        tagline = "Здесь номера ставят на поток",
        luckBonus = 0.30,
        moneyBonus = 0.40,
    },
    {
        index = 7,
        name = "Элитный автосалон «АВРОРА»",
        tagline = "Легенды парковки",
        luckBonus = 0.50,
        moneyBonus = 0.75,
    },
}

--[[
    УЛУЧШЕНИЯ.
    Стоимость уровня: baseCost * costGrowth ^ level, округление до 5.
    Value(level) — что даёт уровень (для UI и серверных расчётов).
--]]
Config.UpgradeOrder = { "speed", "luck", "slots" }

Config.Upgrades = {
    speed = {
        id = "speed",
        name = "Скорость прокрутки",
        icon = ">>",
        description = "Сокращает паузу между прокрутками генератора.",
        maxLevel = 8,
        baseCost = 1500,
        costGrowth = 1.8,
        Value = function(level)
            return math.max(
                Config.Rolling.MinCooldown,
                Config.Rolling.BaseCooldown - level * Config.Rolling.CooldownPerSpeedLevel
            )
        end,
        FormatValue = function(value)
            return string.format("%.2f с", value)
        end,
    },
    luck = {
        id = "luck",
        name = "Удача",
        icon = "x2",
        description = "Повышает шанс на редкие и блатные номера.",
        maxLevel = Config.Luck.MaxLevel,
        baseCost = 4000,
        costGrowth = 1.5,
        Value = function(level)
            return Config.Luck.Base + level * Config.Luck.PerLuckLevel
        end,
        FormatValue = function(value)
            return string.format("x%.2f", value)
        end,
    },
    slots = {
        id = "slots",
        name = "Слоты инвентаря",
        icon = "+",
        description = "Добавляет место под новые номера в коллекции.",
        maxLevel = 12,
        baseCost = 2000,
        costGrowth = 1.7,
        Value = function(level)
            return Config.Rolling.BaseSlots + level * Config.Rolling.SlotsPerSlotLevel
        end,
        FormatValue = function(value)
            return string.format("%d шт.", value)
        end,
    },
}

function Config.GetUpgradeCost(upgradeId, level)
    local upgrade = Config.Upgrades[upgradeId]
    if not upgrade then
        return nil
    end
    if level >= upgrade.maxLevel then
        return nil
    end
    local raw = upgrade.baseCost * (upgrade.costGrowth ^ level)
    return math.floor(raw / 5 + 0.5) * 5
end

function Config.GetUpgradeValue(upgradeId, level)
    local upgrade = Config.Upgrades[upgradeId]
    if not upgrade then
        return level
    end
    return upgrade.Value(level)
end

--[[
    МОНЕТИЗАЦИЯ.
    Создайте Game Passes в Studio → Game Settings → Monetization.
    Вставьте их ID вместо 0. Цены в Robux указаны для витрины UI и
    должны совпадать с ценами, выставленными в Roblox.
--]]
Config.GamepassOrder = { "vip", "luck", "fast", "autosell" }

Config.Gamepasses = {
    vip = {
        id = 0, -- ЗАМЕНИТЬ
        name = "VIP",
        badge = "VIP",
        robux = 399,
        description = "x2 деньги с продаж и золотой VIP-бейдж над головой.",
        color = Color3.fromRGB(255, 196, 64),
    },
    luck = {
        id = 0, -- ЗАМЕНИТЬ
        name = "Удача x2",
        badge = "x2",
        robux = 499,
        description = "Постоянный множитель удачи x2. Редкие номера выпадают заметно чаще.",
        color = Color3.fromRGB(86, 220, 140),
    },
    fast = {
        id = 0, -- ЗАМЕНИТЬ
        name = "Быстрая крутка",
        badge = ">>",
        robux = 249,
        description = "Убирает задержку анимации: результат появляется мгновенно.",
        color = Color3.fromRGB(86, 204, 242),
    },
    autosell = {
        id = 0, -- ЗАМЕНИТЬ
        name = "Авто-продажа",
        badge = "$",
        robux = 349,
        description = "Автоматически продаёт обычные и зеркальные номера сразу после прокрутки.",
        color = Color3.fromRGB(168, 108, 255),
    },
}

Config.ProductOrder = { "mega_luck", "cash_small", "cash_medium", "cash_large" }

Config.Products = {
    mega_luck = {
        id = 0, -- ЗАМЕНИТЬ
        name = "Зелье мега-удачи",
        robux = 199,
        kind = "boost",
        description = "15 минут: +2 к удаче. Блатные номера выпадают заметно чаще.",
        duration = Config.Luck.MegaPotion.DurationSeconds,
    },
    cash_small = {
        id = 0, -- ЗАМЕНИТЬ
        name = "Пачка налички",
        robux = 49,
        kind = "cash",
        amount = 5000,
        description = "5 000 монет на прокачку.",
    },
    cash_medium = {
        id = 0, -- ЗАМЕНИТЬ
        name = "Чемодан налички",
        robux = 199,
        kind = "cash",
        amount = 50000,
        description = "50 000 монет. Хватит на пару уровней удачи.",
    },
    cash_large = {
        id = 0, -- ЗАМЕНИТЬ
        name = "Инкассаторский мешок",
        robux = 399,
        kind = "cash",
        amount = 500000,
        description = "500 000 монет. Серьёзная заявка на элитный салон.",
    },
}

--[[
    ГАРАЖИ.
    PlotService клонирует ReplicatedStorage/Assets/GarageTemplate для каждого
    игрока и расставляет их сеткой. Если шаблона нет — фича мягко отключается,
    а номер можно повесить только над головой.
--]]
Config.Plots = {
    Enabled = true,
    Origin = Vector3.new(-140, 0, 150),
    Columns = 8,
    Spacing = Vector3.new(40, 0, 40),
    MaxSlots = 64,
    TemplateName = "GarageTemplate",
}

Config.Client = {
    -- Анимация выпадения
    RevealSpinSteps = 14,
    RevealSpinInterval = 0.045,
    RevealDuration = 0.9,
    RevealDurationFast = 0.15,

    -- Через сколько секунд экран закрывается сам (для блатных — только вручную)
    AutoCloseDelay = {
        common = 2.4,
        neat = 2.8,
        digits = 3.2,
        letters = 3.6,
    },

    MaxToasts = 4,
    AnnounceDuration = 7,
    ToastDuration = 3.5,

    -- Тряска камеры по редкости (0 = выключено)
    Shake = {
        common = 0.0,
        neat = 0.0,
        digits = 0.35,
        letters = 0.7,
        blat = 1.4,
    },

    -- Звуки: вставьте реальные ID из Creator Store.
    -- 0 = звук отключается, игра продолжает работать.
    Sounds = {
        click = 0,
        roll = 0,
        buy = 0,
        error = 0,
        equip = 0,
        quest = 0,
        announce = 0,
        reveal = {
            common = 0,
            neat = 0,
            digits = 0,
            letters = 0,
            blat = 0,
        },
    },
}

Config.Tutorial = {
    {
        title = "Крути генератор",
        text = "Нажимай «Сгенерировать» и выбивай номера. Чем реже комбинация — тем больше она стоит и тем круче смотрится в коллекции.",
    },
    {
        title = "Продавай и качайся",
        text = "Продавай мусор скупщику, вкладывай деньги в удачу, скорость прокрутки и слоты инвентаря. Удача напрямую повышает шанс на блатные номера.",
    },
    {
        title = "Сюжет и понты",
        text = "Бери заказы у NPC, открывай новые локации и вешай лучший номер над головой или на стену в гараже. Блатные номера видит весь сервер.",
    },
}

Config.Features = {
    GlobalAnnounces = true,
    GaragePlots = true,
    ChatSystemMessages = true,
}

return Config
