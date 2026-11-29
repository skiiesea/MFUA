--[[
    EconomyService.luau
    Деньги, удача, кулдаун, слоты, цены продажи и покупка улучшений.
    Все расчёты — серверные. Клиент получает только результат в snapshot.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local EconomyService = {}

local LEVEL_FIELDS = {
    speed = "speedLevel",
    luck = "luckLevel",
    slots = "slotLevel",
}

function EconomyService.GetZone(data)
    local zoneIndex = math.clamp(tonumber(data.zone) or 1, 1, #Config.Zones)
    return Config.Zones[zoneIndex], zoneIndex
end

function EconomyService.GetBoost(data, now)
    local currentTime = now or os.time()
    local untilTime = tonumber(data.boosts and data.boosts.megaLuckUntil) or 0
    local active = untilTime > currentTime

    return {
        active = active,
        secondsLeft = math.max(0, untilTime - currentTime),
        luckBonus = active and Config.Luck.MegaPotion.LuckBonus or 0,
        blatMultiplier = active and Config.Luck.MegaPotion.BlatWeightMultiplier or 1,
    }
end

function EconomyService.GetLuck(data, passes)
    local zone = EconomyService.GetZone(data)
    local luck = Config.Luck.Base + (data.luckLevel or 0) * Config.Luck.PerLuckLevel + zone.luckBonus

    local boost = EconomyService.GetBoost(data)
    if boost.active then
        luck = luck + boost.luckBonus
    end

    if passes and passes.luck then
        luck = luck * Config.Luck.GamepassMultiplier
    end

    return math.floor(luck * 100 + 0.5) / 100
end

function EconomyService.GetCooldown(data)
    local level = math.clamp(tonumber(data.speedLevel) or 0, 0, Config.Upgrades.speed.maxLevel)
    return math.max(
        Config.Rolling.MinCooldown,
        Config.Rolling.BaseCooldown - level * Config.Rolling.CooldownPerSpeedLevel
    )
end

function EconomyService.GetSlots(data)
    local level = math.clamp(tonumber(data.slotLevel) or 0, 0, Config.Upgrades.slots.maxLevel)
    local slots = Config.Rolling.BaseSlots + level * Config.Rolling.SlotsPerSlotLevel
    return math.min(slots, Config.Meta.MaxInventoryHardCap)
end

function EconomyService.GetSellPrice(plate, data, passes)
    if type(plate) ~= "table" then
        return 0
    end

    local rarity = Config.Rarities[plate.rarity]
    if not rarity then
        return 0
    end

    local zone = EconomyService.GetZone(data)
    local price = rarity.sellPrice * (1 + zone.moneyBonus)

    if passes and passes.vip then
        price = price * Config.Economy.VIPMoneyMultiplier
    end

    return math.max(1, math.floor(price))
end

function EconomyService.AddMoney(data, amount)
    local value = tonumber(amount) or 0
    if value <= 0 then
        return 0
    end

    local before = data.money or 0
    data.money = math.min(Config.Player.MaxMoney, before + value)
    return data.money - before
end

function EconomyService.SpendMoney(data, amount)
    local value = tonumber(amount) or 0
    if value <= 0 or (data.money or 0) < value then
        return false
    end
    data.money = data.money - value
    return true
end

-- Возвращает: success, newLevelOrReason, cost
function EconomyService.BuyUpgrade(data, upgradeId)
    local upgrade = Config.Upgrades[upgradeId]
    if not upgrade then
        return false, "unknown_upgrade", 0
    end

    local field = LEVEL_FIELDS[upgradeId]
    if not field then
        return false, "unknown_upgrade", 0
    end

    local level = data[field] or 0
    if level >= upgrade.maxLevel then
        return false, "max_level", 0
    end

    local cost = Config.GetUpgradeCost(upgradeId, level)
    if not cost then
        return false, "max_level", 0
    end

    if (data.money or 0) < cost then
        return false, "no_money", cost
    end

    data.money = data.money - cost
    data[field] = level + 1
    data.stats.totalSpent = (data.stats.totalSpent or 0) + cost

    return true, level + 1, cost
end

return EconomyService
