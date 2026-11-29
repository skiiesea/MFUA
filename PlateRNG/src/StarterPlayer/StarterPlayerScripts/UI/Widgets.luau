--[[
    Widgets.luau
    Переиспользуемые элементы UI: кнопки, панели, чипы, прогресс-бары,
    номерные таблички и модальные страницы.
--]]

local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Theme = require(script.Parent.Theme)

local Widgets = {}

local function playUiSound(soundId, volume)
    if not soundId or soundId <= 0 then
        return
    end
    local sound = Instance.new("Sound")
    sound.SoundId = "rbxassetid://" .. tostring(soundId)
    sound.Volume = volume or 0.4
    sound.Parent = SoundService
    sound:Play()
    task.delay(5, function()
        if sound and sound.Parent then
            sound:Destroy()
        end
    end)
end

Widgets.PlayUiSound = playUiSound

function Widgets.Button(parent, options)
    local baseColor = options.color or Theme.Colors.panelLight
    local baseTextColor = options.textColor or Theme.Colors.text

    local button = Theme.Create("TextButton", {
        Parent = parent,
        Size = options.size or UDim2.fromOffset(160, 44),
        Position = options.position,
        AnchorPoint = options.anchorPoint or Vector2.new(0, 0),
        BackgroundColor3 = baseColor,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = options.text or "",
        Font = options.font or Theme.Fonts.bold,
        TextSize = options.fontSize or 15,
        TextColor3 = baseTextColor,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = options.zIndex or 2,
    })

    Theme.Round(button, options.corner or 10)
    Theme.Stroke(
        button,
        options.strokeColor or Theme.Colors.strokeSoft,
        options.strokeThickness or 1,
        options.strokeTransparency or 0
    )

    button:SetAttribute("BaseColor", baseColor)
    button:SetAttribute("BaseTextColor", baseTextColor)

    local function tweenColor(color)
        if button:GetAttribute("Disabled") then
            return
        end
        TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = color }):Play()
    end

    button.MouseEnter:Connect(function()
        tweenColor(Theme.Lighten(baseColor, 0.06))
    end)

    button.MouseLeave:Connect(function()
        tweenColor(baseColor)
    end)

    button.MouseButton1Click:Connect(function()
        if button:GetAttribute("Disabled") then
            return
        end
        playUiSound(Config.Client.Sounds.click, 0.25)
        if options.onClick then
            local ok, errorMessage = pcall(options.onClick, button)
            if not ok then
                warn("[Widgets.Button] " .. tostring(errorMessage))
            end
        end
    end)

    return button
end

function Widgets.SetButtonEnabled(button, enabled)
    if not button then
        return
    end

    button:SetAttribute("Disabled", not enabled)
    button.Active = enabled
    button.TextTransparency = enabled and 0 or 0.35

    local baseColor = button:GetAttribute("BaseColor") or Theme.Colors.panelLight
    local baseTextColor = button:GetAttribute("BaseTextColor") or Theme.Colors.text

    if enabled then
        button.BackgroundColor3 = baseColor
        button.TextColor3 = baseTextColor
    else
        button.BackgroundColor3 = Theme.Colors.panel
        button.TextColor3 = Theme.Colors.textMuted
    end
end

function Widgets.Panel(parent, options)
    local properties = options.properties or {}
    properties.Parent = parent
    if not properties.BackgroundColor3 then
        properties.BackgroundColor3 = options.color or Theme.Colors.panel
    end
    if not properties.BorderSizePixel then
        properties.BorderSizePixel = 0
    end

    local frame = Theme.Create("Frame", properties)
    Theme.Round(frame, options.corner or 12)

    if options.strokeColor ~= false then
        Theme.Stroke(
            frame,
            options.strokeColor or Theme.Colors.strokeSoft,
            options.strokeThickness or 1,
            options.strokeTransparency or 0
        )
    end

    if options.gradient then
        Theme.Gradient(frame, options.gradient, options.gradientRotation or 90)
    end

    return frame
end

function Widgets.Label(parent, options)
    local label = Theme.Create("TextLabel", {
        Parent = parent,
        Size = options.size or UDim2.fromOffset(200, 24),
        Position = options.position,
        AnchorPoint = options.anchorPoint or Vector2.new(0, 0),
        BackgroundTransparency = 1,
        Text = options.text or "",
        Font = options.font or Theme.Fonts.regular,
        TextSize = options.fontSize or 14,
        TextColor3 = options.color or Theme.Colors.text,
        TextXAlignment = options.xAlign or Enum.TextXAlignment.Left,
        TextYAlignment = options.yAlign or Enum.TextYAlignment.Center,
        TextWrapped = options.wrapped == true,
        RichText = options.richText == true,
        TextScaled = options.textScaled == true,
        TextTruncate = options.TextTruncate or Enum.TextTruncate.None,
        LayoutOrder = options.LayoutOrder or 0,
        ZIndex = options.zIndex or 1,
    })

    if options.textScaled then
        local constraint = Instance.new("UITextSizeConstraint")
        constraint.MaxTextSize = options.maxTextSize or 48
        constraint.MinTextSize = options.minTextSize or 10
        constraint.Parent = label
    end

    if options.strokeColor then
        Theme.Stroke(label, options.strokeColor, options.strokeThickness or 1, 0)
    end

    return label
