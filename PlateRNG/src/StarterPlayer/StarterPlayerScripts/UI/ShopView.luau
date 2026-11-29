--[[
    ShopView.luau
    Две вкладки: прокачка (и витрина текущих шансов) и донат.
    Все покупки валидируются сервером; клиент только показывает цены.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Util = require(Shared.Util)

local GameState = require(script.Parent.Parent.Controllers.GameState)
local Theme = require(script.Parent.Theme)
local UIRouter = require(script.Parent.UIRouter)
local Widgets = require(script.Parent.Widgets)

local ShopView = {}

local page = nil
local subtitle = nil
local upgradesTab = nil
local donateTab = nil
local tabButtons = {}
local upgradeCards = {}
local passCards = {}
local productCards = {}
local oddsRows = {}
local currentTab = "upgrades"

local function styleTab(button, active)
    local color = active and Theme.Colors.accent or Theme.Colors.panelLight
    button:SetAttribute("BaseColor", color)
    button:SetAttribute("BaseTextColor", active and Theme.Colors.black or Theme.Colors.textDim)
    button.BackgroundColor3 = color
    button.TextColor3 = active and Theme.Colors.black or Theme.Colors.textDim
end

local function createUpgradeCard(parent, upgradeId, order)
    local upgrade = Config.Upgrades[upgradeId]

    local card = Widgets.Panel(parent, {
        properties = {
            Size = UDim2.new(1, 0, 0, 158),
            LayoutOrder = order,
        },
        corner = 12,
        color = Theme.Colors.panelLight,
        strokeColor = Theme.Colors.strokeSoft,
    })

    local iconBox = Widgets.Panel(card, {
        properties = {
            Size = UDim2.fromOffset(40, 40),
            Position = UDim2.fromOffset(12, 12),
        },
        corner = 9,
        color = Theme.Colors.bgDeep,
        strokeColor = Theme.Colors.accent,
        strokeTransparency = 0.5,
    })

    Widgets.Label(iconBox, {
        Size = UDim2.fromScale(1, 1),
        Text = upgrade.icon,
        Font = Theme.Fonts.black,
        TextSize = 15,
        Color = Theme.Colors.accent,
        xAlign = Enum.TextXAlignment.Center,
    })

    Widgets.Label(card, {
        Size = UDim2.new(1, -160, 0, 20),
        Position = UDim2.fromOffset(62, 12),
        Text = upgrade.name,
        Font = Theme.Fonts.bold,
        TextSize = 15,
        Color = Theme.Colors.text,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    local levelLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -160, 0, 16),
        Position = UDim2.fromOffset(62, 34),
        Text = "УРОВЕНЬ 0 / 0",
        Font = Theme.Fonts.bold,
        TextSize = 9,
        Color = Theme.Colors.accent,
    })

    Widgets.Label(card, {
        Size = UDim2.new(1, -24, 0, 32),
        Position = UDim2.fromOffset(12, 58),
        Text = upgrade.description,
        Font = Theme.Fonts.regular,
        TextSize = 11,
        Color = Theme.Colors.textDim,
        wrapped = true,
    })

    local effectLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -160, 0, 18),
        Position = UDim2.fromOffset(12, 104),
        Text = "— → —",
        Font = Theme.Fonts.bold,
        TextSize = 12,
        Color = Theme.Colors.green,
    })

    local costLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -150, 0, 18),
        Position = UDim2.fromOffset(12, 128),
        Text = "—",
        Font = Theme.Fonts.regular,
        TextSize = 11,
        Color = Theme.Colors.textDim,
    })

    local buyButton = Widgets.Button(card, {
        text = "КУПИТЬ",
        size = UDim2.fromOffset(132, 38),
        position = UDim2.new(1, -14, 1, -46),
        anchorPoint = Vector2.new(1, 0),
        fontSize = 12,
        color = Theme.Colors.green,
        textColor = Theme.Colors.black,
        zIndex = 34,
        onClick = function()
            Net.Get("BuyUpgrade"):FireServer(upgradeId)
        end,
    })

    upgradeCards[upgradeId] = {
        level = levelLabel,
        effect = effectLabel,
        cost = costLabel,
        button = buyButton,
    }
end

