--[[
    StateView.luau
    -----------------------------------------------------------------------
    Собирает единый безопасный snapshot профиля для клиента и отправляет его
    через remote State. Клиент никогда не видит purchases, _meta и прочие
    внутренние поля.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Odds = require(Shared.Odds)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local InventoryService = require(script.Parent.InventoryService)
local MonetizationService = require(script.Parent.MonetizationService)
local QuestService = require(script.Parent.QuestService)
local RNGService = require(script.Parent.RNGService)

local StateView = {}

function StateView.Build(player)
    local data = DataService.Get(player)
    if not data then
        return nil
    end

    local passes = MonetizationService.GetPasses(player)
    local luck = EconomyService.GetLuck(data, passes)
    local boost = EconomyService.GetBoost(data)
    local odds = Odds.ComputeWeights(luck, passes.luck, boost.blatMultiplier)
    local zone, zoneIndex = EconomyService.GetZone(data)
    local quest = QuestService.GetView(data)

    local oddsSnapshot = {}
    for _, rarityId in ipairs(Config.RarityOrder) do
        local chance = odds.chances[rarityId] or 0
        oddsSnapshot[rarityId] = {
            chance = chance,
            oneIn = math.max(1, math.floor(100 / math.max(chance, 0.000001))),
        }
    end

    return {
        serverTime = workspace:GetServerTimeNow(),
        playerName = player.DisplayName,

        money = data.money,
        inventory = data.inventory,
        slots = InventoryService.GetCapacity(data),
        usedSlots = InventoryService.Count(data),

        levels = {
            speed = data.speedLevel,
            luck = data.luckLevel,
            slots = data.slotLevel,
        },
        luck = luck,
        odds = oddsSnapshot,
        cooldown = EconomyService.GetCooldown(data),
        nextRollAt = RNGService.GetNextRollAt(player),

        equipped = {
            head = data.equipped.head,
            wall = data.equipped.wall,
        },

        zone = {
            index = zoneIndex,
            name = zone.name,
            tagline = zone.tagline,
            luckBonus = zone.luckBonus,
            moneyBonus = zone.moneyBonus,
        },

        quest = quest,
        stats = data.stats,
        passes = {
            vip = passes.vip == true,
            luck = passes.luck == true,
            fast = passes.fast == true,
            autosell = passes.autosell == true,
        },
        boost = boost,
        settings = {
            autoSell = data.settings.autoSell == true,
            effects = data.settings.effects ~= false,
        },
        tutorialDone = data.flags.tutorialDone == true,
        version = Config.Meta.Version,
    }
end

function StateView.Push(player)
    local snapshot = StateView.Build(player)
    if snapshot then
        Net.Get("State"):FireClient(player, snapshot)
    end
    return snapshot
end

return StateView
