--[[
    ScreenRoot.luau
    -----------------------------------------------------------------------
    Собирает весь клиентский интерфейс кодом:
      * HUD с деньгами, удачей и навигацией,
      * центральный генератор с кулдауном,
      * трекер текущего заказа,
      * модальные окна (регистрируются во вьюхах),
      * настройки, обучение и экран загрузки.

    Не требует ручной сборки GUI в Explorer.
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Util = require(Shared.Util)

local GameState = require(script.Parent.Parent.Controllers.GameState)
local Effects = require(script.Parent.Parent.Controllers.Effects)
local InventoryView = require(script.Parent.InventoryView)
local Notifications = require(script.Parent.Notifications)
local QuestView = require(script.Parent.QuestView)
local RollReveal = require(script.Parent.RollReveal)
local ShopView = require(script.Parent.ShopView)
local Theme = require(script.Parent.Theme)
local UIRouter = require(script.Parent.UIRouter)
local Widgets = require(script.Parent.Widgets)

local ScreenRoot = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screenGui = nil
local isMobile = false
local viewport = Vector2.new(1280, 720)

local loadingLayer = nil
local loadingHint = nil
local loadingDots = nil

local brandSubtitle = nil
local moneyValue = nil
local luckValue = nil
local moneyChip = nil
local luckChip = nil

local rollPanel = nil
local zoneSubtitle = nil
local blatChanceLabel = nil
local oddsOneInLabel = nil
local oddsLuckLabel = nil
local cooldownLabel = nil
local cooldownFill = nil
local rollButton = nil
local rollPending = false
local lastCooldownBucket = nil

local questTracker = nil
local trackerTitle = nil
local trackerMeta = nil
local trackerFill = nil

local settingsPanel = nil
local settingsEffectsButton = nil
local settingsAutoSellButton = nil

local tutorialLayer = nil
local tutorialShown = false

local modalLayer = nil
local panelHost = nil

local lastState = nil

local function attemptRoll()
    local state = lastState
    if not state or rollPending then
        return
    end
    if RollReveal.IsOpen() then
        return
    end

    local remaining = math.max(0, (state.nextRollAt or 0) - workspace:GetServerTimeNow())
    if remaining > 0.05 then
        Notifications.Push({
            kind = "warning",
            title = "ГЕНЕРАТОР",
            text = string.format("Ещё остывает: %.1f с.", remaining),
        })
        return
    end

    rollPending = true
    Widgets.PlayUiSound(Config.Client.Sounds.roll, 0.35)
    Net.Get("Roll"):FireServer()

    task.delay(1, function()
        rollPending = false
    end)
end

local function hideSettings()
    if settingsPanel then
        settingsPanel.Visible = false
    end
end

local function showSettings()
    if not settingsPanel then
        return
    end
    settingsPanel.Visible = not settingsPanel.Visible
end

local function refreshSettings(state)
    if not state then
        return
    end

    if settingsEffectsButton then
        settingsEffectsButton.Text = "ЭФФЕКТЫ: " .. (state.settings.effects and "ВКЛ" or "ВЫКЛ")
    end

    if settingsAutoSellButton then
        if not state.passes.autosell then
            settingsAutoSellButton.Text = "АВТО-ПРОДАЖА: НУЖЕН ПАСС"
            Widgets.SetButtonEnabled(settingsAutoSellButton, false)
        else
            settingsAutoSellButton.Text = "АВТО-ПРОДАЖА: " .. (state.settings.autoSell and "ВКЛ" or "ВЫКЛ")
            Widgets.SetButtonEnabled(settingsAutoSellButton, true)
        end
    end
end

local function updateQuestTracker(state)
    if not questTracker then
        return
    end

    local quest = state.quest
    trackerTitle.Text = quest.title or "Сюжет пройден"

    if quest.index > quest.total then
        trackerMeta.Text = "ВСЕ ЗАКАЗЫ ВЫПОЛНЕНЫ"
        trackerFill.Size = UDim2.fromScale(1, 1)
    else
        trackerMeta.Text = string.upper(quest.npcName or "NPC") .. "  •  " .. quest.progress .. " / " .. quest.goal
        trackerFill.Size = UDim2.fromScale(math.clamp(quest.progress / math.max(quest.goal, 1), 0, 1), 1)
    end
end

local function updateBoostSubtitle(state)
    if not zoneSubtitle then
        return
    end

    local zoneName = state.zone and state.zone.name or "Гараж"
    local boostText = ""

    if state.boost and state.boost.active then
        local elapsed = math.max(0, workspace:GetServerTimeNow() - (state.serverTime or 0))
        local remaining = math.max(0, (state.boost.secondsLeft or 0) - elapsed)
        if remaining > 0 then
            boostText = "  •  МЕГА-УДАЧА " .. Util.FormatClock(remaining)
        end
    end

    zoneSubtitle.Text = zoneName .. "  •  УДАЧА x" .. string.format("%.2f", state.luck or 1) .. boostText
end

local function applyState(state)
    if not state then
        return
    end

    lastState = state
    lastCooldownBucket = nil

    if loadingLayer then
        loadingLayer.Visible = false
    end

    if moneyValue then
        moneyValue.Text = Util.FormatNumber(state.money)
    end
    if luckValue then
        luckValue.Text = string.format("x%.2f", state.luck or 1)
    end
    if brandSubtitle then
        brandSubtitle.Text = string.upper(state.zone and state.zone.name or "ГАРАЖ") .. "  •  ЛИЦЕНЗИОННЫЙ RNG"
    end

    local blatOdds = state.odds and state.odds.blat
    if blatChanceLabel and blatOdds then
        blatChanceLabel.Text = "БЛАТ " .. Util.FormatPercent(blatOdds.chance)
    end
    if oddsOneInLabel and blatOdds then
        oddsOneInLabel.Text = "1 К " .. tostring(blatOdds.oneIn)
    end
    if oddsLuckLabel then
        oddsLuckLabel.Text = "УДАЧА x" .. string.format("%.2f", state.luck or 1)
    end

    updateBoostSubtitle(state)
    updateQuestTracker(state)
    refreshSettings(state)

    if state.settings then
        Effects.SetEnabled(state.settings.effects ~= false)
    end

    if not state.tutorialDone and not tutorialShown then
        task.delay(0.7, function()
            if tutorialLayer and not tutorialShown and lastState and not lastState.tutorialDone then
                tutorialShown = true
                tutorialLayer.Visible = true
            end
        end)
    end
end

local function createHud()
    local isShort = isMobile and viewport.X > viewport.Y
    local brandWidth = isMobile and (isShort and 250 or viewport.X - 24) or 250

    local brand = Theme.Create("Frame", {
        Parent = screenGui,
        Size = UDim2.fromOffset(brandWidth, 48),
        Position = UDim2.fromOffset(isMobile and 12 or 18, isMobile and 10 or 14),
        BackgroundTransparency = 1,
        ZIndex = 5,
    })

    Widgets.Label(brand, {
        Size = UDim2.new(1, 0, 0, isMobile and 24 or 28),
        Text = string.upper(Config.Meta.GameName),
        Font = Theme.Fonts.black,
        TextSize = isMobile and 17 or 22,
        Color = Theme.Colors.accent,
        TextTruncate = Enum.TextTruncate.AtEnd,
        zIndex = 6,
    })

    brandSubtitle = Widgets.Label(brand, {
        Size = UDim2.new(1, 0, 0, 14),
        Position = UDim2.fromOffset(0, isMobile and 26 or 30),
        Text = "ЛИЦЕНЗИОННЫЙ RNG",
        Font = Theme.Fonts.bold,
        TextSize = 8,
        Color = Theme.Colors.textMuted,
        TextTruncate = Enum.TextTruncate.AtEnd,
        zIndex = 6,
    })

    local chipsWidth
    local chipsX
    local chipsY
    local chipWidth

    if isMobile and isShort then
        chipWidth = math.max(96, math.floor((viewport.X - 390) / 2))
        chipsWidth = chipWidth * 2 + 8
        chipsX = 270
        chipsY = 10
    elseif isMobile then
        chipWidth = math.floor((viewport.X - 40) / 2)
        chipsWidth = viewport.X - 24
        chipsX = 12
        chipsY = 56
    else
        chipWidth = 136
        chipsWidth = 282
        chipsX = 276
        chipsY = 18
    end

    local chips = Theme.Create("Frame", {
        Parent = screenGui,
        Size = UDim2.fromOffset(chipsWidth, 46),
        Position = UDim2.fromOffset(chipsX, chipsY),
        BackgroundTransparency = 1,
        ZIndex = 5,
    })

    local chipLayout = Instance.new("UIListLayout")
    chipLayout.FillDirection = Enum.FillDirection.Horizontal
    chipLayout.Padding = UDim.new(0, 8)
    chipLayout.SortOrder = Enum.SortOrder.LayoutOrder
    chipLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    chipLayout.Parent = chips

    moneyChip, moneyValue = Widgets.Chip(chips, {
        caption = "МОНЕТЫ",
        value = "0",
        width = chipWidth,
        height = 46,
        accent = Theme.Colors.accent,
        valueColor = Theme.Colors.text,
        fontSize = 14,
    })

    luckChip, luckValue = Widgets.Chip(chips, {
        caption = "УДАЧА",
        value = "x1.00",
        width = chipWidth,
        height = 46,
        accent = Theme.Colors.green,
        valueColor = Theme.Colors.green,
        fontSize = 14,
    })

    if isMobile then
        local navItems = {
            { text = "ИНВЕНТАРЬ", short = "СКЛАД", action = function() UIRouter.Open("inventory") end },
            { text = "МАГАЗИН", short = "МАГАЗИН", action = function() UIRouter.Open("shop") end },
            { text = "ЗАКАЗЫ", short = "ЗАКАЗЫ", action = function() UIRouter.Open("quests") end },
            { text = "ГАРАЖ", short = "ГАРАЖ", action = function() Net.Get("Teleport"):FireServer("garage") end },
            { text = "НАСТРОЙКИ", short = "НАСТР.", action = showSettings, isSettings = true },
        }

        if isShort then
            -- Ландшафт: вертикальное меню справа, чтобы не перекрывать
            -- джойстик и кнопку прыжка Roblox.
            local nav = Widgets.Panel(screenGui, {
                properties = {
                    Size = UDim2.fromOffset(92, 230),
                    Position = UDim2.new(1, -12, 0, 64),
                    AnchorPoint = Vector2.new(1, 0),
                    ZIndex = 8,
                },
                corner = 12,
                color = Theme.Colors.panel,
                strokeColor = Theme.Colors.strokeSoft,
            })

            for index, item in ipairs(navItems) do
                local navItem = item
                Widgets.Button(nav, {
                    text = navItem.short,
                    size = UDim2.fromOffset(76, 38),
                    position = UDim2.fromOffset(8, 8 + (index - 1) * 44),
                    fontSize = 8,
                    color = Theme.Colors.panelLight,
                    textColor = Theme.Colors.text,
                    corner = 8,
                    zIndex = 9,
                    onClick = function()
                        if navItem.isSettings then
                            showSettings()
                        else
                            hideSettings()
                            navItem.action()
                        end
                    end,
                })
            end
        else
            -- Портрет/узкий экран: горизонтальное меню под чипами.
            local nav = Widgets.Panel(screenGui, {
                properties = {
                    Size = UDim2.fromOffset(viewport.X - 24, 54),
                    Position = UDim2.fromOffset(12, 108),
                    ZIndex = 8,
                },
                corner = 12,
                color = Theme.Colors.panel,
                strokeColor = Theme.Colors.strokeSoft,
            })

            local navWidth = (viewport.X - 24 - 16 - 8 * 4) / 5
            for index, item in ipairs(navItems) do
                local navItem = item
                Widgets.Button(nav, {
                    text = navItem.text,
                    size = UDim2.fromOffset(navWidth, 38),
                    position = UDim2.fromOffset(8 + (index - 1) * (navWidth + 8), 8),
                    fontSize = 8,
                    color = Theme.Colors.panelLight,
                    textColor = Theme.Colors.text,
                    corner = 8,
                    zIndex = 9,
                    onClick = function()
                        if navItem.isSettings then
                            showSettings()
                        else
                            hideSettings()
                            navItem.action()
                        end
                    end,
                })
            end
        end
    else
        local nav = Theme.Create("Frame", {
            Parent = screenGui,
            Size = UDim2.fromOffset(386, 38),
            Position = UDim2.new(1, -18, 0, 18),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundTransparency = 1,
            ZIndex = 5,
        })

        local navItems = {
            { text = "ИНВЕНТАРЬ", action = function() UIRouter.Open("inventory") end },
            { text = "МАГАЗИН", action = function() UIRouter.Open("shop") end },
            { text = "ЗАКАЗЫ", action = function() UIRouter.Open("quests") end },
            { text = "НАСТРОЙКИ", action = showSettings, isSettings = true },
        }

        for index, item in ipairs(navItems) do
            local navItem = item
            Widgets.Button(nav, {
                text = navItem.text,
                size = UDim2.fromOffset(92, 36),
                position = UDim2.fromOffset((index - 1) * 98, 0),
                fontSize = 10,
                color = Theme.Colors.panelLight,
                textColor = Theme.Colors.text,
                corner = 9,
                zIndex = 6,
                onClick = function()
                    if navItem.isSettings then
                        showSettings()
                    else
                        hideSettings()
                        navItem.action()
                    end
                end,
            })
        end
    end
end

local function createRollPanel()
    local isShort = isMobile and viewport.X > viewport.Y
    local width
    if isMobile then
        width = isShort and math.min(viewport.X - 220, 620) or (viewport.X - 24)
    else
        width = math.clamp(viewport.X * 0.43, 380, 540)
    end
    local height = 450
    local panelY
    local scaleSpace

    if not isMobile and viewport.Y < 650 then
        panelY = 0.55
        scaleSpace = viewport.Y - 140
    elseif isShort then
        panelY = 0.48
        scaleSpace = viewport.Y - 140
    else
        panelY = viewport.Y < 760 and 0.58 or 0.54
        scaleSpace = math.min(height, viewport.Y - 230)
    end

    rollPanel = Widgets.Panel(screenGui, {
        properties = {
            Size = UDim2.fromOffset(width, height),
            Position = UDim2.fromScale(0.5, panelY),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ZIndex = 4,
        },
        corner = 18,
        color = Theme.Colors.panel,
        strokeColor = Theme.Colors.stroke,
        gradient = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 27, 37)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(15, 18, 26)),
        }),
        gradientRotation = 90,
    })

    local panelScale = Instance.new("UIScale")
    panelScale.Scale = math.min(1, scaleSpace / height)
    panelScale.Parent = rollPanel

    Widgets.Label(rollPanel, {
        Size = UDim2.new(1, -32, 0, 26),
        Position = UDim2.fromOffset(16, 14),
        Text = "ГЕНЕРАТОР НОМЕРОВ",
        Font = Theme.Fonts.black,
        TextSize = isMobile and 18 or 21,
        Color = Theme.Colors.text,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 5,
    })

    zoneSubtitle = Widgets.Label(rollPanel, {
        Size = UDim2.new(1, -32, 0, 16),
        Position = UDim2.fromOffset(16, 42),
        Text = "Ржавый гараж  •  УДАЧА x1.00",
        Font = Theme.Fonts.bold,
        TextSize = 9,
        Color = Theme.Colors.textDim,
        xAlign = Enum.TextXAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        zIndex = 5,
    })

    local stage = Widgets.Panel(rollPanel, {
        properties = {
            Size = UDim2.new(1, -32, 0, 188),
            Position = UDim2.fromOffset(16, 66),
            ZIndex = 5,
        },
        corner = 14,
        color = Theme.Colors.bgDeep,
        strokeColor = Theme.Colors.strokeSoft,
    })

    Widgets.Label(stage, {
        Size = UDim2.new(1, -20, 0, 14),
        Position = UDim2.fromOffset(10, 10),
        Text = "ЦЕЛЬ КОЛЛЕКЦИИ",
        Font = Theme.Fonts.black,
        TextSize = 8,
        Color = Theme.Colors.textMuted,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 6,
    })

    local showcasePlate = {
        main = "А777АА",
        region = "77",
        rarity = "blat",
    }

    Widgets.Plate(stage, {
        Size = UDim2.fromOffset(math.min(330, width - 52), 112),
        Position = UDim2.new(0.5, 0, 0, 34),
        AnchorPoint = Vector2.new(0.5, 0),
        plate = showcasePlate,
        maxTextSize = 48,
        strokeThickness = 4,
        corner = 9,
        zIndex = 7,
    })

    Widgets.Label(stage, {
        Size = UDim2.new(1, -20, 0, 16),
        Position = UDim2.new(0, 10, 1, -20),
        Text = "СПЕЦСЕРИЯ  •  САМАЯ ЖЕЛАННАЯ НАХОДКА СЕРВЕРА",
        Font = Theme.Fonts.bold,
        TextSize = 8,
        Color = Theme.Colors.accent,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 6,
    })

    local oddsRow = Theme.Create("Frame", {
        Parent = rollPanel,
        Size = UDim2.new(1, -32, 0, 20),
        Position = UDim2.fromOffset(16, 262),
        BackgroundTransparency = 1,
        ZIndex = 5,
    })

    blatChanceLabel = Widgets.Label(oddsRow, {
        Size = UDim2.new(0.4, 0, 1, 0),
        Text = "БЛАТ 0.26%",
        Font = Theme.Fonts.bold,
        TextSize = 10,
        Color = Theme.Colors.accent,
        zIndex = 6,
    })

    oddsOneInLabel = Widgets.Label(oddsRow, {
        Size = UDim2.new(0.3, 0, 1, 0),
        Position = UDim2.new(0.4, 0, 0, 0),
        Text = "1 К 384",
        Font = Theme.Fonts.bold,
        TextSize = 10,
        Color = Theme.Colors.textDim,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 6,
    })

    oddsLuckLabel = Widgets.Label(oddsRow, {
        Size = UDim2.new(0.3, 0, 1, 0),
        Position = UDim2.new(0.7, 0, 0, 0),
        Text = "УДАЧА x1.00",
        Font = Theme.Fonts.bold,
        TextSize = 10,
        Color = Theme.Colors.green,
        xAlign = Enum.TextXAlignment.Right,
        zIndex = 6,
    })

    cooldownLabel = Widgets.Label(rollPanel, {
        Size = UDim2.new(1, -32, 0, 18),
        Position = UDim2.fromOffset(16, 288),
        Text = "ГОТОВ К ПРОКРУТКЕ",
        Font = Theme.Fonts.black,
        TextSize = 10,
        Color = Theme.Colors.green,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 5,
    })

    rollButton = Widgets.Button(rollPanel, {
        text = "СГЕНЕРИРОВАТЬ",
        size = UDim2.new(1, -32, 0, 56),
        position = UDim2.fromOffset(16, 312),
        fontSize = 18,
        color = Theme.Colors.accent,
        textColor = Theme.Colors.black,
        corner = 12,
        zIndex = 6,
        onClick = function()
            attemptRoll()
        end,
    })

    local track, fill = Widgets.ProgressBar(rollPanel, {
        width = UDim2.new(1, -32, 0, 8),
        position = UDim2.fromOffset(16, 380),
        color = Theme.Colors.accent,
        progress = 1,
    })
    cooldownFill = fill

    Widgets.Label(rollPanel, {
        Size = UDim2.new(1, -32, 0, 16),
        Position = UDim2.fromOffset(16, 396),
        Text = "ПРОБЕЛ — КРУТИТЬ  •  БЛАТНОЙ НОМЕР ВИДИТ ВЕСЬ СЕРВЕР",
        Font = Theme.Fonts.bold,
        TextSize = 8,
        Color = Theme.Colors.textMuted,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 5,
    })
