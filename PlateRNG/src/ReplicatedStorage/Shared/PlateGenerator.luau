--[[
    PlateGenerator.luau
    -----------------------------------------------------------------------
    Генерация визуально честных номеров под каждый тир редкости.

    Важно: обычный номер НЕ МОЖЕТ случайно выглядеть как редкий.
    Для common мы отбраковываем палиндромы, триплы, «круглые» и 001,
    чтобы игрок не чувствовал обман, когда красивый номер помечен обычным.
--]]

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)

local PlateGenerator = {}

-- Буквы, которые реально используются на российских номерах.
local LETTERS = { "А", "В", "Е", "К", "М", "Н", "О", "Р", "С", "Т", "У", "Х" }

-- Взвешенное распределение регионов: столичные встречаются чаще.
local REGIONS = {
    { code = "77", weight = 240 },
    { code = "99", weight = 160 },
    { code = "97", weight = 110 },
    { code = "177", weight = 80 },
    { code = "199", weight = 60 },
    { code = "777", weight = 45 },
    { code = "50", weight = 85 },
    { code = "90", weight = 65 },
    { code = "150", weight = 45 },
    { code = "190", weight = 35 },
    { code = "750", weight = 30 },
    { code = "790", weight = 20 },
    { code = "78", weight = 25 },
    { code = "98", weight = 15 },
    { code = "178", weight = 15 },
    { code = "47", weight = 12 },
    { code = "23", weight = 20 },
    { code = "93", weight = 18 },
    { code = "123", weight = 15 },
    { code = "193", weight = 12 },
    { code = "61", weight = 15 },
    { code = "161", weight = 12 },
    { code = "66", weight = 15 },
    { code = "196", weight = 12 },
    { code = "02", weight = 10 },
    { code = "102", weight = 10 },
    { code = "716", weight = 8 },
}

-- Курируемые спецсерии. Каждая имеет свой вес внутри тира blat.
local BLAT_PLATES = {
    { plate = "А777АА", region = "77", weight = 22, title = "Король трассы" },
    { plate = "Е001КХ", region = "99", weight = 20, title = "Кремлёвский пропуск" },
    { plate = "В888ВВ", region = "777", weight = 16, title = "Сибирский босс" },
    { plate = "О001ОО", region = "77", weight = 14, title = "Ноль-ноль-один" },
    { plate = "С777СС", region = "199", weight = 10, title = "Столичный авторитет" },
    { plate = "М001ММ", region = "777", weight = 8, title = "Москва-Сити" },
    { plate = "К888КК", region = "50", weight = 6, title = "Подмосковный волк" },
    { plate = "Т001ТТ", region = "197", weight = 4, title = "Тайный гость" },
}

local function randomLetter()
    return LETTERS[math.random(1, #LETTERS)]
end

local function randomRegion()
    local entry = Util.WeightedPickList(REGIONS)
    return entry.code
end

local function pad3(number)
    return string.format("%03d", number)
end

local function isRepdigit(digits)
    return string.sub(digits, 1, 1) == string.sub(digits, 2, 2)
        and string.sub(digits, 2, 2) == string.sub(digits, 3, 3)
end

local function isPalindrome(digits)
    return string.sub(digits, 1, 1) == string.sub(digits, 3, 3)
end

local function isRound(digits)
    return string.sub(digits, 2, 3) == "00"
end

local function isCommonLooking(digits)
    if isRepdigit(digits) or isPalindrome(digits) or isRound(digits) then
        return false
    end
    if digits == "001" or digits == "777" then
        return false
    end
    return true
end

local function randomLetters(notAllSame)
    local first = randomLetter()
    local second = randomLetter()
    local third = randomLetter()

    if notAllSame and first == second and second == third then
        third = (second == "А") and "В" or "А"
    end

    return first, second, third
end

local function generateCommon()
    local first, second, third = randomLetters(true)
    local digits
    local attempts = 0

    repeat
        digits = pad3(math.random(0, 999))
        attempts = attempts + 1
    until isCommonLooking(digits) or attempts >= 200

    if not isCommonLooking(digits) then
        -- Практически недостижимый фолбэк: строим гарантированно обычную комбинацию.
        local a = math.random(1, 9)
        local b = math.random(0, 9)
        if b == a then
            b = (b + 1) % 10
        end
        digits = string.format("%d%d%d", a, b, (a % 9) + 1)
    end

    return first .. digits .. second .. third, randomRegion()
end

local function generateNeat()
    local pattern = math.random(1, 3)
    local digits

    if pattern == 1 then
        -- Зеркало: 101, 505, 717.
        local outer = math.random(1, 9)
        local middle = math.random(0, 9)
        if middle == outer then
            middle = (middle + 1) % 10
        end
        digits = string.format("%d%d%d", outer, middle, outer)
    elseif pattern == 2 then
        -- Круглое: 100, 500, 900.
        digits = string.format("%d00", math.random(1, 9))
    else
        -- Ноль внутри: 010, 050, 090.
        digits = string.format("0%d0", math.random(1, 9))
    end

    local first, second, third = randomLetters(true)
    return first .. digits .. second .. third, randomRegion()
end

local function generateDigits()
    local digit = tostring(math.random(1, 9))
    local digits = digit .. digit .. digit
    local first, second, third = randomLetters(true)
    return first .. digits .. second .. third, randomRegion()
end

local function generateLetters()
    local letter = randomLetter()
    local digits
    local attempts = 0

    repeat
        digits = pad3(math.random(100, 999))
        attempts = attempts + 1
    until not isRepdigit(digits) or attempts >= 100

    return letter .. digits .. letter .. letter, randomRegion()
end

local function generateBlat()
    local entry = Util.WeightedPickList(BLAT_PLATES)
    return entry.plate, entry.region, entry.title
end

--[[
    Generate(rarityId, id) -> plate
    Поля plate:
      id, main, region, code, rarity, rolledAt, flavor
--]]
function PlateGenerator.Generate(rarityId, id)
    local rarity = Config.Rarities[rarityId] or Config.Rarities.common
    local main
    local region
    local flavor

    if rarity.id == "blat" then
        main, region, flavor = generateBlat()
    elseif rarity.id == "neat" then
        main, region = generateNeat()
    elseif rarity.id == "digits" then
        main, region = generateDigits()
    elseif rarity.id == "letters" then
        main, region = generateLetters()
    else
        main, region = generateCommon()
    end

    return {
        id = id,
        main = main,
        region = region,
        code = main .. " " .. region,
        rarity = rarity.id,
        rolledAt = os.time(),
        flavor = flavor,
    }
end

-- Доля конкретной спецсерии внутри тира blat (для честного «1 к ...»).
function PlateGenerator.GetBlatVariantShare(plate)
    local total = 0
    for _, entry in ipairs(BLAT_PLATES) do
        total = total + entry.weight
    end

    if total <= 0 then
        return nil
    end

    for _, entry in ipairs(BLAT_PLATES) do
        if entry.plate == plate then
            return entry.weight / total
        end
    end

    return nil
end

function PlateGenerator.GetBlatVariants()
    return BLAT_PLATES
end

function PlateGenerator.GetLetters()
    return LETTERS
end

return PlateGenerator
