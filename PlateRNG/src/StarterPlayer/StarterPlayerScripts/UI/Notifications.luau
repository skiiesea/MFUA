--[[
    Notifications.luau
    Тосты и глобальные анонсы. Глобальные анонсы дублируются в чат
    через TextChatService (если используется новая чат-система).
--]]

local TweenService = game:GetService("TweenService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)

local Notifications = {}

local toastContainer = nil
local announceContainer = nil
local isMobile = false

local KIND_COLORS = {
    info = Theme.Colors.blue,
    success = Theme.Colors.green,
    warning = Theme.Colors.accent,
    error = Theme.Colors.red,
    quest = Theme.Colors.purple,
}

local function countToasts()
    local count = 0
    for _, child in ipairs(toastContainer:GetChildren()) do
        if child:IsA("CanvasGroup") then
            count = count + 1
        end
    end
    return count
end

local function removeToast(toast)
    if not toast or not toast.Parent then
        return
    end
    local tween = TweenService:Create(toast, TweenInfo.new(0.2), { GroupTransparency = 1 })
    tween:Play()
    tween.Completed:Connect(function()
        if toast and toast.Parent then
            toast:Destroy()
        end
    end)
end

function Notifications.Init(screenGui, mobile)
    isMobile = mobile == true

    toastContainer = Instance.new("Frame")
    toastContainer.Name = "Toasts"
    toastContainer.Size = UDim2.fromOffset(320, 380)
    toastContainer.Position = UDim2.new(1, -16, 1, isMobile and -86 or -20)
    toastContainer.AnchorPoint = Vector2.new(1, 1)
    toastContainer.BackgroundTransparency = 1
    toastContainer.ZIndex = 70
    toastContainer.Parent = screenGui

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    layout.Padding = UDim.new(0, 8)
    layout.Parent = toastContainer

    announceContainer = Instance.new("Frame")
    announceContainer.Name = "Announcements"
    announceContainer.Size = UDim2.new(1, -32, 0, 110)
    local viewport = Theme.GetViewport()
    local announceY = 88
    if isMobile then
        announceY = viewport.X > viewport.Y and 64 or 168
    end
    announceContainer.Position = UDim2.new(0, 16, 0, announceY)
    announceContainer.BackgroundTransparency = 1
    announceContainer.ZIndex = 71
    announceContainer.Parent = screenGui
end

function Notifications.Push(payload)
    if not toastContainer or type(payload) ~= "table" then
        return
    end

    while countToasts() >= Config.Client.MaxToasts do
        local oldest = nil
        for _, child in ipairs(toastContainer:GetChildren()) do
            if child:IsA("CanvasGroup") then
                oldest = child
                break
            end
        end
        if oldest then
            oldest:Destroy()
        else
            break
        end
    end

    local kind = payload.kind or "info"
    local color = KIND_COLORS[kind] or Theme.Colors.blue

    local toast = Instance.new("CanvasGroup")
    toast.Size = UDim2.fromOffset(math.min(320, Theme.GetViewport().X - 32), 74)
    toast.BackgroundTransparency = 1
    toast.GroupTransparency = 1
    toast.ZIndex = 72
    toast.Parent = toastContainer

    local card = Theme.Create("Frame", {
        Parent = toast,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Theme.Colors.panel,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
    })
    Theme.Round(card, 10)
    Theme.Stroke(card, color, 1, 0.45)

    local accent = Theme.Create("Frame", {
        Parent = card,
        Size = UDim2.new(0, 4, 1, -16),
        Position = UDim2.fromOffset(8, 8),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
    })
    Theme.Round(accent, 2)

    local title = Widgets.Label(card, {
        Size = UDim2.new(1, -30, 0, 20),
        Position = UDim2.fromOffset(20, 8),
        Text = payload.title or "УВЕДОМЛЕНИЕ",
        Font = Theme.Fonts.bold,
        TextSize = 12,
        Color = color,
        zIndex = 73,
    })

    local text = Widgets.Label(card, {
        Size = UDim2.new(1, -30, 0, 38),
        Position = UDim2.fromOffset(20, 27),
        Text = payload.text or "",
        Font = Theme.Fonts.regular,
        TextSize = 12,
        Color = Theme.Colors.text,
        wrapped = true,
        zIndex = 73,
    })

    local scale = Instance.new("UIScale")
    scale.Scale = 0.94
    scale.Parent = toast

    TweenService:Create(toast, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        GroupTransparency = 0,
    }):Play()

    TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Scale = 1,
    }):Play()

    task.delay(payload.duration or Config.Client.ToastDuration, function()
        removeToast(toast)
    end)

    if payload.sound and payload.sound > 0 then
        Widgets.PlayUiSound(payload.sound, 0.3)
    end