end

local function createQuestTracker()
    if isMobile then
        return
    end

    questTracker = Widgets.Panel(screenGui, {
        properties = {
            Size = UDim2.fromOffset(310, 84),
            Position = UDim2.new(0, 18, 1, -18),
            AnchorPoint = Vector2.new(0, 1),
            ZIndex = 4,
        },
        corner = 12,
        color = Theme.Colors.panel,
        strokeColor = Theme.Colors.strokeSoft,
    })

    Widgets.Label(questTracker, {
        Size = UDim2.new(1, -24, 0, 14),
        Position = UDim2.fromOffset(12, 10),
        Text = "ТЕКУЩИЙ ЗАКАЗ",
        Font = Theme.Fonts.black,
        TextSize = 8,
        Color = Theme.Colors.textMuted,
        zIndex = 5,
    })

    trackerTitle = Widgets.Label(questTracker, {
        Size = UDim2.new(1, -24, 0, 20),
        Position = UDim2.fromOffset(12, 24),
        Text = "—",
        Font = Theme.Fonts.bold,
        TextSize = 13,
        Color = Theme.Colors.text,
        TextTruncate = Enum.TextTruncate.AtEnd,
        zIndex = 5,
    })

    trackerMeta = Widgets.Label(questTracker, {
        Size = UDim2.new(1, -24, 0, 14),
        Position = UDim2.fromOffset(12, 44),
        Text = "—",
        Font = Theme.Fonts.regular,
        TextSize = 9,
        Color = Theme.Colors.textDim,
        TextTruncate = Enum.TextTruncate.AtEnd,
        zIndex = 5,
    })

    local track, fill = Widgets.ProgressBar(questTracker, {
        width = UDim2.new(1, -24, 0, 5),
        position = UDim2.fromOffset(12, 66),
        color = Theme.Colors.purple,
        progress = 0,
    })
    trackerFill = fill

    local hitbox = Theme.Create("TextButton", {
        Parent = questTracker,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 6,
    })

    hitbox.MouseButton1Click:Connect(function()
        hideSettings()
        UIRouter.Open("quests")
    end)
