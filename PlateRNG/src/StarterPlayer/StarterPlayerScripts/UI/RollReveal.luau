--[[
    RollReveal.luau
    -----------------------------------------------------------------------
    Экран выпадения номера: быстрый фликер, вспышка, звук, шанс и цена.
    Для блатных — усиленные эффекты и ручное закрытие.
    Обладатели геймпасса «Быстрая крутка» видят результат сразу.
--]]

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local PlateGenerator = require(Shared.PlateGenerator)

local Effects = require(script.Parent.Parent.Controllers.Effects)
local GameState = require(script.Parent.Parent.Controllers.GameState)
local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)

local RollReveal = {}

local overlay = nil
local card = nil
local backdrop = nil
local scale = nil
local baseScale = 1
local titleLabel = nil
local rarityLabel = nil
local plateLabels = nil
local plateFrame = nil
local chanceLabel = nil
local exactLabel = nil
local priceLabel = nil
local autoSoldLabel = nil
local luckLabel = nil
local newBestLabel = nil
local closeButton = nil
local closeHint = nil

local isOpen = false
local closeReadyAt = 0
local revealToken = 0

local function setFinalPlate(plate, rarity)
    plateLabels.main.Text = plate.main
    plateLabels.region.Text = plate.region
    plateLabels.rarity.Text = string.upper(rarity.name)
    plateLabels.rarity.TextColor3 = rarity.color
    plateLabels.stroke.Color = rarity.color
    plateFrame:SetAttribute("Rarity", rarity.id)
end

