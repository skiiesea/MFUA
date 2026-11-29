--[[
    GameService.luau
    -----------------------------------------------------------------------
    Оркестратор геймплея:
      * принимает remote-события клиента,
      * валидирует действия и кулдауны,
      * связывает RNG, инвентарь, экономику, квесты, гаражи и монетизацию,
      * отправляет снапшоты состояния и глобальные анонсы.

    Это единственное место, где меняются деньги/инвентарь по действиям игрока.
--]]

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local QuestData = require(Shared.QuestData)
local Util = require(Shared.Util)

local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local InventoryService = require(script.Parent.InventoryService)
local MonetizationService = require(script.Parent.MonetizationService)
local NPCService = require(script.Parent.NPCService)
local PlotService = require(script.Parent.PlotService)
local QuestService = require(script.Parent.QuestService)
local RNGService = require(script.Parent.RNGService)
local StateView = require(script.Parent.StateView)

local GameService = {}

local initialized = false
local actionBuckets = {}

local function notify(player, text, kind, title)
    Net.Get("Notify"):FireClient(player, {
        text = text,
        kind = kind or "info",
        title = title,
    })
end

local function throttled(player, action, seconds)
    local bucket = actionBuckets[player.UserId]
    if not bucket then
        bucket = {}
        actionBuckets[player.UserId] = bucket
    end

    local now = os.clock()
    local last = bucket[action]
    if last and now - last < seconds then
        return false
    end

    bucket[action] = now
    return true
end

local function registerSale(data, price, count)
    data.stats.totalSold = data.stats.totalSold + (count or 1)
    data.stats.totalEarned = data.stats.totalEarned + (price or 0)
end

local function notifyQuestReady(player, quest)
    if not quest then
        return
    end
    notify(
        player,
        "Заказ «" .. quest.title .. "» выполнен. Поговори с " .. QuestData.GetNpcName(quest.npc) .. ", чтобы забрать награду.",
        "quest",
        "Задание готово"
    )
end

local function npcPublic(npc)
    return {
        id = npc.id,
        name = npc.name,
        role = npc.role,
        color = npc.color,
    }
end

local function sendDialogue(player, npc, lines, actions, extra)
    local data = DataService.Get(player)
    if not data or not npc then
        return
    end

    local payload = {
        npc = npcPublic(npc),
        lines = lines,
        quest = QuestService.GetView(data),
        actions = actions or { accept = false, claim = false, close = true },
        zoneName = Config.Zones[data.zone] and Config.Zones[data.zone].name or "",
    }

    if extra then
        for key, value in pairs(extra) do
            payload[key] = value
        end
    end

    Net.Get("Dialogue"):FireClient(player, payload)
end

local function announceBlat(player, plate, result)
    if not Config.Features.GlobalAnnounces then
        return
    end

    Net.Get("Announce"):FireAllClients({
        kind = "blat",
        playerName = player.DisplayName,
        plate = plate,
        chance = result.chance,
        oneIn = result.oneIn,
    })
end

local function announceStory(player, text)
    if not Config.Features.GlobalAnnounces then
        return
    end

    Net.Get("Announce"):FireAllClients({
        kind = "story",
        playerName = player.DisplayName,
        text = text,
    })
end