end

local function createModalLayer()
    modalLayer = Theme.Create("Frame", {
        Parent = screenGui,
        Name = "ModalLayer",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 30,
    })

    local backdrop = Theme.Create("TextButton", {
        Parent = modalLayer,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 30,
    })

    panelHost = Theme.Create("Frame", {
        Parent = modalLayer,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 31,
    })

    UIRouter.Init(modalLayer, backdrop, panelHost)
end

local function createSettings()
    local isShort = isMobile and viewport.X > viewport.Y
    local width = isMobile and (isShort and math.min(viewport.X - 24, 480) or (viewport.X - 24)) or 300
    local height = 344

    local position
    local anchorPoint
    if isShort then
        position = UDim2.fromScale(0.5, 0.5)
        anchorPoint = Vector2.new(0.5, 0.5)
    elseif isMobile then
        position = UDim2.new(0.5, 0, 1, -84)
        anchorPoint = Vector2.new(0.5, 1)
    else
        position = UDim2.new(1, -18, 0, 70)
        anchorPoint = Vector2.new(1, 0)
    end

    settingsPanel = Widgets.Panel(screenGui, {
        properties = {
            Size = UDim2.fromOffset(width, height),
            Position = position,
            AnchorPoint = anchorPoint,
            Visible = false,
            ZIndex = 20,
        },
        corner = 14,
        color = Theme.Colors.panel,
        strokeColor = Theme.Colors.stroke,
    })

    if isShort then
        local panelScale = Instance.new("UIScale")
        panelScale.Scale = math.min(1, (viewport.Y - 24) / height)
        panelScale.Parent = settingsPanel
    end

    Theme.Create("TextButton", {
        Parent = settingsPanel,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 20,
    })

    Widgets.Label(settingsPanel, {
        Size = UDim2.new(1, -70, 0, 24),
        Position = UDim2.fromOffset(14, 12),
        Text = "НАСТРОЙКИ",
        Font = Theme.Fonts.black,
        TextSize = 14,
        Color = Theme.Colors.text,
        zIndex = 21,
    })

    Widgets.Button(settingsPanel, {
        text = "X",
        size = UDim2.fromOffset(30, 30),
        position = UDim2.new(1, -44, 0, 10),
        fontSize = 12,
        color = Theme.Colors.panelLight,
        onClick = hideSettings,
        zIndex = 21,
    })

    settingsEffectsButton = Widgets.Button(settingsPanel, {
        text = "ЭФФЕКТЫ: ВКЛ",
        size = UDim2.new(1, -28, 0, 38),
        position = UDim2.fromOffset(14, 48),
        fontSize = 11,
        color = Theme.Colors.panelLight,
        textColor = Theme.Colors.text,
        zIndex = 21,
        onClick = function()
            local state = lastState
            if state then
                Net.Get("SetEffects"):FireServer(not state.settings.effects)
            end
        end,
    })

    settingsAutoSellButton = Widgets.Button(settingsPanel, {
        text = "АВТО-ПРОДАЖА: ВЫКЛ",
        size = UDim2.new(1, -28, 0, 38),
        position = UDim2.fromOffset(14, 94),
        fontSize = 10,
        color = Theme.Colors.panelLight,
        textColor = Theme.Colors.text,
        zIndex = 21,
        onClick = function()
            local state = lastState
            if state then
                Net.Get("SetAutoSell"):FireServer(not state.settings.autoSell)
            end
        end,
    })

    Widgets.Button(settingsPanel, {
        text = "МОЙ ГАРАЖ",
        size = UDim2.new(0.5, -20, 0, 38),
        position = UDim2.fromOffset(14, 142),
        fontSize = 10,
        color = Theme.Colors.blue,
        textColor = Theme.Colors.black,
        zIndex = 21,
        onClick = function()
            hideSettings()
            Net.Get("Teleport"):FireServer("garage")
        end,
    })

    Widgets.Button(settingsPanel, {
        text = "В ЛОББИ",
        size = UDim2.new(0.5, -20, 0, 38),
        position = UDim2.new(0.5, 6, 0, 142),
        fontSize = 10,
        color = Theme.Colors.panelLight,
        textColor = Theme.Colors.text,
        zIndex = 21,
        onClick = function()
            hideSettings()
            Net.Get("Teleport"):FireServer("lobby")
        end,
    })

    Widgets.Button(settingsPanel, {
        text = "КАК ИГРАТЬ",
        size = UDim2.new(1, -28, 0, 38),
        position = UDim2.fromOffset(14, 190),
        fontSize = 10,
        color = Theme.Colors.purple,
        textColor = Theme.Colors.white,
        zIndex = 21,
        onClick = function()
            hideSettings()
            tutorialShown = true
            tutorialLayer.Visible = true
        end,
    })

    Widgets.Label(settingsPanel, {
        Size = UDim2.new(1, -28, 0, 48),
        Position = UDim2.fromOffset(14, 238),
        Text = "Прогресс сохраняется автоматически. В Studio для сохранений включи API Services.",
        Font = Theme.Fonts.regular,
        TextSize = 9,
        Color = Theme.Colors.textMuted,
        wrapped = true,
        zIndex = 21,
    })

    Widgets.Button(settingsPanel, {
        text = "ЗАКРЫТЬ",
        size = UDim2.new(1, -28, 0, 34),
        position = UDim2.new(0, 14, 1, -44),
        fontSize = 10,
        color = Theme.Colors.panelLight,
        textColor = Theme.Colors.text,
        zIndex = 21,
        onClick = hideSettings,
    })
