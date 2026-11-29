--[[
    RNGService.luau
    -----------------------------------------------------------------------
    Серверная рулетка. Клиент не присылает ни редкость, ни шанс — только
    запрос на прокрутку. Кулдаун хранится в памяти сервера.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Odds = require(Shared.Odds)
local PlateGenerator = require(Shared.PlateGenerator)
local Util = require(Shared.Util)
local EconomyService = require(script.Parent.EconomyService)

local RNGService = {}

local nextRollAtByUserId = {}

function RNGService.GetNextRollAt(player)
    return nextRollAtByUserId[player.UserId] or 0
end

function RNGService.ClearPlayer(player)
    nextRollAtByUserId[player.UserId] = nil
end

--[[
    TryRoll(player, data, passes) -> result | nil, reason, nextRollAt

    Результат:
      plate, rarity, chance, oneIn, exactOneIn, luck,
      cooldown, nextRollAt, weights
--]]
function RNGService.TryRoll(player, data, passes)
    local now = workspace:GetServerTimeNow()
    local nextAllowed = nextRollAtByUserId[player.UserId] or 0

    if now < nextAllowed then
        return nil, "cooldown", nextAllowed
    end

    local luck = EconomyService.GetLuck(data, passes)
    local boost = EconomyService.GetBoost(data)
    local odds = Odds.ComputeWeights(luck, passes and passes.luck == true, boost.blatMultiplier)

    local rarityId = Util.WeightedPick(odds.weights, Config.RarityOrder)
    local rarity = Config.Rarities[rarityId] or Config.Rarities.common
    local plate = PlateGenerator.Generate(rarity.id, Util.GenerateId("plate"))

    local chance = odds.chances[rarity.id] or 0
    local oneIn = math.max(1, math.floor(100 / math.max(chance, 0.000001)))

    local exactOneIn = nil
    if rarity.id == "blat" then
        local share = PlateGenerator.GetBlatVariantShare(plate.main)
        if share and share > 0 then
            exactOneIn = math.max(oneIn, math.floor(1 / (chance / 100 * share) + 0.5))
        end
    end

    local cooldown = EconomyService.GetCooldown(data)
    local nextRollAt = now + cooldown
    nextRollAtByUserId[player.UserId] = nextRollAt

    return {
        plate = plate,
        rarity = rarity,
        chance = chance,
        oneIn = oneIn,
        exactOneIn = exactOneIn,
        luck = luck,
        cooldown = cooldown,
        nextRollAt = nextRollAt,
        weights = odds,
    }
end

return RNGService