function RollReveal.Init(screenGui)
    local viewport = Theme.GetViewport()
    local cardWidth = math.clamp(viewport.X - 32, 300, 460)
    baseScale = math.min(1, (viewport.Y - 40) / 620)

    overlay = Theme.Create("Frame", {
        Parent = screenGui,
        Name = "RollReveal",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 50,
    })

    backdrop = Theme.Create("TextButton", {
        Parent = overlay,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 50,
    })

    local glow = Theme.Create("Frame", {
        Parent = overlay,
        Size = UDim2.fromOffset(cardWidth + 90, 640),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Theme.Colors.accent,
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
        ZIndex = 51,
    })
    Theme.Round(glow, 300)
    RollReveal.glow = glow

    card = Theme.Create("Frame", {
        Parent = overlay,
        Size = UDim2.fromOffset(cardWidth, 590),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Theme.Colors.panel,
        BorderSizePixel = 0,
        ZIndex = 52,
    })
    Theme.Round(card, 18)
    local cardStroke = Theme.Stroke(card, Theme.Colors.accent, 2, 0)

    Theme.Create("TextButton", {
        Parent = card,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 52,
    })

    scale = Instance.new("UIScale")
    scale.Scale = baseScale
    scale.Parent = card

    titleLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -40, 0, 18),
        Position = UDim2.fromOffset(20, 18),
        Text = "РЕЗУЛЬТАТ ПРОКРУТКИ",
        Font = Theme.Fonts.bold,
        TextSize = 10,
        Color = Theme.Colors.textMuted,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 53,
    })

    rarityLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -40, 0, 34),
        Position = UDim2.fromOffset(20, 38),
        Text = "ОБЫЧНЫЙ",
        Font = Theme.Fonts.black,
        TextSize = 25,
        Color = Theme.Colors.text,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 53,
    })

    local plateHolder = Theme.Create("Frame", {
        Parent = card,
        Size = UDim2.new(1, -48, 0, 168),
        Position = UDim2.fromOffset(24, 86),
        BackgroundTransparency = 1,
        ZIndex = 53,
    })

    plateFrame, plateLabels = Widgets.Plate(plateHolder, {
        Size = UDim2.new(1, 0, 0, 150),
        Position = UDim2.new(0.5, 0, 0, 4),
        AnchorPoint = Vector2.new(0.5, 0),
        plate = nil,
        maxTextSize = 62,
        strokeThickness = 5,
        corner = 10,
    })

    chanceLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -40, 0, 24),
        Position = UDim2.fromOffset(20, 264),
        Text = "ШАНС: —",
        Font = Theme.Fonts.bold,
        TextSize = 16,
        Color = Theme.Colors.accent,
        xAlign = Enum.TextXAlignment.Center,
        textScaled = true,
        maxTextSize = 16,
        minTextSize = 9,
        zIndex = 53,
    })

    exactLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -40, 0, 18),
        Position = UDim2.fromOffset(20, 288),
        Text = "",
        Font = Theme.Fonts.regular,
        TextSize = 11,
        Color = Theme.Colors.textDim,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 53,
    })

    local divider = Theme.Create("Frame", {
        Parent = card,
        Size = UDim2.new(1, -60, 0, 1),
        Position = UDim2.fromOffset(30, 318),
        BackgroundColor3 = Theme.Colors.strokeSoft,
        BorderSizePixel = 0,
        ZIndex = 53,
    })

    priceLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -40, 0, 26),
        Position = UDim2.fromOffset(20, 330),
        Text = "ОЦЕНКА: —",
        Font = Theme.Fonts.bold,
        TextSize = 17,
        Color = Theme.Colors.text,
        xAlign = Enum.TextXAlignment.Center,
        textScaled = true,
        maxTextSize = 17,
        minTextSize = 10,
        zIndex = 53,
    })

    autoSoldLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -40, 0, 20),
        Position = UDim2.fromOffset(20, 358),
        Text = "",
        Font = Theme.Fonts.bold,
        TextSize = 12,
        Color = Theme.Colors.green,
        xAlign = Enum.TextXAlignment.Center,
        Visible = false,
        zIndex = 53,
    })

    luckLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -40, 0, 18),
        Position = UDim2.fromOffset(20, 384),
        Text = "",
        Font = Theme.Fonts.regular,
        TextSize = 11,
        Color = Theme.Colors.textMuted,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 53,
    })

    newBestLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -40, 0, 20),
        Position = UDim2.fromOffset(20, 408),
        Text = "НОВЫЙ ЛУЧШИЙ НОМЕР",
        Font = Theme.Fonts.black,
        TextSize = 11,
        Color = Theme.Colors.accent,
        xAlign = Enum.TextXAlignment.Center,
        Visible = false,
        zIndex = 53,
    })

    closeButton = Widgets.Button(card, {
        text = "ЗАБРАТЬ",
        size = UDim2.new(1, -56, 0, 48),
        position = UDim2.new(0, 28, 1, -68),
        fontSize = 17,
        color = Theme.Colors.accent,
        textColor = Theme.Colors.black,
        onClick = function()
            RollReveal.Close()
        end,
        zIndex = 53,
    })

    closeHint = Widgets.Label(card, {
        Size = UDim2.new(1, -40, 0, 14),
        Position = UDim2.new(0, 20, 1, -18),
        Text = "Клик вне окна тоже закрывает",
        Font = Theme.Fonts.regular,
        TextSize = 9,
        Color = Theme.Colors.textMuted,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 53,
    })

    RollReveal.cardStroke = cardStroke

    backdrop.MouseButton1Click:Connect(function()
        if os.clock() >= closeReadyAt then
            RollReveal.Close()
        end
    end)
end

function RollReveal.IsOpen()
    return isOpen
end

function RollReveal.Close()
    if not isOpen then
        return
    end
    isOpen = false
    overlay.Visible = false
    revealToken = revealToken + 1
end

