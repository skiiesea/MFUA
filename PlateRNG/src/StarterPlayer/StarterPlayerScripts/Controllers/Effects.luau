--[[
    Effects.luau
    Экранные эффекты: вспышка, тряска камеры, разлетающиеся частицы, звуки.
    Уважает настройку игрока «Эффекты».
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local Effects = {}

local player = Players.LocalPlayer
local flash = nil
local particleLayer = nil
local enabled = true
local shakeToken = 0

function Effects.Init(screenGui)
    flash = Instance.new("Frame")
    flash.Name = "Flash"
    flash.Size = UDim2.fromScale(1, 1)
    flash.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    flash.BackgroundTransparency = 1
    flash.BorderSizePixel = 0
    flash.Visible = false
    flash.ZIndex = 55
    flash.Parent = screenGui

    particleLayer = Instance.new("Frame")
    particleLayer.Name = "Particles"
    particleLayer.Size = UDim2.fromScale(1, 1)
    particleLayer.BackgroundTransparency = 1
    particleLayer.ClipsDescendants = false
    particleLayer.ZIndex = 54
    particleLayer.Parent = screenGui
end

function Effects.SetEnabled(value)
    enabled = value ~= false
    if not enabled and flash then
        flash.Visible = false
        flash.BackgroundTransparency = 1
    end
end

function Effects.IsEnabled()
    return enabled
end

function Effects.Flash(color, duration)
    if not enabled or not flash then
        return
    end

    local length = duration or 0.35
    flash.BackgroundColor3 = color or Color3.fromRGB(255, 255, 255)
    flash.BackgroundTransparency = 0.3
    flash.Visible = true

    TweenService:Create(flash, TweenInfo.new(length, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundTransparency = 1,
    }):Play()

    task.delay(length + 0.05, function()
        if flash then
            flash.Visible = false
        end
    end)
end

function Effects.Shake(power, duration)
    if not enabled or not power or power <= 0 then
        return
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return
    end

    shakeToken = shakeToken + 1
    local myToken = shakeToken
    local total = duration or 0.35

    task.spawn(function()
        local elapsed = 0
        while elapsed < total and shakeToken == myToken do
            local deltaTime = RunService.RenderStepped:Wait()
            elapsed = elapsed + deltaTime
            local decay = math.max(0, 1 - elapsed / total)
            humanoid.CameraOffset = Vector3.new(
                (math.random() - 0.5) * power * decay,
                (math.random() - 0.5) * power * decay,
                (math.random() - 0.5) * power * 0.4 * decay
            )
        end

        if shakeToken == myToken and humanoid and humanoid.Parent then
            humanoid.CameraOffset = Vector3.zero
        end
    end)
end

function Effects.Burst(color, count, duration)
    if not enabled or not particleLayer then
        return
    end

    local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
    local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
    local total = count or 26

    for index = 1, total do
        local size = math.random(4, 10)
        local particle = Instance.new("Frame")
        particle.Size = UDim2.fromOffset(size, size)
        particle.Position = UDim2.fromOffset(center.X, center.Y)
        particle.BackgroundColor3 = color
        particle.BorderSizePixel = 0
        particle.ZIndex = 56
        particle.Parent = particleLayer

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 4)
        corner.Parent = particle

        local angle = math.random() * math.pi * 2
        local distance = math.random(120, 380)
        local targetX = center.X + math.cos(angle) * distance
        local targetY = center.Y + math.sin(angle) * distance

        TweenService:Create(particle, TweenInfo.new(
            duration or 0.8 + math.random() * 0.4,
            Enum.EasingStyle.Quad,
            Enum.EasingDirection.Out
        ), {
            Position = UDim2.fromOffset(targetX, targetY),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(1, 1),
        }):Play()

        task.delay(1.6, function()
            if particle and particle.Parent then
                particle:Destroy()
            end
        end)
    end
end

function Effects.PlaySound(soundId, volume)
    if not enabled or not soundId or soundId <= 0 then
        return
    end

    local sound = Instance.new("Sound")
    sound.SoundId = "rbxassetid://" .. tostring(soundId)
    sound.Volume = volume or 0.5
    sound.Parent = SoundService
    sound:Play()

    task.delay(6, function()
        if sound and sound.Parent then
            sound:Destroy()
        end
    end)
end

return Effects