local function handleRoll(player)
    local data = DataService.Get(player)
    if not data then
        return
    end
    if not throttled(player, "roll", 0.10) then
        return
    end

    local passes = MonetizationService.GetPasses(player)

    if InventoryService.IsFull(data) then
        if passes.autosell and data.settings.autoSell then
            local sold, total = InventoryService.SellJunk(data, passes)
            if #sold > 0 then
                EconomyService.AddMoney(data, total)
                registerSale(data, total, #sold)
                local soldReady = QuestService.Track(data, "sell", { count = #sold })
                DataService.MarkDirty(player)
                StateView.Push(player)
                notify(
                    player,
                    string.format("Инвентарь был полон: продано %d мусорных номеров за %s.", #sold, Util.FormatNumber(total)),
                    "info",
                    "Авто-продажа"
                )
                if soldReady then
                    notifyQuestReady(player, QuestService.GetActive(data))
                end
            else
                notify(player, "Инвентарь полон, а мусора для авто-продажи нет. Продай номер или прокачай слоты.", "error", "Нет места")
                return
            end
        else
            notify(player, "Инвентарь полон. Продай номера или прокачай слоты.", "error", "Нет места")
            return
        end
    end

    local result, reason, nextRollAt = RNGService.TryRoll(player, data, passes)

    if not result then
        if reason == "cooldown" then
            local remaining = math.max(0, (nextRollAt or 0) - workspace:GetServerTimeNow())
            notify(player, string.format("Генератор остывает: %.1f с", remaining), "warning", "Подожди")
        end
        return
    end

    local plate = result.plate
    local rarity = result.rarity

    data.stats.totalRolls = data.stats.totalRolls + 1
    plate.serial = data.stats.totalRolls
    data.stats.rarityCounts[plate.rarity] = (data.stats.rarityCounts[plate.rarity] or 0) + 1
    if plate.rarity == "blat" then
        data.stats.totalBlat = data.stats.totalBlat + 1
    end

    local previousBest = Config.Rarities[data.stats.bestRarity] or Config.Rarities.common
    local isNewBest = rarity.index > previousBest.index
    if isNewBest then
        data.stats.bestRarity = plate.rarity
    end

    local price = EconomyService.GetSellPrice(plate, data, passes)
    local autoSold = false
    local soldPrice = 0

    if passes.autosell and data.settings.autoSell and InventoryService.IsJunk(plate.rarity) then
        EconomyService.AddMoney(data, price)
        registerSale(data, price, 1)
        autoSold = true
        soldPrice = price
        QuestService.Track(data, "sell", { count = 1 })
    else
        local added = InventoryService.Add(data, plate)
        if not added then
            -- Защитный фолбэк: результат не должен потеряться из-за гонки.
            EconomyService.AddMoney(data, price)
            registerSale(data, price, 1)
            autoSold = true
            soldPrice = price
            notify(player, "Инвентарь переполнился: номер сразу продан за " .. Util.FormatNumber(price) .. ".", "warning", "Авто-продажа")
        end
    end

    local readyNow = QuestService.Track(data, "roll", { rarity = plate.rarity })
    DataService.MarkDirty(player)

    Net.Get("RollResult"):FireClient(player, {
        plate = plate,
        chance = result.chance,
        oneIn = result.oneIn,
        exactOneIn = result.exactOneIn,
        luck = result.luck,
        cooldown = result.cooldown,
        nextRollAt = result.nextRollAt,
        price = price,
        autoSold = autoSold,
        soldPrice = soldPrice,
        isNewBest = isNewBest,
        serial = plate.serial,
    })

    StateView.Push(player)

    if rarity.announce then
        announceBlat(player, plate, result)
    end

    if readyNow then
        notifyQuestReady(player, QuestService.GetActive(data))
    end
end

local function handleSell(player, plateId)
    local data = DataService.Get(player)
    if not data then
        return
    end
    if not throttled(player, "sell", 0.12) then
        return
    end

    local plate = InventoryService.Find(data, plateId)
    if not plate then
        notify(player, "Номер не найден в коллекции.", "error")
        return
    end

    local passes = MonetizationService.GetPasses(player)
    local price = EconomyService.GetSellPrice(plate, data, passes)

    if data.equipped.head == plateId then
        data.equipped.head = nil
        PlotService.ApplyHeadTag(player, nil, passes)
    end
    if data.equipped.wall == plateId then
        data.equipped.wall = nil
        PlotService.UpdateWall(player, nil, passes)
    end

    InventoryService.Remove(data, plateId)
    EconomyService.AddMoney(data, price)
    registerSale(data, price, 1)

    local readyNow = QuestService.Track(data, "sell", { count = 1 })
    DataService.MarkDirty(player)
    StateView.Push(player)

    notify(player, plate.code .. " продан за " .. Util.FormatNumber(price) .. " монет.", "success", "Продажа")

    if readyNow then
        notifyQuestReady(player, QuestService.GetActive(data))
    end
end

local function handleSellAll(player)
    local data = DataService.Get(player)
    if not data then
        return
    end
    if not throttled(player, "sellall", 0.5) then
        return
    end

    local passes = MonetizationService.GetPasses(player)
    local sold, total = InventoryService.SellJunk(data, passes)

    if #sold == 0 then
        notify(player, "Нечего продавать: мусорных номеров нет.", "warning", "Инвентарь")
        return
    end

    EconomyService.AddMoney(data, total)
    registerSale(data, total, #sold)

    local readyNow = QuestService.Track(data, "sell", { count = #sold })
    DataService.MarkDirty(player)
    StateView.Push(player)

    notify(
        player,
        string.format("Продано %d номеров за %s монет.", #sold, Util.FormatNumber(total)),
        "success",
        "Оптовая продажа"
    )

    if readyNow then
        notifyQuestReady(player, QuestService.GetActive(data))
    end
end

local function handleEquip(player, plateId, slot)
    local data = DataService.Get(player)
    if not data then
        return
    end
    if slot ~= "head" and slot ~= "wall" then
        return
    end
    if not throttled(player, "equip", 0.2) then
        return
    end

    local plate = InventoryService.Find(data, plateId)
    if not plate then
        notify(player, "Этот номер уже не в коллекции.", "error")
        return
    end

    local passes = MonetizationService.GetPasses(player)

    if slot == "head" then
        data.equipped.head = plateId
        PlotService.ApplyHeadTag(player, plate, passes)
        notify(player, plate.code .. " теперь над головой.", "success", "Экипировка")
    else
        if not PlotService.HasPlot(player) then
            PlotService.EnsurePlot(player, data, passes)
        end
        local ok = PlotService.UpdateWall(player, plate, passes)
        if not ok then
            notify(player, "Гараж не настроен: нет шаблона или свободного места.", "error", "Гараж")
            return
        end
        data.equipped.wall = plateId
        notify(player, plate.code .. " теперь на стене гаража.", "success", "Экипировка")
    end

    DataService.MarkDirty(player)
    StateView.Push(player)
end

local function handleUnequip(player, slot)
    local data = DataService.Get(player)
    if not data then
        return
    end
    if slot ~= "head" and slot ~= "wall" then
        return
    end
    if not throttled(player, "equip", 0.2) then
        return
    end

    data.equipped[slot] = nil
    local passes = MonetizationService.GetPasses(player)

    if slot == "head" then
        PlotService.ApplyHeadTag(player, nil, passes)
    else
        PlotService.UpdateWall(player, nil, passes)
    end

    DataService.MarkDirty(player)
    StateView.Push(player)
    notify(player, "Номер снят.", "info", "Экипировка")
end

local function upgradeError(reason, cost)
    if reason == "max_level" then
        return "Максимальный уровень уже достигнут."
    end
    if reason == "no_money" then
        return "Не хватает " .. Util.FormatNumber(cost or 0) .. " монет."
    end
    return "Не удалось купить улучшение."
end

local function handleBuyUpgrade(player, upgradeId)
    local data = DataService.Get(player)
    if not data then
        return
    end
    if type(upgradeId) ~= "string" then
        return
    end
    if not throttled(player, "upgrade", 0.4) then
        return
    end

    local ok, levelOrReason, cost = EconomyService.BuyUpgrade(data, upgradeId)
    if not ok then
        notify(player, upgradeError(levelOrReason, cost), "warning", "Прокачка")
        return
    end

    local upgrade = Config.Upgrades[upgradeId]
    local readyNow = QuestService.Track(data, "upgrade", {
        upgrade = upgradeId,
        level = levelOrReason,
    })

    DataService.MarkDirty(player)
    StateView.Push(player)

    notify(
        player,
        string.format("%s: уровень %d. Потрачено %s монет.", upgrade.name, levelOrReason, Util.FormatNumber(cost)),
        "success",
        "Улучшение куплено"
    )

    if readyNow then
        notifyQuestReady(player, QuestService.GetActive(data))
    end
end

local function handleSetAutoSell(player, enabled)
    local data = DataService.Get(player)
    if not data then
        return
    end

    local passes = MonetizationService.GetPasses(player)
    if not passes.autosell then
        notify(player, "Авто-продажа доступна с геймпассом «Авто-продажа мусора».", "warning", "Геймпасс")
        return
    end

    data.settings.autoSell = enabled == true
    DataService.MarkDirty(player)
    StateView.Push(player)
end

local function handleSetEffects(player, enabled)
    local data = DataService.Get(player)
    if not data then
        return
    end
    data.settings.effects = enabled ~= false
    DataService.MarkDirty(player)
    StateView.Push(player)
end

local function handleAcceptQuest(player)
    local data = DataService.Get(player)
    if not data then
        return
    end
    if not throttled(player, "quest", 0.5) then
        return
    end

    local quest = QuestService.GetActive(data)
    if not quest then
        notify(player, "Все заказы уже выполнены. Теперь твоя цель — коллекция.", "info", "Сюжет")
        return
    end
    if data.quest.accepted then
        notify(player, "Этот заказ уже взят.", "info", "Сюжет")
        return
    end
    if not NPCService.IsPlayerNear(player, quest.npc, 30) then
        notify(player, "Подойди к NPC, чтобы взять заказ.", "warning", "Слишком далеко")
        return
    end

    local accepted = QuestService.Accept(data)
    if not accepted then
        notify(player, "Не удалось взять заказ.", "error")
        return
    end

    DataService.MarkDirty(player)
    StateView.Push(player)
    GameService.ShowDialogue(player, quest.npc)
end

local function handleClaimQuest(player)
    local data = DataService.Get(player)
    if not data then
        return
    end
    if not throttled(player, "quest", 0.5) then
        return
    end

    local quest = QuestService.GetActive(data)
    if not quest then
        notify(player, "Все заказы выполнены.", "info", "Сюжет")
        return
    end
    if not data.quest.accepted then
        notify(player, "Сначала возьми заказ у NPC.", "warning", "Сюжет")
        return
    end
    if not QuestService.IsReady(data) then
        notify(player, "Условия заказа ещё не выполнены.", "warning", "Сюжет")
        return
    end
    if not NPCService.IsPlayerNear(player, quest.npc, 35) then
        notify(player, "Подойди к NPC, чтобы забрать награду.", "warning", "Слишком далеко")
        return
    end

    local claimed = QuestService.Claim(data)
    if not claimed then
        notify(player, "Не удалось забрать награду.", "error")
        return
    end

    DataService.MarkDirty(player)
    StateView.Push(player)

    local npc = QuestData.NPCs[claimed.npc]
    local lines = table.clone(claimed.dialogue.claimed)
    local rewardLine = "Награда: " .. Util.FormatNumber(claimed.reward) .. " монет."
    local unlockedZone = claimed.unlockZoneIndex and Config.Zones[claimed.unlockZoneIndex]
    if unlockedZone then
        rewardLine = rewardLine .. " Новая локация: " .. unlockedZone.name .. "."
    end
    table.insert(lines, rewardLine)

    sendDialogue(player, npc, lines, {
        accept = false,
        claim = false,
        close = true,
    }, {
        completed = {
            title = claimed.title,
            reward = claimed.reward,
        },
    })

    notify(player, "Награда: +" .. Util.FormatNumber(claimed.reward) .. " монет.", "success", "Заказ сдан")

    if claimed.id == QuestData.Quests[#QuestData.Quests].id then
        announceStory(player, "прошёл сюжет и вошёл в клуб блатных номеров!")
    end
end

local function handlePromptGamepass(player, passKey)
    if type(passKey) ~= "string" then
        return
    end
    if not throttled(player, "prompt", 0.6) then
        return
    end

    local ok, errorMessage = MonetizationService.PromptGamepass(player, passKey)
    if not ok then
        notify(player, errorMessage, "warning", "Магазин")
    end
end

local function handlePromptProduct(player, productKey)
    if type(productKey) ~= "string" then
        return
    end
    if not throttled(player, "prompt", 0.6) then
        return
    end

    local ok, errorMessage = MonetizationService.PromptProduct(player, productKey)
    if not ok then
        notify(player, errorMessage, "warning", "Магазин")
    end
end

local function handleTeleport(player, destination)
    if destination ~= "garage" and destination ~= "lobby" then
        return
    end
    if not throttled(player, "teleport", 1) then
        return
    end

    local ok, errorMessage = PlotService.Teleport(player, destination)
    if not ok then
        notify(player, errorMessage or "Телепорт недоступен.", "warning", "Гараж")
    end
end

local function handleFinishTutorial(player)
    local data = DataService.Get(player)
    if not data then
        return
    end
    if not data.flags.tutorialDone then
        data.flags.tutorialDone = true
        DataService.MarkDirty(player)
        StateView.Push(player)
    end
end

function GameService.ShowDialogue(player, npcId)
    local data = DataService.Get(player)
    if not data then
        return
    end

    local npc = QuestData.NPCs[npcId]
    if not npc then
        return
    end

    local quest = QuestService.GetActive(data)
    local lines = {}
    local actions = {
        accept = false,
        claim = false,
        close = true,
        sellAll = npcId == "baryga",
    }

    if not quest then
        lines = table.clone(QuestData.FinaleLines)
    elseif quest.npc == npcId then
        if not data.quest.accepted then
            lines = table.clone(quest.dialogue.intro)
            actions.accept = true
        elseif QuestService.IsReady(data) then
            lines = table.clone(quest.dialogue.ready)
            actions.claim = true
        else
            lines = table.clone(quest.dialogue.active)
            table.insert(lines, string.format("Прогресс: %d / %d.", data.quest.progress, quest.goal))
        end
    else
        lines = table.clone(npc.idle or {})
        table.insert(lines, string.format("Сейчас твой заказ у %s: «%s».", QuestData.GetNpcName(quest.npc), quest.title))
    end

    sendDialogue(player, npc, lines, actions)
end

function GameService.OnPlayerReady(player)
    local data = DataService.Get(player)
    if not data then
        return
    end

    local passes = MonetizationService.GetPasses(player)
    PlotService.EnsurePlot(player, data, passes)
    PlotService.RefreshCharacter(player, data, passes)
    StateView.Push(player)

    notify(player, "Крути генератор, продавай номера и выполняй заказы NPC.", "info", "Добро пожаловать")
end

function GameService.OnCharacterAdded(player, character)
    task.spawn(function()
        task.wait(0.4)
        if player.Character ~= character then
            return
        end
        local data = DataService.Get(player)
        if not data then
            return
        end
        PlotService.RefreshCharacter(player, data, MonetizationService.GetPasses(player))
    end)
end

function GameService.OnPlayerRemoving(player)
    RNGService.ClearPlayer(player)
    PlotService.Release(player)
    MonetizationService.ClearPlayer(player)
    actionBuckets[player.UserId] = nil

    task.spawn(function()
        DataService.Release(player)
    end)
end

local function prunePurchases(data)
    local count = 0
    for _ in pairs(data.purchases) do
        count = count + 1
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
        if not oldestId then
            break
        end
        data.purchases[oldestId] = nil
        count = count - 1
    end
end

function GameService.ProcessReceipt(receipt)
    local player = Players:GetPlayerByUserId(receipt.PlayerId)
    if not player then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    local data = DataService.Get(player)
    if not data then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    local productKey, product = MonetizationService.GetProductByProductId(receipt.ProductId)
    if not product then
        warn("[GameService] Получен чек для неизвестного product ID: " .. tostring(receipt.ProductId))
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    if data.purchases[receipt.PurchaseId] then
        return Enum.ProductPurchaseDecision.PurchaseGranted
    end

    if product.kind == "cash" then
        EconomyService.AddMoney(data, product.amount)
        notify(player, "Зачислено " .. Util.FormatNumber(product.amount) .. " монет.", "success", "Покупка")
    elseif product.kind == "boost" then
        local now = os.time()
        local current = math.max(now, data.boosts.megaLuckUntil or 0)
        local limit = now + Config.Luck.MegaPotion.MaxStackSeconds
        data.boosts.megaLuckUntil = math.min(limit, current + product.duration)
        notify(player, "Мега-удача активна " .. Util.FormatDuration(product.duration) .. ".", "success", "Покупка")
    else
        warn("[GameService] Неизвестный тип товара: " .. tostring(product.kind))
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    data.purchases[receipt.PurchaseId] = os.time()
    prunePurchases(data)

    DataService.MarkDirty(player)
    DataService.Save(player, true)
    StateView.Push(player)

    return Enum.ProductPurchaseDecision.PurchaseGranted
end

function GameService.Init()
    if initialized then
        return
    end
    initialized = true

    Net.Get("GetState").OnServerInvoke = function(player)
        if not throttled(player, "state", 0.2) then
            return nil
        end
        local ok, snapshot = pcall(StateView.Build, player)
        if ok then
            return snapshot
        end
        warn("[GameService] StateView.Build упал: " .. tostring(snapshot))
        return nil
    end

    Net.Get("Roll").OnServerEvent:Connect(function(player)
        local ok, errorMessage = pcall(handleRoll, player)
        if not ok then
            warn("[GameService] Roll: " .. tostring(errorMessage))
        end
    end)

    Net.Get("Sell").OnServerEvent:Connect(function(player, plateId)
        local ok, errorMessage = pcall(handleSell, player, plateId)
        if not ok then
            warn("[GameService] Sell: " .. tostring(errorMessage))
        end
    end)

    Net.Get("SellAll").OnServerEvent:Connect(function(player)
        local ok, errorMessage = pcall(handleSellAll, player)
        if not ok then
            warn("[GameService] SellAll: " .. tostring(errorMessage))
        end
    end)

    Net.Get("Equip").OnServerEvent:Connect(function(player, plateId, slot)
        local ok, errorMessage = pcall(handleEquip, player, plateId, slot)
        if not ok then
            warn("[GameService] Equip: " .. tostring(errorMessage))
        end
    end)

    Net.Get("Unequip").OnServerEvent:Connect(function(player, slot)
        local ok, errorMessage = pcall(handleUnequip, player, slot)
        if not ok then
            warn("[GameService] Unequip: " .. tostring(errorMessage))
        end
    end)

    Net.Get("BuyUpgrade").OnServerEvent:Connect(function(player, upgradeId)
        local ok, errorMessage = pcall(handleBuyUpgrade, player, upgradeId)
        if not ok then
            warn("[GameService] BuyUpgrade: " .. tostring(errorMessage))
        end
    end)

    Net.Get("SetAutoSell").OnServerEvent:Connect(function(player, enabled)
        local ok, errorMessage = pcall(handleSetAutoSell, player, enabled)
        if not ok then
            warn("[GameService] SetAutoSell: " .. tostring(errorMessage))
        end
    end)

    Net.Get("SetEffects").OnServerEvent:Connect(function(player, enabled)
        local ok, errorMessage = pcall(handleSetEffects, player, enabled)
        if not ok then
            warn("[GameService] SetEffects: " .. tostring(errorMessage))
        end
    end)

    Net.Get("AcceptQuest").OnServerEvent:Connect(function(player)
        local ok, errorMessage = pcall(handleAcceptQuest, player)
        if not ok then
            warn("[GameService] AcceptQuest: " .. tostring(errorMessage))
        end
    end)

    Net.Get("ClaimQuest").OnServerEvent:Connect(function(player)
        local ok, errorMessage = pcall(handleClaimQuest, player)
        if not ok then
            warn("[GameService] ClaimQuest: " .. tostring(errorMessage))
        end
    end)

    Net.Get("PromptGamepass").OnServerEvent:Connect(function(player, passKey)
        local ok, errorMessage = pcall(handlePromptGamepass, player, passKey)
        if not ok then
            warn("[GameService] PromptGamepass: " .. tostring(errorMessage))
        end
    end)

    Net.Get("PromptProduct").OnServerEvent:Connect(function(player, productKey)
        local ok, errorMessage = pcall(handlePromptProduct, player, productKey)
        if not ok then
            warn("[GameService] PromptProduct: " .. tostring(errorMessage))
        end
    end)

    Net.Get("Teleport").OnServerEvent:Connect(function(player, destination)
        local ok, errorMessage = pcall(handleTeleport, player, destination)
        if not ok then
            warn("[GameService] Teleport: " .. tostring(errorMessage))
        end
    end)

    Net.Get("FinishTutorial").OnServerEvent:Connect(function(player)
        local ok, errorMessage = pcall(handleFinishTutorial, player)
        if not ok then
            warn("[GameService] FinishTutorial: " .. tostring(errorMessage))
        end
    end)

    MarketplaceService.ProcessReceipt = function(receipt)
        return GameService.ProcessReceipt(receipt)
    end

    MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
        if not player or not purchased then
            return
        end
        local passKey = MonetizationService.GetGamepassKeyById(passId)
        if not passKey then
            return
        end

        -- Оптимистично включаем пасс, затем уточняем владение у Roblox.
        MonetizationService.GetPasses(player)[passKey] = true
        local data = DataService.Get(player)
        if data then
            PlotService.RefreshCharacter(player, data, MonetizationService.GetPasses(player))
            StateView.Push(player)
        end
        notify(player, Config.Gamepasses[passKey].name .. " активирован. Спасибо!", "success", "Покупка")

        task.spawn(function()
            MonetizationService.RefreshPasses(player)
            if data then
                PlotService.RefreshCharacter(player, data, MonetizationService.GetPasses(player))
                StateView.Push(player)
            end
        end)
    end)

    print("[GameService] Инициализирован. Версия " .. Config.Meta.Version)
end

return GameService