end

local function sendChatMessage(message)
    if not Config.Features.ChatSystemMessages then
        return
    end

    local channels = TextChatService:FindFirstChild("TextChannels")
    local general = channels and channels:FindFirstChild("RBXGeneral")
    if general and general:IsA("TextChannel") then
        pcall(function()
            general:DisplaySystemMessage(message)
        end)
    end
end

local function playAnnounceSound(isBlat)
    local soundId = isBlat and Config.Client.Sounds.announce or Config.Client.Sounds.quest
    if soundId and soundId > 0 then
        Widgets.PlayUiSound(soundId, 0.5)
    end
end

function Notifications.Announce(payload)
    if not announceContainer or type(payload) ~= "table" then
        return
    end

    local viewport = Theme.GetViewport()
    local isBlat = payload.kind == "blat"
    local color = isBlat and Theme.Colors.accent or Theme.Colors.blue

    local banner = Instance.new("CanvasGroup")
    banner.Size = UDim2.fromOffset(math.min(720, viewport.X - 32), 92)
    banner.Position = UDim2.fromScale(0.5, 0)
    banner.AnchorPoint = Vector2.new(0.5, 0)
    banner.BackgroundTransparency = 1
    banner.GroupTransparency = 1
    banner.ZIndex = 72
    banner.Parent = announceContainer

    local card = Theme.Create("Frame", {
        Parent = banner,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Theme.Colors.panel,
        BorderSizePixel = 0,
    })
    Theme.Round(card, 14)
    Theme.Stroke(card, color, 2, 0.15)

    if isBlat then
        Theme.Gradient(card, ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(58, 43, 16)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(38, 31, 22)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(58, 43, 16)),
        }), 90)
    end

    local headline
    local subline

    if isBlat then
        headline = "БЛАТНОЙ НОМЕР • " .. tostring(payload.playerName or "Игрок")
        subline = payload.plate and payload.plate.code or "—"
        if payload.oneIn and payload.oneIn > 0 then
            subline = subline .. "   •   1 к " .. tostring(payload.oneIn)
        end
        sendChatMessage(string.format("[БЛАТ] %s выбил %s (шанс 1 к %d)", payload.playerName or "Игрок", payload.plate and payload.plate.code or "—", payload.oneIn or 0))
    else
        headline = "СЮЖЕТ • " .. tostring(payload.playerName or "Игрок")
        subline = tostring(payload.text or "")
        sendChatMessage(string.format("[СЮЖЕТ] %s %s", payload.playerName or "Игрок", payload.text or ""))
    end

    local headlineLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -32, 0, 20),
        Position = UDim2.fromOffset(16, 10),
        Text = string.upper(headline),
        Font = Theme.Fonts.black,
        TextSize = 12,
        Color = color,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 73,
    })

    local sublineLabel = Widgets.Label(card, {
        Size = UDim2.new(1, -32, 0, 34),
        Position = UDim2.fromOffset(16, 30),
        Text = subline,
        Font = isBlat and Theme.Fonts.mono or Theme.Fonts.bold,
        TextSize = isBlat and 24 or 18,
        Color = isBlat and Theme.Colors.accent or Theme.Colors.text,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 73,
    })

    local note = Widgets.Label(card, {
        Size = UDim2.new(1, -32, 0, 16),
        Position = UDim2.new(0, 16, 1, -22),
        Text = isBlat and "СПЕЦСЕРИЯ • ВЕСЬ СЕРВЕР ВИДЕЛ ЭТО" or "НОВАЯ ЛОКАЦИЯ ОТКРЫТА",
        Font = Theme.Fonts.bold,
        TextSize = 9,
        Color = Theme.Colors.textMuted,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 73,
    })

    local scale = Instance.new("UIScale")
    scale.Scale = 0.92
    scale.Parent = banner

    TweenService:Create(banner, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        GroupTransparency = 0,
    }):Play()

    TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Scale = 1,
    }):Play()

    playAnnounceSound(isBlat)

    task.delay(Config.Client.AnnounceDuration, function()
        if banner and banner.Parent then
            local fade = TweenService:Create(banner, TweenInfo.new(0.3), { GroupTransparency = 1 })
            fade:Play()
            fade.Completed:Connect(function()
                if banner and banner.Parent then
                    banner:Destroy()
                end
            end)
        end
    end)
end

return Notifications


