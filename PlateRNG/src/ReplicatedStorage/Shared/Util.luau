--[[
    Util.luau
    Общие утилиты: форматирование чисел, времени, взвешенный рандом,
    безопасное копирование и генерация ID.
--]]

local Util = {}

local HttpService = nil
do
    local ok, service = pcall(function()
        return game:GetService("HttpService")
    end)
    if ok then
        HttpService = service
    end
end

local NUMBER_SUFFIXES = {
    { value = 1e12, suffix = "T" },
    { value = 1e9, suffix = "B" },
    { value = 1e6, suffix = "M" },
    { value = 1e3, suffix = "K" },
}

function Util.ClampInt(value, minValue, maxValue, fallback)
    local number = tonumber(value)
    if not number or number ~= number then
        return fallback or minValue
    end
    number = math.floor(number)
    if number < minValue then
        return minValue
    end
    if number > maxValue then
        return maxValue
    end
    return number
end

function Util.FormatNumber(value)
    local number = tonumber(value) or 0
    if number < 0 then
        return "-" .. Util.FormatNumber(-number)
    end

    for _, entry in ipairs(NUMBER_SUFFIXES) do
        if number >= entry.value then
            local scaled = number / entry.value
            local text
            if scaled >= 100 then
                text = string.format("%d", math.floor(scaled))
            else
                text = string.format("%.1f", scaled)
                text = string.gsub(text, "%.0$", "")
            end
            return text .. entry.suffix
        end
    end

    return tostring(math.floor(number))
end

function Util.FormatFull(value)
    local number = math.floor(tonumber(value) or 0)
    local text = tostring(number)
    local negative = false
    if string.sub(text, 1, 1) == "-" then
        negative = true
        text = string.sub(text, 2)
    end

    local parts = {}
    local length = #text
    local firstGroup = length % 3
    if firstGroup == 0 then
        firstGroup = 3
    end

    table.insert(parts, string.sub(text, 1, firstGroup))
    local index = firstGroup + 1
    while index <= length do
        table.insert(parts, string.sub(text, index, index + 2))
        index = index + 3
    end

    local result = table.concat(parts, " ")
    if negative then
        return "-" .. result
    end
    return result
end

function Util.FormatPercent(chance)
    local number = tonumber(chance) or 0
    if number >= 0.01 then
        return string.format("%.2f%%", number)
    end
    return string.format("%.3f%%", number)
end

function Util.OneInFromPercent(chance)
    local number = tonumber(chance) or 0
    if number <= 0 then
        return 0
    end
    return math.max(1, math.floor(100 / number))
end

function Util.FormatClock(seconds)
    local total = math.max(0, math.floor(tonumber(seconds) or 0))
    local hours = math.floor(total / 3600)
    local minutes = math.floor((total % 3600) / 60)
    local secs = total % 60
    if hours > 0 then
        return string.format("%d:%02d:%02d", hours, minutes, secs)
    end
    return string.format("%02d:%02d", minutes, secs)
end

function Util.FormatDuration(seconds)
    local total = math.max(0, math.floor(tonumber(seconds) or 0))
    local hours = math.floor(total / 3600)
    local minutes = math.floor((total % 3600) / 60)
    if hours > 0 then
        if minutes > 0 then
            return string.format("%d ч %d мин", hours, minutes)
        end
        return string.format("%d ч", hours)
    end
    if minutes > 0 then
        return string.format("%d мин", minutes)
    end
    return string.format("%d сек", total)
end

function Util.Round(value, step)
    local number = tonumber(value) or 0
    local increment = tonumber(step) or 1
    return math.floor(number / increment + 0.5) * increment
end

function Util.DeepCopy(value)
    if type(value) ~= "table" then
        return value
    end
    local copy = {}
    for key, child in pairs(value) do
        copy[key] = Util.DeepCopy(child)
    end
    return copy
end

function Util.Shuffle(list)
    for index = #list, 2, -1 do
        local swapIndex = math.random(1, index)
        list[index], list[swapIndex] = list[swapIndex], list[index]
    end
    return list
end

function Util.GenerateId(prefix)
    local identifier
    if HttpService then
        local ok, guid = pcall(function()
            return HttpService:GenerateGUID(false)
        end)
        if ok and type(guid) == "string" then
            identifier = string.gsub(guid, "%-", "")
        end
    end

    if not identifier then
        identifier = string.format("%d%d%d", os.time(), math.random(100000, 999999), math.random(100000, 999999))
    end

    if prefix and prefix ~= "" then
        return prefix .. "_" .. identifier
    end
    return identifier
end

-- Возвращает id с наибольшим весом по «рулетке».
-- weights: { id = number }, order: { "id1", "id2", ... }
function Util.WeightedPick(weights, order)
    local total = 0
    for _, id in ipairs(order) do
        local weight = weights[id] or 0
        if weight > 0 then
            total = total + weight
        end
    end

    if total <= 0 then
        return order[1]
    end

    local roll = math.random() * total
    local accumulated = 0
    for _, id in ipairs(order) do
        local weight = weights[id] or 0
        if weight > 0 then
            accumulated = accumulated + weight
            if roll <= accumulated then
                return id
            end
        end
    end

    return order[#order]
end

-- Список вида { { weight = 10, ... }, { weight = 5, ... } }
function Util.WeightedPickList(list)
    local total = 0
    for _, entry in ipairs(list) do
        total = total + (entry.weight or 0)
    end

    if total <= 0 then
        return list[1]
    end

    local roll = math.random() * total
    local accumulated = 0
    for _, entry in ipairs(list) do
        accumulated = accumulated + (entry.weight or 0)
        if roll <= accumulated then
            return entry
        end
    end

    return list[#list]
end

function Util.SafeTostring(value)
    local ok, result = pcall(function()
        return tostring(value)
    end)
    if ok then
        return result
    end
    return "?"
end

return Util