end

local function createTutorial()
    tutorialLayer = Theme.Create("Frame", {
        Parent = screenGui,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 80,
    })

    Theme.Create("TextButton", {
        Parent = tutorialLayer,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Active = true,
        ZIndex = 80,
    })

    local viewportNow = Theme.GetViewport()
    local card = Widgets.Panel(tutorialLayer, {
        properties = {
            Size = UDim2.fromOffset(math.clamp(viewportNow.X - 32, 300, 560), math.clamp(viewportNow.Y - 120, 380, 470)),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ZIndex = 81,
        },
        corner = 18,
        color = Theme.Colors.panel,
        strokeColor = Theme.Colors.accent,
        strokeTransparency = 0.3,
    })

    Widgets.Label(card, {
        Size = UDim2.new(1, -44, 0, 34),
        Position = UDim2.fromOffset(22, 18),
        Text = "КАК ИГРАТЬ",
        Font = Theme.Fonts.black,
        TextSize = 23,
        Color = Theme.Colors.accent,
        zIndex = 82,
    })

    Widgets.Label(card, {
        Size = UDim2.new(1, -44, 0, 18),
        Position = UDim2.fromOffset(22, 52),
        Text = "Три шага до первого блатного номера",
        Font = Theme.Fonts.regular,
        TextSize = 10,
        Color = Theme.Colors.textDim,
        zIndex = 82,
    })

    for index, page in ipairs(Config.Tutorial) do
        local y = 82 + (index - 1) * 78

        local number = Widgets.Label(card, {
            Size = UDim2.fromOffset(32, 32),
            Position = UDim2.fromOffset(22, y),
            Text = tostring(index),
            Font = Theme.Fonts.black,
            TextSize = 18,
            Color = Theme.Colors.black,
            xAlign = Enum.TextXAlignment.Center,
            zIndex = 82,
        })

        local numberBg = Theme.Create("Frame", {
            Parent = card,
            Size = UDim2.fromOffset(32, 32),
            Position = UDim2.fromOffset(22, y),
            BackgroundColor3 = Theme.Colors.accent,
            BorderSizePixel = 0,
            ZIndex = 81,
        })
        Theme.Round(numberBg, 16)
        number.ZIndex = 82

        Widgets.Label(card, {
            Size = UDim2.new(1, -84, 0, 22),
            Position = UDim2.fromOffset(66, y - 2),
            Text = page.title,
            Font = Theme.Fonts.bold,
            TextSize = 13,
            Color = Theme.Colors.text,
            zIndex = 82,
        })

        Widgets.Label(card, {
            Size = UDim2.new(1, -84, 0, 46),
            Position = UDim2.fromOffset(66, y + 20),
            Text = page.text,
            Font = Theme.Fonts.regular,
            TextSize = 10,
            Color = Theme.Colors.textDim,
            wrapped = true,
            yAlign = Enum.TextYAlignment.Top,
            zIndex = 82,
        })
    end

    Widgets.Button(card, {
        text = "ПОГНАЛИ",
        size = UDim2.new(1, -44, 0, 48),
        position = UDim2.new(0, 22, 1, -64),
        fontSize = 16,
        color = Theme.Colors.accent,
        textColor = Theme.Colors.black,
        zIndex = 82,
        onClick = function()
            tutorialLayer.Visible = false
            Net.Get("FinishTutorial"):FireServer()
        end,
    })
