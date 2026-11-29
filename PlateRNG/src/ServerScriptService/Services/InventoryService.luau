--[[
    InventoryService.luau
    Чистые операции над коллекцией номеров. Не отправляет remote-события,
    этим занимается GameService.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local EconomyService = require(script.Parent.EconomyService)

local InventoryService = {}

function InventoryService.GetCapacity(data)
    return EconomyService.GetSlots(data)
end

function InventoryService.Count(data)
    return #data.inventory
end

function InventoryService.IsFull(data)
    return #data.inventory >= InventoryService.GetCapacity(data)
end

function InventoryService.Add(data, plate)
    if type(plate) ~= "table" or not Config.Rarities[plate.rarity] then
        return false, "invalid_plate"
    end
    if #data.inventory >= Config.Meta.MaxInventoryHardCap then
        return false, "hard_cap"
    end
    if InventoryService.IsFull(data) then
        return false, "full"
    end

    table.insert(data.inventory, plate)
    return true
end

function InventoryService.Find(data, plateId)
    if type(plateId) ~= "string" then
        return nil, nil
    end
    for index, plate in ipairs(data.inventory) do
        if plate.id == plateId then
            return plate, index
        end
    end
    return nil, nil
end

function InventoryService.Remove(data, plateId)
    local plate, index = InventoryService.Find(data, plateId)
    if not plate or not index then
        return nil
    end
    table.remove(data.inventory, index)
    return plate
end

function InventoryService.GetEquipped(data, slot)
    if slot ~= "head" and slot ~= "wall" then
        return nil
    end
    local plateId = data.equipped[slot]
    if not plateId then
        return nil
    end
    local plate = InventoryService.Find(data, plateId)
    return plate
end

function InventoryService.ClearInvalidEquips(data)
    local head = data.equipped.head
    local wall = data.equipped.wall

    if head and not InventoryService.Find(data, head) then
        data.equipped.head = nil
    end
    if wall and not InventoryService.Find(data, wall) then
        data.equipped.wall = nil
    end
end

function InventoryService.IsJunk(rarityId)
    return Config.Economy.JunkRarities[rarityId] == true
end

function InventoryService.SortPlates(list)
    local copy = table.clone(list)
    table.sort(copy, function(left, right)
        local leftRarity = Config.Rarities[left.rarity]
        local rightRarity = Config.Rarities[right.rarity]
        local leftIndex = leftRarity and leftRarity.index or 0
        local rightIndex = rightRarity and rightRarity.index or 0

        if leftIndex ~= rightIndex then
            return leftIndex > rightIndex
        end
        if left.rolledAt ~= right.rolledAt then
            return (left.rolledAt or 0) > (right.rolledAt or 0)
        end
        return left.code < right.code
    end)
    return copy
end

function InventoryService.SellJunk(data, passes)
    local sold = {}
    local totalPrice = 0
    local index = 1

    while index <= #data.inventory do
        local plate = data.inventory[index]
        local isEquipped = data.equipped.head == plate.id or data.equipped.wall == plate.id
        if InventoryService.IsJunk(plate.rarity) and not isEquipped then
            local price = EconomyService.GetSellPrice(plate, data, passes)
            totalPrice = totalPrice + price
            table.insert(sold, plate)
            table.remove(data.inventory, index)
        else
            index = index + 1
        end
    end

    return sold, totalPrice
end

return InventoryService