local function createOddsPanel(parent, order)
    local panel = Widgets.Panel(parent, {
        properties = {
            Size = UDim2.new(1, 0, 0, 246),
            LayoutOrder = order,
        },
        corner = 12,
        color = Theme.Colors.panel,
        strokeColor = Theme.Colors.strokeSoft,
    })

    Widgets.Label(panel, {
        Size = UDim2.new(1, -28, 0, 22),
        Position = UDim2.fromOffset(14, 12),
        Text = "ТЕКУЩИЕ ШАНСЫ С УЧЁТОМ ТВОЕЙ УДАЧИ",
        Font = Theme.Fonts.black,
        TextSize = 12,
        Color = Theme.Colors.text,
    })

    Widgets.Label(panel, {
        Size = UDim2.new(1, -28, 0, 16),
        Position = UDim2.fromOffset(14, 34),
        Text = "Шансы считает сервер. Геймпасс и зелья уже включены.",
        Font = Theme.Fonts.regular,
        TextSize = 9,
        Color = Theme.Colors.textMuted,
    })

    for index, rarityId in ipairs(Config.RarityOrder) do
        local rarity = Config.Rarities[rarityId]
        local y = 60 + (index - 1) * 34

        local dot = Theme.Create("Frame", {
            Parent = panel,
            Size = UDim2.fromOffset(8, 8),
            Position = UDim2.fromOffset(16, y + 9),
            BackgroundColor3 = rarity.color,
            BorderSizePixel = 0,
        })
        Theme.Round(dot, 4)

        Widgets.Label(panel, {
            Size = UDim2.new(0.5, -30, 0, 26),
            Position = UDim2.fromOffset(30, y),
            Text = rarity.name,
            Font = Theme.Fonts.bold,
            TextSize = 12,
            Color = Theme.Colors.text,
        })

        local chanceLabel = Widgets.Label(panel, {
            Size = UDim2.new(0.25, -10, 0, 26),
            Position = UDim2.new(0.55, 0, 0, y),
            Text = "—",
            Font = Theme.Fonts.bold,
            TextSize = 12,
            Color = rarity.color,
            xAlign = Enum.TextXAlignment.Right,
        })

        local oneInLabel = Widgets.Label(panel, {
            Size = UDim2.new(0.2, -10, 0, 26),
            Position = UDim2.new(0.8, 0, 0, y),
            Text = "—",
            Font = Theme.Fonts.regular,
            TextSize = 10,
            Color = Theme.Colors.textDim,
            xAlign = Enum.TextXAlignment.Right,
        })

        oddsRows[rarityId] = {
            chance = chanceLabel,
            oneIn = oneInLabel,
        }
    end
end

