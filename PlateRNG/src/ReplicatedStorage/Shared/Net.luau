--[[
    Net.luau
    -----------------------------------------------------------------------
    Единый контракт удалённых событий. Сервер вызывает Net.InitServer()
    один раз при старте (создаёт папку ReplicatedStorage/RNG_Remotes),
    клиент использует Net.Get("...") и ждёт появления события.

    КЛИЕНТ -> СЕРВЕР
      RemoteFunction GetState()                 -> snapshot
      RemoteEvent    Roll()
      RemoteEvent    Sell(plateId)
      RemoteEvent    SellAll()
      RemoteEvent    Equip(plateId, slot)       slot = "head" | "wall"
      RemoteEvent    Unequip(slot)
      RemoteEvent    BuyUpgrade(upgradeId)
      RemoteEvent    SetAutoSell(enabled)
      RemoteEvent    SetEffects(enabled)
      RemoteEvent    AcceptQuest()
      RemoteEvent    ClaimQuest()
      RemoteEvent    PromptGamepass(passKey)
      RemoteEvent    PromptProduct(productKey)
      RemoteEvent    Teleport(destination)      "garage" | "lobby"
      RemoteEvent    FinishTutorial()

    СЕРВЕР -> КЛИЕНТ
      RemoteEvent    State(snapshot)
      RemoteEvent    RollResult(payload)
      RemoteEvent    Notify(payload)
      RemoteEvent    Announce(payload)
      RemoteEvent    Dialogue(payload)
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

Net.FolderName = "RNG_Remotes"

Net.Classes = {
    -- client -> server
    GetState = "RemoteFunction",
    Roll = "RemoteEvent",
    Sell = "RemoteEvent",
    SellAll = "RemoteEvent",
    Equip = "RemoteEvent",
    Unequip = "RemoteEvent",
    BuyUpgrade = "RemoteEvent",
    SetAutoSell = "RemoteEvent",
    SetEffects = "RemoteEvent",
    AcceptQuest = "RemoteEvent",
    ClaimQuest = "RemoteEvent",
    PromptGamepass = "RemoteEvent",
    PromptProduct = "RemoteEvent",
    Teleport = "RemoteEvent",
    FinishTutorial = "RemoteEvent",

    -- server -> client
    State = "RemoteEvent",
    RollResult = "RemoteEvent",
    Notify = "RemoteEvent",
    Announce = "RemoteEvent",
    Dialogue = "RemoteEvent",
}

local clientCache = {}

function Net.InitServer()
    local folder = ReplicatedStorage:FindFirstChild(Net.FolderName)
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = Net.FolderName
    end

    for name, className in pairs(Net.Classes) do
        if not folder:FindFirstChild(name) then
            local remote = Instance.new(className)
            remote.Name = name
            remote.Parent = folder
        end
    end

    folder.Parent = ReplicatedStorage
    return folder
end

function Net.Get(name)
    assert(Net.Classes[name] ~= nil, "Net: неизвестный remote " .. tostring(name))

    if clientCache[name] then
        return clientCache[name]
    end

    local folder = ReplicatedStorage:WaitForChild(Net.FolderName, 30)
    assert(folder, "Net: папка " .. Net.FolderName .. " не появилась за 30 секунд")

    local remote = folder:WaitForChild(name, 15)
    assert(remote, "Net: remote " .. name .. " не появился")

    clientCache[name] = remote
    return remote
end

return Net