end

local function createLoading()
    loadingLayer = Theme.Create("Frame", {
        Parent = screenGui,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Theme.Colors.bgDeep,
        BorderSizePixel = 0,
        ZIndex = 90,
    })

    Theme.Create("TextButton", {
        Parent = loadingLayer,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        Active = true,
        ZIndex = 90,
    })

    Widgets.Label(loadingLayer, {
        Size = UDim2.new(1, -40, 0, 40),
        Position = UDim2.fromScale(0.5, 0.42),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Text = string.upper(Config.Meta.GameName),
        Font = Theme.Fonts.black,
        TextSize = 28,
        Color = Theme.Colors.accent,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 91,
    })

    loadingDots = Widgets.Label(loadingLayer, {
        Size = UDim2.new(1, -40, 0, 22),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Text = "ЗАГРУЗКА ГАРАЖА",
        Font = Theme.Fonts.bold,
        TextSize = 11,
        Color = Theme.Colors.textDim,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 91,
    })

    loadingHint = Widgets.Label(loadingLayer, {
        Size = UDim2.new(1, -60, 0, 40),
        Position = UDim2.fromScale(0.5, 0.58),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Text = "",
        Font = Theme.Fonts.regular,
        TextSize = 10,
        Color = Theme.Colors.textMuted,
        wrapped = true,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 91,
    })

    task.spawn(function()
        local dots = 0
        while loadingLayer and loadingLayer.Visible do
            dots = (dots + 1) % 4
            if loadingDots then
                loadingDots.Text = "ЗАГРУЗКА ГАРАЖА" .. string.rep(".", dots)
            end
            task.wait(0.4)
        end
    end)

    task.delay(12, function()
        if loadingLayer and loadingLayer.Visible and loadingHint then
            loadingHint.Text = "Долго? В Studio включи Game Settings → Security → Enable Studio Access to API Services, иначе сохранения работают в тестовом режиме."
        end
    end)