local function applyPayload(payload, rarity)
    setFinalPlate(payload.plate, rarity)

    rarityLabel.Text = string.upper(rarity.name)
    rarityLabel.TextColor3 = rarity.color
    RollReveal.cardStroke.Color = rarity.color
    RollReveal.glow.BackgroundColor3 = rarity.color

    local oneIn = payload.oneIn or Util.OneInFromPercent(payload.chance)
    if rarity.id == "common" or oneIn <= 1 then
        chanceLabel.Text = "ШАНС ВЫПАДЕНИЯ: " .. Util.FormatPercent(payload.chance)
    else
        chanceLabel.Text = string.format(
            "ШАНС ВЫПАДЕНИЯ: %s  •  1 К %d",
            Util.FormatPercent(payload.chance),
            oneIn
        )
    end
    chanceLabel.TextColor3 = rarity.color

    if payload.exactOneIn then
        exactLabel.Text = "КОНКРЕТНО ЭТОТ НОМЕР: 1 К " .. tostring(payload.exactOneIn)
    else
        exactLabel.Text = "СЕРИЯ: " .. rarity.tag
    end

    priceLabel.Text = "ОЦЕНКА СКУПЩИКА: " .. Util.FormatNumber(payload.price) .. " монет"
    luckLabel.Text = string.format("УДАЧА ПРИ ПРОКРУТКЕ: x%.2f", payload.luck or 1)

    if payload.autoSold then
        autoSoldLabel.Visible = true
        autoSoldLabel.Text = "АВТО-ПРОДАНО: +" .. Util.FormatNumber(payload.soldPrice or payload.price) .. " МОНЕТ"
    else
        autoSoldLabel.Visible = false
    end

    newBestLabel.Visible = payload.isNewBest == true
end

function RollReveal.Play(payload)
    if not overlay or type(payload) ~= "table" or not payload.plate then
        return
    end

    if isOpen then
        RollReveal.Close()
    end

    local state = GameState.Get()
    local fast = state and state.passes and state.passes.fast == true
    local effectsEnabled = not state or not state.settings or state.settings.effects ~= false

    local rarity = Config.Rarities[payload.plate.rarity] or Config.Rarities.common
    local token = revealToken + 1
    revealToken = token

    isOpen = true
    closeReadyAt = os.clock() + 0.35
    overlay.Visible = true
    closeButton.Text = payload.autoSold and "ПРОДОЛЖИТЬ" or "ЗАБРАТЬ"

    rarityLabel.Text = "ПРОВЕРЯЕМ БАЗУ..."
    rarityLabel.TextColor3 = Theme.Colors.textDim
    plateLabels.main.Text = "— — —"
    plateLabels.region.Text = "—"
    plateLabels.rarity.Text = ""
    chanceLabel.Text = "ШАНС: —"
    exactLabel.Text = ""
    priceLabel.Text = "ОЦЕНКА: —"
    autoSoldLabel.Visible = false
    newBestLabel.Visible = false
    luckLabel.Text = ""

    scale.Scale = baseScale * 0.9
    TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Scale = baseScale,
    }):Play()

    local steps = fast and 0 or Config.Client.RevealSpinSteps
    local interval = Config.Client.RevealSpinInterval

    task.spawn(function()
        if steps > 0 then
            for _ = 1, steps do
                if not isOpen or token ~= revealToken then
                    return
                end
                local preview = PlateGenerator.Generate("common", "preview")
                plateLabels.main.Text = preview.main
                plateLabels.region.Text = preview.region
                task.wait(interval)
            end
        end

        if not isOpen or token ~= revealToken then
            return
        end

        applyPayload(payload, rarity)

        if effectsEnabled then
            Effects.Flash(rarity.color, 0.3)
            Effects.PlaySound(Config.Client.Sounds.reveal[rarity.id], 0.6)
            if not fast then
                Effects.Shake(Config.Client.Shake[rarity.id], 0.4)
                Effects.Burst(rarity.color, rarity.id == "blat" and 46 or 20, 0.9)
            end
        end

        if not fast and rarity.id == "blat" then
            Effects.Flash(Color3.fromRGB(255, 240, 190), 0.45)
            Effects.Burst(Color3.fromRGB(255, 215, 100), 30, 1.2)
        end

        local autoCloseDelay = Config.Client.AutoCloseDelay[rarity.id]
        if autoCloseDelay and not fast then
            task.delay(autoCloseDelay + 0.5, function()
                if isOpen and token == revealToken then
                    RollReveal.Close()
                end
            end)
        end

        if fast then
            task.delay(2.2, function()
                if isOpen and token == revealToken then
                    RollReveal.Close()
                end
            end)
        end
    end)
end

return RollReveal