end

function Widgets.Chip(parent, options)
    local width = options.width or 150
    local height = options.height or 46

    local chip = Widgets.Panel(parent, {
        properties = {
            Size = UDim2.fromOffset(width, height),
        },
        corner = 10,
        color = options.color or Theme.Colors.panel,
        strokeColor = options.strokeColor or Theme.Colors.strokeSoft,
    })

    local accentBar = Theme.Create("Frame", {
        Parent = chip,
        Size = UDim2.new(0, 3, 1, -14),
        Position = UDim2.new(0, 9, 0, 7),
        BackgroundColor3 = options.accent or Theme.Colors.accent,
        BorderSizePixel = 0,
    })
    Theme.Round(accentBar, 2)

    local caption = Widgets.Label(chip, {
        Size = UDim2.new(1, -26, 0, 14),
        Position = UDim2.fromOffset(19, 6),
        Text = string.upper(options.caption or "ЗНАЧЕНИЕ"),
        Font = Theme.Fonts.bold,
        TextSize = 9,
        Color = Theme.Colors.textMuted,
    })

    local value = Widgets.Label(chip, {
        Size = UDim2.new(1, -26, 0, 20),
        Position = UDim2.fromOffset(19, 19),
        Text = options.value or "—",
        Font = Theme.Fonts.bold,
        TextSize = options.fontSize or 15,
        Color = options.valueColor or Theme.Colors.text,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    return chip, value, caption
end

function Widgets.ProgressBar(parent, options)
    local width = options.width or UDim2.new(1, 0, 0, 8)
    local track = Theme.Create("Frame", {
        Parent = parent,
        Size = width,
        Position = options.position,
        BackgroundColor3 = options.trackColor or Theme.Colors.bgDeep,
        BorderSizePixel = 0,
    })
    Theme.Round(track, 4)

    local fill = Theme.Create("Frame", {
        Parent = track,
        Size = UDim2.fromScale(options.progress or 0, 1),
        BackgroundColor3 = options.color or Theme.Colors.accent,
        BorderSizePixel = 0,
    })
    Theme.Round(fill, 4)

    if options.gradient then
        Theme.Gradient(fill, options.gradient, 0)
    end

    return track, fill
end

--[[
    Плашка номерного знака. Возвращает frame и таблицу labels,
    чтобы при необходимости можно было обновить текст.
--]]
function Widgets.Plate(parent, options)
    local plate = options.plate
    local rarity = plate and Config.Rarities[plate.rarity] or nil
    local size = options.size or UDim2.fromOffset(300, 120)

    local frame = Theme.Create("Frame", {
        Parent = parent,
        Size = size,
        Position = options.position,
        AnchorPoint = options.anchorPoint or Vector2.new(0, 0),
        BackgroundColor3 = Color3.fromRGB(246, 246, 246),
        BorderSizePixel = 0,
        ZIndex = options.zIndex or 2,
    })
    Theme.Round(frame, options.corner or 9)

    local stroke = Theme.Stroke(
        frame,
        options.strokeColor or (rarity and rarity.color) or Color3.fromRGB(24, 24, 24),
        options.strokeThickness or 4,
        0
    )

    local main = Theme.Create("TextLabel", {
        Parent = frame,
        Size = UDim2.new(0.66, -12, 0.72, 0),
        Position = UDim2.new(0.02, 6, 0.10, 0),
        BackgroundTransparency = 1,
        Font = Theme.Fonts.mono,
        TextScaled = true,
        TextColor3 = Color3.fromRGB(18, 18, 18),
        Text = plate and plate.main or "— — —",
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 3,
    })

    local mainConstraint = Instance.new("UITextSizeConstraint")
    mainConstraint.MaxTextSize = options.maxTextSize or 52
    mainConstraint.MinTextSize = 10
    mainConstraint.Parent = main

    local region = Theme.Create("TextLabel", {
        Parent = frame,
        Size = UDim2.new(0.18, 0, 0.5, 0),
        Position = UDim2.new(0.70, 0, 0.16, 0),
        BackgroundTransparency = 1,
        Font = Theme.Fonts.black,
        TextScaled = true,
        TextColor3 = Color3.fromRGB(18, 18, 18),
        Text = plate and plate.region or "—",
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 3,
    })

    local regionConstraint = Instance.new("UITextSizeConstraint")
    regionConstraint.MaxTextSize = options.maxTextSize and math.floor(options.maxTextSize * 0.62) or 30
    regionConstraint.MinTextSize = 8
    regionConstraint.Parent = region

    local blueStrip = Theme.Create("Frame", {
        Parent = frame,
        Size = UDim2.new(0.10, 0, 1, 0),
        Position = UDim2.new(0.90, 0, 0, 0),
        BackgroundColor3 = Color3.fromRGB(0, 84, 166),
        BorderSizePixel = 0,
        ZIndex = 2,
    })

    local stripCorner = Instance.new("UICorner")
    stripCorner.CornerRadius = UDim.new(0, options.corner or 9)
    stripCorner.Parent = blueStrip

    local rus = Theme.Create("TextLabel", {
        Parent = blueStrip,
        Size = UDim2.new(1, 0, 0.36, 0),
        Position = UDim2.new(0, 0, 0.32, 0),
        BackgroundTransparency = 1,
        Font = Theme.Fonts.bold,
        TextSize = options.rusTextSize or 8,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Text = "RUS",
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 3,
    })

    local shine = Widgets.Label(frame, {
        Size = UDim2.new(0.66, -12, 0.16, 0),
        Position = UDim2.new(0.02, 6, 0.82, 0),
        Text = rarity and string.upper(rarity.name) or "",
        Font = Theme.Fonts.bold,
        TextSize = options.footerTextSize or 9,
        Color = rarity and rarity.color or Theme.Colors.textMuted,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 3,
    })

    return frame, {
        main = main,
        region = region,
        rarity = shine,
        stroke = stroke,
    }
end

function Widgets.ModalPage(parent, options)
    local viewport = Theme.GetViewport()
    local width, height = Theme.GetModalSize()

    local page = Theme.Create("Frame", {
        Parent = parent,
        Size = UDim2.fromOffset(options.width or width, options.height or height),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Theme.Colors.panel,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 31,
    })
    Theme.Round(page, 16)
    Theme.Stroke(page, Theme.Colors.stroke, 1, 0)

    -- Прозрачный блокировщик: клики по пустому месту страницы не должны
    -- закрывать модалку через backdrop.
    Theme.Create("TextButton", {
        Parent = page,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 31,
    })

    local header = Theme.Create("Frame", {
        Parent = page,
        Size = UDim2.new(1, 0, 0, 74),
        BackgroundTransparency = 1,
        ZIndex = 32,
    })

    local title = Widgets.Label(header, {
        Size = UDim2.new(1, -100, 0, 30),
        Position = UDim2.fromOffset(22, 16),
        Text = options.title or "МЕНЮ",
        Font = Theme.Fonts.black,
        TextSize = options.titleSize or 24,
        Color = Theme.Colors.text,
        zIndex = 33,
    })

    local subtitle = Widgets.Label(header, {
        Size = UDim2.new(1, -100, 0, 18),
        Position = UDim2.fromOffset(22, 46),
        Text = options.subtitle or "",
        Font = Theme.Fonts.regular,
        TextSize = 12,
        Color = Theme.Colors.textDim,
        TextTruncate = Enum.TextTruncate.AtEnd,
        zIndex = 33,
    })

    local closeButton = Widgets.Button(header, {
        text = "X",
        size = UDim2.fromOffset(34, 34),
        position = UDim2.new(1, -56, 0, 18),
        fontSize = 14,
        color = Theme.Colors.panelLight,
        onClick = options.onClose,
        zIndex = 33,
    })

    local separator = Theme.Create("Frame", {
        Parent = page,
        Size = UDim2.new(1, -44, 0, 1),
        Position = UDim2.fromOffset(22, 74),
        BackgroundColor3 = Theme.Colors.strokeSoft,
        BorderSizePixel = 0,
        ZIndex = 32,
    })

    local content = Theme.Create("Frame", {
        Parent = page,
        Size = UDim2.new(1, -32, 1, -92),
        Position = UDim2.fromOffset(16, 84),
        BackgroundTransparency = 1,
        ZIndex = 32,
    })

    return page, content, subtitle
end

function Widgets.Scroll(parent, options)
    local scroll = Theme.Create("ScrollingFrame", {
        Parent = parent,
        Size = options.size or UDim2.new(1, 0, 1, 0),
        Position = options.position,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.Colors.stroke,
        CanvasSize = UDim2.fromOffset(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = options.zIndex or 32,
    })

    if options.padding then
        Theme.Padding(scroll, options.padding)
    end

    return scroll
end

function Widgets.Clear(container)
    for _, child in ipairs(container:GetChildren()) do
        if not child:IsA("UIListLayout") and not child:IsA("UIGridLayout") and not child:IsA("UIPadding") and not child:IsA("UICorner") then
            child:Destroy()
        end
    end
end

function Widgets.Divider(parent, position)
    return Theme.Create("Frame", {
        Parent = parent,
        Size = UDim2.new(1, 0, 0, 1),
        Position = position or UDim2.new(0, 0, 0, 0),
        BackgroundColor3 = Theme.Colors.strokeSoft,
        BorderSizePixel = 0,
    })
end

return Widgets