end

local function createBackground()
    local background = Theme.Create("Frame", {
        Parent = screenGui,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Theme.Colors.bg,
        BorderSizePixel = 0,
        ZIndex = 1,
    })

    Theme.Gradient(background, ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(17, 21, 30)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(10, 12, 18)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(7, 8, 13)),
    }), 90)

    local topGlow = Theme.Create("Frame", {
        Parent = background,
        Size = UDim2.new(1, 0, 0, 260),
        BackgroundColor3 = Color3.fromRGB(255, 196, 64),
        BackgroundTransparency = 0.94,
        BorderSizePixel = 0,
        ZIndex = 1,
    })
    Theme.Gradient(topGlow, ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 196, 64)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 196, 64)),
    }), 90)
end

local function bindInput()
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then
            return
        end
        if input.KeyCode ~= Enum.KeyCode.Space and input.KeyCode ~= Enum.KeyCode.Return then
            return
        end

        if tutorialLayer and tutorialLayer.Visible then
            return
        end

        if RollReveal.IsOpen() then
            RollReveal.Close()
            return
        end

        if UIRouter.IsOpen() then
            UIRouter.Close()
            return
        end

        if settingsPanel and settingsPanel.Visible then
            hideSettings()
            return
        end

        attemptRoll()
    end)
