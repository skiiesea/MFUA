--[[
    GameState.luau
    Клиентское зеркало серверного snapshot. Единственный источник данных
    для UI. Обновляется remote-событием State (и одним запросом GetState
    при загрузке).
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)

local GameState = {}

GameState.Changed = Signal.new()
GameState.data = nil

local initialized = false

function GameState.Apply(snapshot)
    if type(snapshot) ~= "table" then
        return
    end
    GameState.data = snapshot
    GameState.Changed:Fire(snapshot)
end

function GameState.Init()
    if initialized then
        return
    end
    initialized = true

    Net.Get("State").OnClientEvent:Connect(function(snapshot)
        GameState.Apply(snapshot)
    end)

    task.spawn(function()
        for _ = 1, 6 do
            local ok, snapshot = pcall(function()
                return Net.Get("GetState"):InvokeServer()
            end)
            if ok and type(snapshot) == "table" then
                GameState.Apply(snapshot)
                return
            end
            task.wait(1.5)
        end
        warn("[GameState] Не удалось получить начальное состояние.")
    end)
end

function GameState.Get()
    return GameState.data
end

function GameState.WaitForData(timeout)
    local waited = 0
    local limit = timeout or 20
    while not GameState.data and waited < limit do
        task.wait(0.1)
        waited = waited + 0.1
    end
    return GameState.data
end

return GameState
