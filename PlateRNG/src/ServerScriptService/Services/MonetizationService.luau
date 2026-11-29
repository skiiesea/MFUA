--[[
    MonetizationService.luau
    -----------------------------------------------------------------------
    Геймпассы и developer products.

    ID в Config по умолчанию 0. Пока ID не заменён:
      * покупка не открывается,
      * игрок получает понятное уведомление,
      * сервер пишет warn в лог.

    ProcessReceipt живёт в GameService, потому что для выдачи награды нужен
    доступ к профилю и инвентарю.
--]]

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local MonetizationService = {}

local passCache = {}

local function defaultPasses()
    return {
        vip = false,
        luck = false,
        fast = false,
        autosell = false,
    }
end

function MonetizationService.GetPasses(player)
    local cached = passCache[player.UserId]
    if cached then
        return cached
    end
    local passes = defaultPasses()
    passCache[player.UserId] = passes
    return passes
end

function MonetizationService.RefreshPasses(player)
    local passes = defaultPasses()

    for key, passConfig in pairs(Config.Gamepasses) do
        if passConfig.id > 0 then
            local ok, owns = pcall(function()
                return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passConfig.id)
            end)
            if ok then
                passes[key] = owns == true
            else
                warn("[MonetizationService] Не удалось проверить геймпасс " .. key .. ": " .. tostring(owns))
            end
        end
    end

    passCache[player.UserId] = passes
    return passes
end

function MonetizationService.GetGamepassKeyById(passId)
    for key, passConfig in pairs(Config.Gamepasses) do
        if passConfig.id == passId and passId > 0 then
            return key, passConfig
        end
    end
    return nil, nil
end

function MonetizationService.GetProductByProductId(productId)
    for key, productConfig in pairs(Config.Products) do
        if productConfig.id == productId and productId > 0 then
            return key, productConfig
        end
    end
    return nil, nil
end

function MonetizationService.PromptGamepass(player, passKey)
    local passConfig = Config.Gamepasses[passKey]
    if not passConfig then
        return false, "Неизвестный товар."
    end
    if passConfig.id <= 0 then
        return false, "ID геймпасса не настроен. Добавьте его в Config.Gamepasses."
    end

    local passes = MonetizationService.GetPasses(player)
    if passes[passKey] then
        return false, "Этот геймпасс уже куплен."
    end

    local ok, errorMessage = pcall(function()
        MarketplaceService:PromptGamePassPurchase(player, passConfig.id)
    end)
    if not ok then
        return false, "Не удалось открыть покупку: " .. tostring(errorMessage)
    end

    return true
end

function MonetizationService.PromptProduct(player, productKey)
    local productConfig = Config.Products[productKey]
    if not productConfig then
        return false, "Неизвестный товар."
    end
    if productConfig.id <= 0 then
        return false, "ID developer product не настроен. Добавьте его в Config.Products."
    end

    local ok, errorMessage = pcall(function()
        MarketplaceService:PromptProductPurchase(player, productConfig.id)
    end)
    if not ok then
        return false, "Не удалось открыть покупку: " .. tostring(errorMessage)
    end

    return true
end

function MonetizationService.ClearPlayer(player)
    passCache[player.UserId] = nil
end

function MonetizationService.GetPassDisplayName(passKey)
    local passConfig = Config.Gamepasses[passKey]
    return passConfig and passConfig.name or passKey
end

return MonetizationService
