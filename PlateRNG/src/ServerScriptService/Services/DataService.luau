--[[
    DataService.luau
    -----------------------------------------------------------------------
    Загрузка, миграция, автосохранение и очистка профилей.

    Схема профиля версионируется. Все значения проходят санитизацию:
    битые/подделанные данные не должны ломать сервер.

    ВАЖНО: перед публикацией включите Studio → Game Settings → Security →
    Enable Studio Access to API Services, иначе DataStore работает только
    в mock-режиме внутри Studio.
--]]

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local QuestData = require(Shared.QuestData)

local DataService = {}

local PROFILE_VERSION = 1

local profiles = {}   -- [userId] = { data, dirty, mock, saving, loadedAt }
local loading = {}    -- [userId] = true
local sessionId = Util.GenerateId("server")
local warnedMock = false

local store = nil
do
    local ok, result = pcall(function()
        return DataStoreService:GetDataStore(Config.Meta.DataStoreName, Config.Meta.DataStoreScope)
    end)
    if ok then
        store = result
    else
        warn("[DataService] Не удалось получить DataStore: " .. tostring(result))
    end
end

local function defaultRarityCounts()
    local counts = {}
    for _, rarityId in ipairs(Config.RarityOrder) do
        counts[rarityId] = 0
    end
    return counts
end

local function newProfile()
    return {
        version = PROFILE_VERSION,
        money = Config.Player.StartingMoney,
        luckLevel = 0,
        speedLevel = 0,
        slotLevel = 0,
        inventory = {},
        equipped = {
            head = nil,
            wall = nil,
        },
        stats = {
            totalRolls = 0,
            totalSold = 0,
            totalEarned = 0,
            totalSpent = 0,
            rarityCounts = defaultRarityCounts(),
            bestRarity = "common",
            totalBlat = 0,
            questsCompleted = 0,
            startedAt = os.time(),
        },
        quest = {
            index = 1,
            accepted = false,
            progress = 0,
            claimed = {},
        },
        zone = Config.Player.StartingZone,
        settings = {
            autoSell = false,
            effects = true,
        },
        flags = {
            tutorialDone = false,
        },
        boosts = {
            megaLuckUntil = 0,
        },
        purchases = {},
        _meta = {
            created = os.time(),
            savedAt = 0,
            session = "",
        },
    }
end

local function clampNumber(value, minValue, maxValue, fallback)
    local number = tonumber(value)
    if not number or number ~= number then
        return fallback
    end
    if number < minValue then
        return minValue
    end
    if number > maxValue then
        return maxValue
    end
    return number
end

local function sanitizePlate(raw)
    if type(raw) ~= "table" then
        return nil
    end
    if type(raw.id) ~= "string" or type(raw.main) ~= "string" or type(raw.region) ~= "string" then
        return nil
    end
    if not Config.Rarities[raw.rarity] then
        return nil
    end

    return {
        id = raw.id,
        main = string.sub(raw.main, 1, 32),
        region = string.sub(raw.region, 1, 8),
        code = string.sub(type(raw.code) == "string" and raw.code or (raw.main .. " " .. raw.region), 1, 48),
        rarity = raw.rarity,
        rolledAt = clampNumber(raw.rolledAt, 0, os.time() + 86400, os.time()),
        flavor = type(raw.flavor) == "string" and string.sub(raw.flavor, 1, 64) or nil,
    }
end