end

local function startUpdateLoop()
    RunService.Heartbeat:Connect(function()
        local state = lastState
        if not state then
            return
        end

        local remaining = math.max(0, (state.nextRollAt or 0) - workspace:GetServerTimeNow())
        local bucket
        if remaining > 0.05 then
            bucket = string.format("%.1f", remaining)
        else
            bucket = "ready"
        end

        if bucket ~= lastCooldownBucket then
            lastCooldownBucket = bucket

            if bucket == "ready" then
                cooldownLabel.Text = "ГОТОВ К ПРОКРУТКЕ"
                cooldownLabel.TextColor3 = Theme.Colors.green
                cooldownFill.Size = UDim2.fromScale(1, 1)
                cooldownFill.BackgroundColor3 = Theme.Colors.green
                rollButton.Text = "СГЕНЕРИРОВАТЬ"
                Widgets.SetButtonEnabled(rollButton, true)
            else
                cooldownLabel.Text = "ОСТЫВАЕТ " .. string.upper(bucket) .. " С"
                cooldownLabel.TextColor3 = Theme.Colors.textDim
                cooldownFill.Size = UDim2.fromScale(
                    math.clamp(1 - remaining / math.max(state.cooldown or 3, 0.1), 0, 1),
                    1
                )
                cooldownFill.BackgroundColor3 = Theme.Colors.accent
                rollButton.Text = "ОСТЫВАЕТ..."
                Widgets.SetButtonEnabled(rollButton, false)
            end
        end

        if state.boost and state.boost.active then
            local elapsed = math.max(0, workspace:GetServerTimeNow() - (state.serverTime or 0))
            local boostRemaining = math.max(0, (state.boost.secondsLeft or 0) - elapsed)
            if boostRemaining <= 0 then
                state.boost.active = false
                updateBoostSubtitle(state)
            end
        end
    end)

    task.spawn(function()
        while true do
            task.wait(0.5)
            if lastState then
                updateBoostSubtitle(lastState)
            end
        end
    end)
end

function ScreenRoot.Init()
    viewport = Theme.GetViewport()
    isMobile = viewport.X < 1000

    screenGui = Instance.new("ScreenGui")
    screenGui.Name = "PlateRNG_UI"
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.DisplayOrder = 10
    local oldGui = playerGui:FindFirstChild("PlateRNG_UI")
    if oldGui then
        oldGui:Destroy()
    end
    screenGui.Parent = playerGui

    createBackground()
    createHud()
    createRollPanel()
    createQuestTracker()
    createModalLayer()
    createSettings()

    Notifications.Init(screenGui, isMobile)
    Effects.Init(screenGui)
    RollReveal.Init(screenGui)

    InventoryView.Init(panelHost)
    ShopView.Init(panelHost)
    QuestView.Init(panelHost, screenGui)

    createTutorial()
    createLoading()

    GameState.Changed:Connect(applyState)
    bindInput()
    startUpdateLoop()

    local current = GameState.Get()
    if current then
        applyState(current)
    end
end

return ScreenRoot




