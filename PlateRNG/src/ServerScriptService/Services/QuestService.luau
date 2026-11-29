--[[
    QuestService.luau
    -----------------------------------------------------------------------
    Линейная цепочка из 7 квестов:
      index — текущий квест (1..#Quests+1, где +1 = сюжет пройден)
      accepted — взят ли заказ у NPC
      progress — прогресс текущего заказа
      claimed — список id сданных квестов

    Прогресс начисляется только после «Взять заказ».
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local EconomyService = require(script.Parent.EconomyService)
local QuestData = require(Shared.QuestData)

local QuestService = {}

local UPGRADE_FIELDS = {
    speed = "speedLevel",
    luck = "luckLevel",
    slots = "slotLevel",
}

function QuestService.GetActive(data)
    local quest = QuestData.Quests[data.quest.index]
    return quest, data.quest.index
end

function QuestService.GetGoal(data)
    local quest = QuestService.GetActive(data)
    return quest and quest.goal or 0
end

function QuestService.IsReady(data)
    local quest = QuestService.GetActive(data)
    if not quest or not data.quest.accepted then
        return false
    end
    return data.quest.progress >= quest.goal
end

function QuestService.Accept(data)
    local quest = QuestService.GetActive(data)
    if not quest then
        return nil, "no_quest"
    end
    if data.quest.accepted then
        return nil, "already_accepted"
    end
    if data.quest.index > #QuestData.Quests then
        return nil, "no_quest"
    end

    data.quest.accepted = true
    data.quest.progress = 0

    -- Квест на улучшение может быть уже выполнен на момент взятия.
    if quest.type == "upgrade" then
        local field = UPGRADE_FIELDS[quest.upgrade]
        if field then
            data.quest.progress = math.min(quest.goal, data[field] or 0)
        end
    end

    return quest
end

--[[
    Track(data, eventName, payload) -> becameReady (boolean)
    eventName: "roll" | "sell" | "upgrade"
    payload:
      roll    -> { rarity = "blat" }
      sell    -> { count = 3 }
      upgrade -> { upgrade = "luck", level = 2 }
--]]
function QuestService.Track(data, eventName, payload)
    local quest = QuestService.GetActive(data)
    if not quest or not data.quest.accepted then
        return false
    end
    if data.quest.progress >= quest.goal then
        return false
    end

    local before = data.quest.progress
    local info = payload or {}
    local amount = 0

    if quest.type == "sell" and eventName == "sell" then
        amount = tonumber(info.count) or 1
    elseif quest.type == "roll" and eventName == "roll" then
        amount = 1
    elseif quest.type == "rarity" and eventName == "roll" then
        if info.rarity == quest.rarity then
            amount = 1
        end
    elseif quest.type == "upgrade" and eventName == "upgrade" then
        if info.upgrade == quest.upgrade then
            data.quest.progress = math.min(quest.goal, tonumber(info.level) or 0)
        end
    end

    if amount > 0 then
        data.quest.progress = math.min(quest.goal, data.quest.progress + amount)
    end

    return before < quest.goal and data.quest.progress >= quest.goal
end

function QuestService.Claim(data)
    local quest = QuestService.GetActive(data)
    if not quest then
        return nil, "no_quest"
    end
    if not data.quest.accepted then
        return nil, "not_accepted"
    end
    if data.quest.progress < quest.goal then
        return nil, "not_ready"
    end

    data.money = math.min(Config.Player.MaxMoney, (data.money or 0) + quest.reward)
    data.stats.totalEarned = (data.stats.totalEarned or 0) + quest.reward
    data.stats.questsCompleted = math.min(#QuestData.Quests, (data.stats.questsCompleted or 0) + 1)

    table.insert(data.quest.claimed, quest.id)
    data.quest.index = data.quest.index + 1
    data.quest.accepted = false
    data.quest.progress = 0

    data.zone = math.min(#Config.Zones, 1 + #data.quest.claimed)

    return quest
end

function QuestService.GetView(data)
    local quest = QuestService.GetActive(data)
    local progress = data.quest.progress or 0
    local goal = quest and quest.goal or 0
    local ready = quest ~= nil and data.quest.accepted and progress >= goal
    local zone = Config.Zones[data.zone] or Config.Zones[1]

    local unlockedZoneName = nil
    if quest and quest.unlockZoneIndex then
        local nextZone = Config.Zones[quest.unlockZoneIndex]
        if nextZone then
            unlockedZoneName = nextZone.name
        end
    end

    return {
        index = data.quest.index,
        total = #QuestData.Quests,
        completed = #data.quest.claimed,
        claimed = table.clone(data.quest.claimed),
        id = quest and quest.id or nil,
        title = quest and quest.title or "Сюжет пройден",
        short = quest and quest.short or "Ты собрал все заказы",
        description = quest and quest.description or "Теперь твоя цель — коллекция и блатные номера.",
        hint = quest and quest.hint or "Крути генератор и собирай лучшую коллекцию на сервере.",
        type = quest and quest.type or nil,
        rarity = quest and quest.rarity or nil,
        upgrade = quest and quest.upgrade or nil,
        npc = quest and quest.npc or nil,
        npcName = quest and QuestData.GetNpcName(quest.npc) or nil,
        goal = goal,
        progress = math.min(progress, math.max(goal, 0)),
        accepted = data.quest.accepted == true,
        ready = ready,
        reward = quest and quest.reward or 0,
        unlockZoneName = unlockedZoneName,
        zoneName = zone.name,
        zoneIndex = data.zone,
    }
end

function QuestService.GetNextZone(data)
    local nextIndex = math.min(#Config.Zones, 1 + #data.quest.claimed + 1)
    return Config.Zones[nextIndex]
end

return QuestService