local function createDonateCard(parent, options, order)
    local compact = Theme.GetViewport().X < 900
    local cardHeight = options.height or 96
    if compact then
        cardHeight = 140
    end

    local card = Widgets.Panel(parent, {
        properties = {
            Size = UDim2.new(1, 0, 0, cardHeight),
            LayoutOrder = order,
        },
        corner = 12,
        color = Theme.Colors.panelLight,
        strokeColor = options.color or Theme.Colors.strokeSoft,
        strokeTransparency = 0.5,
    })

    local badge = Widgets.Panel(card, {
        properties = {
            Size = UDim2.fromOffset(46, 46),
            Position = UDim2.fromOffset(12, 14),
        },
        corner = 10,
        color = Theme.Colors.bgDeep,
        strokeColor = options.color or Theme.Colors.accent,
        strokeTransparency = 0.4,
    })

    Widgets.Label(badge, {
        Size = UDim2.fromScale(1, 1),
        Text = options.badge,
        Font = Theme.Fonts.black,
        TextSize = 12,
        Color = options.color or Theme.Colors.accent,
        xAlign = Enum.TextXAlignment.Center,
    })

    Widgets.Label(card, {
        Size = UDim2.new(1, compact and -190 or -220, 0, 20),
        Position = UDim2.fromOffset(70, 14),
        Text = options.name,
        Font = Theme.Fonts.bold,
        TextSize = 15,
        Color = Theme.Colors.text,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    Widgets.Label(card, {
        Size = compact and UDim2.new(1, -28, 0, 30) or UDim2.new(1, -220, 0, 48),
        Position = compact and UDim2.fromOffset(12, 64) or UDim2.fromOffset(70, 34),
        Text = options.description,
        Font = Theme.Fonts.regular,
        TextSize = 10,
        Color = Theme.Colors.textDim,
        wrapped = true,
    })

    local buyButton = Widgets.Button(card, {
        text = tostring(options.price) .. " R$",
        size = compact and UDim2.fromOffset(120, 36) or UDim2.fromOffset(132, 40),
        position = compact and UDim2.new(1, -12, 1, -10) or UDim2.new(1, -14, 0, 28),
        anchorPoint = compact and Vector2.new(1, 1) or Vector2.new(1, 0),
        fontSize = compact and 11 or 13,
        color = options.color or Theme.Colors.accent,
        textColor = Theme.Colors.black,
        zIndex = 34,
        onClick = options.onClick,
    })

    return buyButton
end

local function refresh(state)
    local snapshot = state or GameState.Get()
    if not snapshot then
        return
    end

    subtitle.Text = string.format(
        "Баланс: %s монет  •  удача x%.2f  •  %s",
        Util.FormatNumber(snapshot.money),
        snapshot.luck or 1,
        snapshot.zone and snapshot.zone.name or ""
    )

    for upgradeId, card in pairs(upgradeCards) do
        local upgrade = Config.Upgrades[upgradeId]
        local level = snapshot.levels[upgradeId] or 0
        local cost = Config.GetUpgradeCost(upgradeId, level)
        local currentValue = Config.GetUpgradeValue(upgradeId, level)

        card.level.Text = string.format("УРОВЕНЬ %d / %d", level, upgrade.maxLevel)

        if cost then
            local nextValue = Config.GetUpgradeValue(upgradeId, level + 1)
            card.effect.Text = upgrade.FormatValue(currentValue) .. "  →  " .. upgrade.FormatValue(nextValue)
            card.cost.Text = "Цена: " .. Util.FormatNumber(cost) .. " монет"
            card.cost.TextColor3 = snapshot.money >= cost and Theme.Colors.textDim or Theme.Colors.red
            card.button.Text = "КУПИТЬ"
            Widgets.SetButtonEnabled(card.button, snapshot.money >= cost)
        else
            card.effect.Text = "Максимальный уровень"
            card.cost.Text = "Все улучшения куплены"
            card.cost.TextColor3 = Theme.Colors.green
            card.button.Text = "MAX"
            Widgets.SetButtonEnabled(card.button, false)
        end
    end

    for rarityId, row in pairs(oddsRows) do
        local odds = snapshot.odds and snapshot.odds[rarityId]
        if odds then
            row.chance.Text = Util.FormatPercent(odds.chance)
            if odds.oneIn and odds.oneIn > 1 then
                row.oneIn.Text = "1 к " .. tostring(odds.oneIn)
            else
                row.oneIn.Text = "—"
            end
        end
    end

    for passKey, button in pairs(passCards) do
        local owned = snapshot.passes and snapshot.passes[passKey] == true
        if owned then
            button.Text = "КУПЛЕНО"
            Widgets.SetButtonEnabled(button, false)
        else
            button.Text = tostring(Config.Gamepasses[passKey].robux) .. " R$"
            Widgets.SetButtonEnabled(button, true)
        end
    end

    for _, button in pairs(productCards) do
        Widgets.SetButtonEnabled(button, true)
    end
end

local function setTab(tab)
    currentTab = tab
    upgradesTab.Visible = tab == "upgrades"
    donateTab.Visible = tab == "donate"
    for name, button in pairs(tabButtons) do
        styleTab(button, name == tab)
    end
end

function ShopView.Init(parent)
    local localContent
    page, localContent, subtitle = Widgets.ModalPage(parent, {
        title = "МАГАЗИН",
        subtitle = "Прокачка и поддержка проекта",
        onClose = function()
            UIRouter.Close()
        end,
    })

    local tabsRow = Theme.Create("Frame", {
        Parent = localContent,
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundTransparency = 1,
        ZIndex = 33,
    })

    tabButtons.upgrades = Widgets.Button(tabsRow, {
        text = "ПРОКАЧКА",
        size = UDim2.new(0.5, -6, 1, 0),
        position = UDim2.fromOffset(0, 0),
        fontSize = 12,
        color = Theme.Colors.accent,
        textColor = Theme.Colors.black,
        zIndex = 34,
        onClick = function()
            setTab("upgrades")
        end,
    })

    tabButtons.donate = Widgets.Button(tabsRow, {
        text = "ДОНАТ",
        size = UDim2.new(0.5, -6, 1, 0),
        position = UDim2.new(0.5, 6, 0, 0),
        fontSize = 12,
        color = Theme.Colors.panelLight,
        textColor = Theme.Colors.textDim,
        zIndex = 34,
        onClick = function()
            setTab("donate")
        end,
    })

    local body = Theme.Create("Frame", {
        Parent = localContent,
        Size = UDim2.new(1, 0, 1, -48),
        Position = UDim2.fromOffset(0, 48),
        BackgroundTransparency = 1,
        ZIndex = 33,
    })

    upgradesTab = Theme.Create("Frame", {
        Parent = body,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = true,
        ZIndex = 33,
    })

    local upgradesScroll = Widgets.Scroll(upgradesTab, {
        size = UDim2.fromScale(1, 1),
        padding = 6,
        zIndex = 33,
    })
    Theme.List(upgradesScroll, Enum.FillDirection.Vertical, 10)

    for index, upgradeId in ipairs(Config.UpgradeOrder) do
        createUpgradeCard(upgradesScroll, upgradeId, index)
    end

    createOddsPanel(upgradesScroll, 10)

    donateTab = Theme.Create("Frame", {
        Parent = body,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 33,
    })

    local donateScroll = Widgets.Scroll(donateTab, {
        size = UDim2.fromScale(1, 1),
        padding = 6,
        zIndex = 33,
    })
    Theme.List(donateScroll, Enum.FillDirection.Vertical, 10)

    local sectionOrder = 1

    local passHeader = Widgets.Label(donateScroll, {
        Size = UDim2.new(1, 0, 0, 24),
        Text = "GAME PASSES — НАВСЕГДА",
        Font = Theme.Fonts.black,
        TextSize = 12,
        Color = Theme.Colors.accent,
        LayoutOrder = sectionOrder,
        zIndex = 34,
    })
    sectionOrder = sectionOrder + 1

    for _, passKey in ipairs(Config.GamepassOrder) do
        local currentPassKey = passKey
        local passConfig = Config.Gamepasses[currentPassKey]
        local button = createDonateCard(donateScroll, {
            name = passConfig.name,
            badge = passConfig.badge,
            description = passConfig.description,
            price = passConfig.robux,
            color = passConfig.color,
            height = 96,
            onClick = function()
                Net.Get("PromptGamepass"):FireServer(currentPassKey)
            end,
        }, sectionOrder)
        passCards[currentPassKey] = button
        sectionOrder = sectionOrder + 1
    end

    local productHeader = Widgets.Label(donateScroll, {
        Size = UDim2.new(1, 0, 0, 28),
        Text = "DEVELOPER PRODUCTS — РАЗОВЫЕ ПОКУПКИ",
        Font = Theme.Fonts.black,
        TextSize = 12,
        Color = Theme.Colors.blue,
        LayoutOrder = sectionOrder + 1,
        zIndex = 34,
    })
    sectionOrder = sectionOrder + 2

    for _, productKey in ipairs(Config.ProductOrder) do
        local currentProductKey = productKey
        local productConfig = Config.Products[currentProductKey]
        local button = createDonateCard(donateScroll, {
            name = productConfig.name,
            badge = productConfig.kind == "boost" and "x2" or "$",
            description = productConfig.description,
            price = productConfig.robux,
            color = productConfig.kind == "boost" and Theme.Colors.purple or Theme.Colors.green,
            height = 96,
            onClick = function()
                Net.Get("PromptProduct"):FireServer(currentProductKey)
            end,
        }, sectionOrder)
        productCards[currentProductKey] = button
        sectionOrder = sectionOrder + 1
    end

    local note = Widgets.Label(donateScroll, {
        Size = UDim2.new(1, 0, 0, 40),
        Text = "Покупки поддерживают разработку и обновления. Спасибо, что играешь!",
        Font = Theme.Fonts.regular,
        TextSize = 10,
        Color = Theme.Colors.textMuted,
        wrapped = true,
        LayoutOrder = sectionOrder + 1,
        zIndex = 34,
    })

    UIRouter.Register("shop", page)

    UIRouter.Opened:Connect(function(name)
        if name == "shop" then
            refresh(GameState.Get())
        end
    end)

    GameState.Changed:Connect(function(snapshot)
        if page.Visible then
            refresh(snapshot)
        end
    end)

    setTab("upgrades")
end

return ShopView