local function sanitizeProfile(raw)
    local data = newProfile()
    if type(raw) ~= "table" then
        return data
    end

    data.version = PROFILE_VERSION
    data.money = clampNumber(raw.money, 0, Config.Player.MaxMoney, Config.Player.StartingMoney)
    data.luckLevel = Util.ClampInt(raw.luckLevel, 0, Config.Upgrades.luck.maxLevel, 0)
    data.speedLevel = Util.ClampInt(raw.speedLevel, 0, Config.Upgrades.speed.maxLevel, 0)
    data.slotLevel = Util.ClampInt(raw.slotLevel, 0, Config.Upgrades.slots.maxLevel, 0)
    data.zone = Util.ClampInt(raw.zone, 1, #Config.Zones, Config.Player.StartingZone)

    -- Инвентарь
    local seen = {}
    if type(raw.inventory) == "table" then
        for _, rawPlate in ipairs(raw.inventory) do
            local plate = sanitizePlate(rawPlate)
            if plate and not seen[plate.id] then
                seen[plate.id] = true
                table.insert(data.inventory, plate)
            end
            if #data.inventory >= Config.Meta.MaxInventoryHardCap then
                break
            end
        end
    end

    -- Надетые номера проверяем по фактическому инвентарю
    local equipped = type(raw.equipped) == "table" and raw.equipped or {}
    data.equipped.head = nil
    data.equipped.wall = nil
    if type(equipped.head) == "string" and seen[equipped.head] then
        data.equipped.head = equipped.head
    end
    if type(equipped.wall) == "string" and seen[equipped.wall] then
        data.equipped.wall = equipped.wall
    end

    -- Статистика
    if type(raw.stats) == "table" then
        data.stats.totalRolls = Util.ClampInt(raw.stats.totalRolls, 0, 1e9, 0)
        data.stats.totalSold = Util.ClampInt(raw.stats.totalSold, 0, 1e9, 0)
        data.stats.totalEarned = clampNumber(raw.stats.totalEarned, 0, Config.Player.MaxMoney, 0)
        data.stats.totalSpent = clampNumber(raw.stats.totalSpent, 0, Config.Player.MaxMoney, 0)
        data.stats.totalBlat = Util.ClampInt(raw.stats.totalBlat, 0, 1e9, 0)
        data.stats.questsCompleted = Util.ClampInt(raw.stats.questsCompleted, 0, #QuestData.Quests, 0)
        data.stats.startedAt = clampNumber(raw.stats.startedAt, 0, os.time() + 86400, os.time())
        if Config.Rarities[raw.stats.bestRarity] then
            data.stats.bestRarity = raw.stats.bestRarity
        end
        if type(raw.stats.rarityCounts) == "table" then
            for _, rarityId in ipairs(Config.RarityOrder) do
                data.stats.rarityCounts[rarityId] = Util.ClampInt(raw.stats.rarityCounts[rarityId], 0, 1e9, 0)
            end
        end
    end

    -- Квесты
    if type(raw.quest) == "table" then
        local maxIndex = #QuestData.Quests + 1
        data.quest.index = Util.ClampInt(raw.quest.index, 1, maxIndex, 1)
        data.quest.accepted = raw.quest.accepted == true
        if data.quest.index > #QuestData.Quests then
            data.quest.accepted = false
            data.quest.progress = 0
        end

        local quest = QuestData.Quests[data.quest.index]
        local maxGoal = quest and quest.goal or 0
        data.quest.progress = Util.ClampInt(raw.quest.progress, 0, math.max(1, maxGoal), 0)

        if type(raw.quest.claimed) == "table" then
            local known = {}
            for _, questEntry in ipairs(QuestData.Quests) do
                known[questEntry.id] = true
            end
            local seenClaims = {}
            for _, questId in ipairs(raw.quest.claimed) do
                if type(questId) == "string" and known[questId] and not seenClaims[questId] then
                    seenClaims[questId] = true
                    table.insert(data.quest.claimed, questId)
                end
            end
        end
    end

    -- Настройки и флаги
    if type(raw.settings) == "table" then
        data.settings.autoSell = raw.settings.autoSell == true
        data.settings.effects = raw.settings.effects ~= false
    end
    if type(raw.flags) == "table" then
        data.flags.tutorialDone = raw.flags.tutorialDone == true
    end

    -- Бусты
    if type(raw.boosts) == "table" then
        data.boosts.megaLuckUntil = clampNumber(
            raw.boosts.megaLuckUntil,
            0,
            os.time() + Config.Luck.MegaPotion.MaxStackSeconds,
            0
        )
    end

    -- История покупок (идемпотентность ProcessReceipt)
    if type(raw.purchases) == "table" then
        local count = 0
        for purchaseId, purchasedAt in pairs(raw.purchases) do
            if type(purchaseId) == "string" and type(purchasedAt) == "number" then
                data.purchases[purchaseId] = purchasedAt
                count = count + 1
            end
        end
        while count > 60 do
            local oldestId = nil
            local oldestTime = math.huge
            for purchaseId, purchasedAt in pairs(data.purchases) do
                if purchasedAt < oldestTime then
                    oldestId = purchaseId
                    oldestTime = purchasedAt
                end
            end
            if oldestId then
                data.purchases[oldestId] = nil
                count = count - 1
            else
                break
            end
        end
    end

    if type(raw._meta) == "table" then
        data._meta.created = clampNumber(raw._meta.created, 0, os.time() + 86400, os.time())
    end

    return data
end

local function loadWithRetries(key)
    if not store then
        return false, "no_store"
    end

    local attempts = Config.Meta.SaveAttempts
    if RunService:IsStudio() then
        attempts = 1
    end

    local lastError
    for attempt = 1, attempts do
        local ok, result = pcall(function()
            return store:GetAsync(key)
        end)
        if ok then
            return true, result
        end
        lastError = result
        if attempt < attempts then
            task.wait(Config.Meta.SaveRetryDelay * attempt)
        end
    end
    return false, lastError
end

function DataService.KeyFor(player)
    return "u_" .. tostring(player.UserId)
end

function DataService.Load(player)
    local userId = player.UserId

    local existing = profiles[userId]
    if existing then
        return existing.data
    end

    if loading[userId] then
        local waited = 0
        while loading[userId] and waited < 30 do
            task.wait(0.2)
            waited = waited + 0.2
        end
        local waitedProfile = profiles[userId]
        return waitedProfile and waitedProfile.data or nil
    end

    loading[userId] = true
    local key = DataService.KeyFor(player)
    local raw = nil
    local mock = false

    if store then
        local ok, result = loadWithRetries(key)
        if ok then
            raw = result
        elseif RunService:IsStudio() and Config.Meta.AllowMockDataStoreInStudio then
            mock = true
            if not warnedMock then
                warnedMock = true
                warn("[DataService] DataStore недоступен. Включи Game Settings → Security → Enable Studio Access to API Services. Сейчас включён mock-режим (без сохранения).")
            end
        else
            loading[userId] = nil
            player:Kick("Не удалось загрузить сохранение. Зайди ещё раз через минуту.")
            return nil
        end
    else
        if RunService:IsStudio() and Config.Meta.AllowMockDataStoreInStudio then
            mock = true
        else
            loading[userId] = nil
            player:Kick("Сохранения временно недоступны. Попробуй позже.")
            return nil
        end
    end

    local data = sanitizeProfile(raw)
    profiles[userId] = {
        data = data,
        dirty = false,
        mock = mock,
        saving = false,
        loadedAt = os.time(),
    }

    loading[userId] = nil
    return data
end

function DataService.Get(player)
    local profile = profiles[player.UserId]
    if profile then
        return profile.data
    end
    return nil
end

function DataService.IsLoaded(player)
    return profiles[player.UserId] ~= nil
end

function DataService.IsMock(player)
    local profile = profiles[player.UserId]
    return profile ~= nil and profile.mock == true
end

function DataService.MarkDirty(player)
    local profile = profiles[player.UserId]
    if profile then
        profile.dirty = true
    end
end

function DataService.Save(player, force)
    local profile = profiles[player.UserId]
    if not profile then
        return false
    end

    if profile.mock then
        profile.dirty = false
        return true
    end

    if not store then
        return false
    end

    if profile.saving then
        return false
    end

    if not profile.dirty and not force then
        return true
    end

    profile.saving = true

    local payload = Util.DeepCopy(profile.data)
    payload.version = PROFILE_VERSION
    payload._session = sessionId
    payload._savedAt = os.time()
    payload._meta = payload._meta or {}
    payload._meta.savedAt = os.time()
    payload._meta.session = sessionId

    local ok = false
    local lastError = nil

    for attempt = 1, Config.Meta.SaveAttempts do
        local success, result = pcall(function()
            return store:UpdateAsync(DataService.KeyFor(player), function(oldData)
                if type(oldData) == "table"
                    and type(oldData._session) == "string"
                    and oldData._session ~= sessionId
                    and type(oldData._savedAt) == "number"
                    and oldData._savedAt > profile.loadedAt
                then
                    -- Другая сессия сохранилась позже нашей загрузки: не затираем.
                    return nil
                end
                return payload
            end)
        end)

        if success then
            if result == nil then
                lastError = "session_conflict"
                break
            end
            ok = true
            break
        end

        lastError = result
        if attempt < Config.Meta.SaveAttempts then
            task.wait(Config.Meta.SaveRetryDelay * attempt)
        end
    end

    profile.saving = false

    if ok then
        profile.dirty = false
        profile.lastSave = os.time()
    else
        warn("[DataService] Не удалось сохранить " .. player.Name .. ": " .. tostring(lastError))
    end

    return ok
end

function DataService.Release(player)
    local profile = profiles[player.UserId]
    if not profile then
        return
    end

    -- Даём текущему автосейву завершиться, чтобы не потерять последние изменения.
    local waited = 0
    while profile.saving and waited < 8 do
        task.wait(0.25)
        waited = waited + 0.25
    end

    DataService.Save(player, true)
    profiles[player.UserId] = nil
    loading[player.UserId] = nil
end

function DataService.SaveAll()
    for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
        if profiles[player.UserId] then
            local currentPlayer = player
            task.spawn(function()
                DataService.Save(currentPlayer, true)
            end)
        end
    end
end

return DataService
