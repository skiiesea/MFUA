--[[
    Odds.luau
    -----------------------------------------------------------------------
    Математика шансов. Используется и сервером (что реально выпало),
    и клиентом (что показать в витрине шансов).

    Базовые веса (сумма 10 000):
        common  7992  = 79.92%
        neat    1598  = 15.98%
        digits   320  =  3.20%
        letters   64  =  0.64%
        blat      26  =  0.26%   (1 к 384)

    Удача:
        effectiveWeight = baseWeight * (1 + (luck - 1) * luckFactor)
    Для common luckFactor = 0, поэтому его сырой вес не растёт,
    а доли редких тиров увеличиваются после нормализации.

    Геймпасс «Удача x2» дополнительно умножает вес всех редких тиров на 2.
    Зелье мега-удачи добавляет +2 к удаче; отдельный множитель веса блатных
    вынесен в Config.Luck.MegaPotion.BlatWeightMultiplier (по умолчанию 1.0).
--]]

local Config = require(script.Parent.Config)

local Odds = {}

function Odds.ComputeWeights(luck, hasLuckPass, blatWeightMultiplier)
    local effectiveLuck = tonumber(luck) or Config.Luck.Base
    if effectiveLuck < 1 then
        effectiveLuck = 1
    end

    local blatMultiplier = tonumber(blatWeightMultiplier) or 1
    if blatMultiplier < 1 then
        blatMultiplier = 1
    end

    local weights = {}
    local total = 0

    for _, rarityId in ipairs(Config.RarityOrder) do
        local rarity = Config.Rarities[rarityId]
        local weight = rarity.weight

        if rarity.luckFactor > 0 then
            weight = weight * (1 + (effectiveLuck - 1) * rarity.luckFactor)
            if hasLuckPass then
                weight = weight * Config.Luck.GamepassMultiplier
            end
            if rarityId == "blat" then
                weight = weight * blatMultiplier
            end
        end

        weights[rarityId] = weight
        total = total + weight
    end

    local chances = {}
    for rarityId, weight in pairs(weights) do
        chances[rarityId] = (weight / total) * 100
    end

    return {
        weights = weights,
        total = total,
        chances = chances,
        luck = effectiveLuck,
    }
end

function Odds.GetChance(tableOfWeights, rarityId)
    if not tableOfWeights or not tableOfWeights.chances then
        return 0
    end
    return tableOfWeights.chances[rarityId] or 0
end

function Odds.GetOneIn(tableOfWeights, rarityId)
    local chance = Odds.GetChance(tableOfWeights, rarityId)
    if chance <= 0 then
        return 0
    end
    return math.max(1, math.floor(100 / chance))
end

-- Удобный снимок для UI: { [rarityId] = { chance = 0.26, oneIn = 384 } }
function Odds.GetSnapshot(luck, hasLuckPass, blatWeightMultiplier)
    local result = Odds.ComputeWeights(luck, hasLuckPass, blatWeightMultiplier)
    local snapshot = {}

    for _, rarityId in ipairs(Config.RarityOrder) do
        local chance = result.chances[rarityId] or 0
        snapshot[rarityId] = {
            chance = chance,
            oneIn = math.max(1, math.floor(100 / math.max(chance, 0.000001))),
            weight = result.weights[rarityId] or 0,
        }
    end

    return snapshot
end

return Odds
