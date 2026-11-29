--[[
    ClientBootstrap.client.luau
    -----------------------------------------------------------------------
    Точка входа клиента:
      1. Слушаем состояние (GameState).
      2. Строим весь UI кодом (ScreenRoot).
      3. Подключаем серверные события к UI-модулям.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

local GameState = require(script.Parent.Controllers.GameState)
local Notifications = require(script.Parent.UI.Notifications)
local QuestView = require(script.Parent.UI.QuestView)
local RollReveal = require(script.Parent.UI.RollReveal)
local ScreenRoot = require(script.Parent.UI.ScreenRoot)

GameState.Init()
ScreenRoot.Init()

Net.Get("Notify").OnClientEvent:Connect(function(payload)
    Notifications.Push(payload)
end)

Net.Get("Announce").OnClientEvent:Connect(function(payload)
    Notifications.Announce(payload)
end)

Net.Get("Dialogue").OnClientEvent:Connect(function(payload)
    QuestView.ShowDialogue(payload)
end)

Net.Get("RollResult").OnClientEvent:Connect(function(payload)
    RollReveal.Play(payload)
end)

print("[ClientBootstrap] UI готов. Игрок: " .. Players.LocalPlayer.Name)
