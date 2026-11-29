--[[
    Bootstrap.server.luau
    -----------------------------------------------------------------------
    Точка входа сервера. Порядок важен:
      1. Создаём Remotes.
      2. Инициализируем GameService (подписки на события).
      3. Инициализируем NPC и гаражи.
      4. Загружаем игроков, проверяем пассы, выдаём состояние.
      5. Автосейв и сохранение при закрытии сервера.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)

local Services = script.Parent:WaitForChild("Services")
local DataService = require(Services.DataService)
local GameService = require(Services.GameService)
local MonetizationService = require(Services.MonetizationService)
local NPCService = require(Services.NPCService)
local PlotService = require(Services.PlotService)

Net.InitServer()
GameService.Init()

NPCService.Init(function(player, npcId)
    GameService.ShowDialogue(player, npcId)
end)

PlotService.Init()

local function onPlayerAdded(player)
    -- Подписываемся на респавн до загрузки профиля, чтобы не пропустить character.
    player.CharacterAdded:Connect(function(character)
        GameService.OnCharacterAdded(player, character)
    end)

    local data = DataService.Load(player)
    if not data then
        return
    end

    MonetizationService.RefreshPasses(player)
    GameService.OnPlayerReady(player)

    if player.Character then
        GameService.OnCharacterAdded(player, player.Character)
    end
end

Players.PlayerAdded:Connect(function(player)
    task.spawn(onPlayerAdded, player)
end)

for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
    GameService.OnPlayerRemoving(player)
end)

-- Автосейв. DataService.Save сам защищён от параллельных записей.
task.spawn(function()
    while true do
        task.wait(Config.Meta.AutoSaveInterval)
        for _, player in ipairs(Players:GetPlayers()) do
            if DataService.Get(player) then
                local currentPlayer = player
                task.spawn(function()
                    DataService.Save(currentPlayer)
                end)
            end
        end
    end
end)

game:BindToClose(function()
    local players = Players:GetPlayers()
    for _, player in ipairs(players) do
        if DataService.Get(player) then
            local currentPlayer = player
            task.spawn(function()
                DataService.Save(currentPlayer, true)
            end)
        end
    end

    if #players > 0 then
        task.wait(10)
    end
end)

print(string.format("[Bootstrap] %s v%s запущен.", Config.Meta.GameName, Config.Meta.Version))
