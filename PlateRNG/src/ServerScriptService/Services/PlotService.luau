--[[
    PlotService.luau
    -----------------------------------------------------------------------
    Личный гараж игрока:
      * клонирует ReplicatedStorage/Assets/GarageTemplate,
      * расставляет гаражи сеткой,
      * показывает лучший номер на стене,
      * строит табличку над головой,
      * телепортирует в гараж и обратно.

    Если шаблон гаража отсутствует, фича мягко отключается: игрок всё равно
    может повесить номер над головой.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local InventoryService = require(script.Parent.InventoryService)

local PlotService = {}

local template = nil
local garagesFolder = nil
local plots = {}
local usedSlots = {}
local warnedMissingTemplate = false

local function getDisplayPart(plotModel)
    return plotModel:FindFirstChild("Display", true)
        or plotModel:FindFirstChild("Wall", true)
        or plotModel:FindFirstChildWhichIsA("BasePart", true)
end

local function createDisplayGui(plotModel, player)
    local displayPart = getDisplayPart(plotModel)
    if not displayPart then
        return nil
    end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "PlateShowcase"
    billboard.Size = UDim2.fromOffset(420, 200)
    billboard.StudsOffsetWorldSpace = Vector3.new(0, 2, 0)
    billboard.AlwaysOnTop = true
    billboard.LightInfluence = 0
    billboard.MaxDistance = 90
    billboard.Adornee = displayPart

    local root = Instance.new("Frame")
    root.Name = "Root"
    root.Size = UDim2.fromScale(1, 1)
    root.BackgroundTransparency = 1
    root.Parent = billboard

    local ownerBar = Instance.new("Frame")
    ownerBar.Name = "OwnerBar"
    ownerBar.Size = UDim2.new(1, 0, 0, 32)
    ownerBar.BackgroundColor3 = Color3.fromRGB(12, 15, 22)
    ownerBar.BackgroundTransparency = 0.15
    ownerBar.BorderSizePixel = 0
    ownerBar.Parent = root

    local ownerCorner = Instance.new("UICorner")
    ownerCorner.CornerRadius = UDim.new(0, 8)
    ownerCorner.Parent = ownerBar

    local ownerLabel = Instance.new("TextLabel")
    ownerLabel.Name = "Owner"
    ownerLabel.Size = UDim2.new(1, -16, 1, 0)
    ownerLabel.Position = UDim2.fromOffset(8, 0)
    ownerLabel.BackgroundTransparency = 1
    ownerLabel.Font = Enum.Font.GothamBold
    ownerLabel.TextSize = 16
    ownerLabel.TextColor3 = Color3.fromRGB(238, 242, 250)
    ownerLabel.TextXAlignment = Enum.TextXAlignment.Center
    ownerLabel.Text = player.DisplayName .. " • личный гараж"
    ownerLabel.Parent = ownerBar

    local plateFrame = Instance.new("Frame")
    plateFrame.Name = "Plate"
    plateFrame.Size = UDim2.new(1, 0, 0, 120)
    plateFrame.Position = UDim2.fromOffset(0, 40)
    plateFrame.BackgroundColor3 = Color3.fromRGB(246, 246, 246)
    plateFrame.BorderSizePixel = 0
    plateFrame.Parent = root

    local plateCorner = Instance.new("UICorner")
    plateCorner.CornerRadius = UDim.new(0, 10)
    plateCorner.Parent = plateFrame

    local plateStroke = Instance.new("UIStroke")
    plateStroke.Name = "RarityStroke"
    plateStroke.Color = Color3.fromRGB(20, 20, 20)
    plateStroke.Thickness = 6
    plateStroke.Parent = plateFrame

    local mainLabel = Instance.new("TextLabel")
    mainLabel.Name = "Main"
    mainLabel.BackgroundTransparency = 1
    mainLabel.Size = UDim2.new(0.72, -16, 0.68, 0)
    mainLabel.Position = UDim2.new(0.02, 8, 0.10, 0)
    mainLabel.Font = Enum.Font.Code
    mainLabel.TextScaled = true
    mainLabel.TextColor3 = Color3.fromRGB(18, 18, 18)
    mainLabel.Text = "— — —"
    mainLabel.TextXAlignment = Enum.TextXAlignment.Center
    mainLabel.Parent = plateFrame

    local mainConstraint = Instance.new("UITextSizeConstraint")
    mainConstraint.MaxTextSize = 58
    mainConstraint.MinTextSize = 18
    mainConstraint.Parent = mainLabel

    local regionLabel = Instance.new("TextLabel")
    regionLabel.Name = "Region"
    regionLabel.BackgroundTransparency = 1
    regionLabel.Size = UDim2.new(0.22, 0, 0.55, 0)
    regionLabel.Position = UDim2.new(0.75, 0, 0.20, 0)
    regionLabel.Font = Enum.Font.GothamBlack
    regionLabel.TextScaled = true
    regionLabel.TextColor3 = Color3.fromRGB(18, 18, 18)
    regionLabel.Text = "—"
    regionLabel.Parent = plateFrame

    local regionConstraint = Instance.new("UITextSizeConstraint")
    regionConstraint.MaxTextSize = 38
    regionConstraint.MinTextSize = 14
    regionConstraint.Parent = regionLabel

    local rarityLabel = Instance.new("TextLabel")
    rarityLabel.Name = "Rarity"
    rarityLabel.BackgroundTransparency = 1
    rarityLabel.Size = UDim2.new(1, 0, 0, 28)
    rarityLabel.Position = UDim2.fromOffset(0, 168)
    rarityLabel.Font = Enum.Font.GothamBold
    rarityLabel.TextSize = 14
    rarityLabel.TextColor3 = Color3.fromRGB(255, 196, 64)
    rarityLabel.Text = "СВОБОДНОЕ МЕСТО — ПОВЕСЬ НОМЕР"
    rarityLabel.TextXAlignment = Enum.TextXAlignment.Center
    rarityLabel.Parent = root

    billboard.Parent = displayPart
    return billboard
end

local function updateDisplay(player, plate, passes)
    local plot = plots[player.UserId]
    if not plot then
        return false
    end

    local billboard = plot.display
    if not billboard then
        return false
    end

    local root = billboard:FindFirstChild("Root")
    local plateFrame = root and root:FindFirstChild("Plate")
    local mainLabel = plateFrame and plateFrame:FindFirstChild("Main")
    local regionLabel = plateFrame and plateFrame:FindFirstChild("Region")
    local rarityLabel = root and root:FindFirstChild("Rarity")
    local ownerLabel = root and root:FindFirstChild("OwnerBar") and root.OwnerBar:FindFirstChild("Owner")
    local stroke = plateFrame and plateFrame:FindFirstChild("RarityStroke")

    if not plateFrame or not mainLabel or not regionLabel or not rarityLabel then
        return false
    end

    if ownerLabel then
        ownerLabel.Text = player.DisplayName .. " • личный гараж"
        if passes and passes.vip then
            ownerLabel.TextColor3 = Color3.fromRGB(255, 196, 64)
        else
            ownerLabel.TextColor3 = Color3.fromRGB(238, 242, 250)
        end
    end

    if plate then
        local rarity = Config.Rarities[plate.rarity] or Config.Rarities.common
        mainLabel.Text = plate.main
        regionLabel.Text = plate.region
        rarityLabel.Text = string.upper(rarity.name) .. " • " .. rarity.tag
        rarityLabel.TextColor3 = rarity.color
        if stroke then
            stroke.Color = rarity.color
        end
    else
        mainLabel.Text = "— — —"
        regionLabel.Text = "—"
        rarityLabel.Text = "СВОБОДНОЕ МЕСТО — ПОВЕСЬ НОМЕР"
        rarityLabel.TextColor3 = Color3.fromRGB(160, 172, 190)
        if stroke then
            stroke.Color = Color3.fromRGB(40, 44, 52)
        end
    end

    return true
end

local function acquireSlot()
    for slot = 1, Config.Plots.MaxSlots do
        if not usedSlots[slot] then
            usedSlots[slot] = true
            return slot
        end
    end
    return nil
end

local function slotToCFrame(slot)
    local index = slot - 1
    local columns = math.max(1, Config.Plots.Columns)
    local column = index % columns
    local row = math.floor(index / columns)
    local position = Config.Plots.Origin + Vector3.new(
        column * Config.Plots.Spacing.X,
        0,
        row * Config.Plots.Spacing.Z
    )

    -- Чётные ряды смотрят в +Z, нечётные развёрнуты в -Z.
    -- Так гаражи образуют парные «переулки», а не смотрят в стену соседа.
    local yaw = (row % 2 == 1) and math.pi or 0
    return CFrame.new(position) * CFrame.Angles(0, yaw, 0)
end

function PlotService.Init()
    if not Config.Plots.Enabled or not Config.Features.GaragePlots then
        return
    end

    garagesFolder = workspace:FindFirstChild("Garages")
    if not garagesFolder then
        garagesFolder = Instance.new("Folder")
        garagesFolder.Name = "Garages"
        garagesFolder.Parent = workspace
    end

    local assets = ReplicatedStorage:FindFirstChild("Assets")
    template = assets and assets:FindFirstChild(Config.Plots.TemplateName)

    if not template then
        warn("[PlotService] Не найден ReplicatedStorage/Assets/" .. Config.Plots.TemplateName .. ". Гаражи отключены, номер можно повесить только над головой.")
    end
end

function PlotService.HasPlot(player)
    return plots[player.UserId] ~= nil
end

function PlotService.EnsurePlot(player, data, passes)
    if not Config.Plots.Enabled or not Config.Features.GaragePlots then
        return nil
    end
    if plots[player.UserId] then
        return plots[player.UserId].model
    end
    if not template then
        if not warnedMissingTemplate then
            warnedMissingTemplate = true
            warn("[PlotService] Шаблон гаража отсутствует — фича недоступна.")
        end
        return nil
    end

    local slot = acquireSlot()
    if not slot then
        return nil
    end

    local plot = template:Clone()
    plot.Name = "Garage_" .. tostring(player.UserId)

    local base = plot:FindFirstChild("Base", true)
    if base and plot:IsA("Model") then
        plot.PrimaryPart = base
    end

    plot:SetAttribute("OwnerUserId", player.UserId)
    plot.Parent = garagesFolder
    plot:PivotTo(slotToCFrame(slot))

    local display = createDisplayGui(plot, player)
    plots[player.UserId] = {
        model = plot,
        slot = slot,
        display = display,
    }

    local wallPlate = data and InventoryService.GetEquipped(data, "wall") or nil
    updateDisplay(player, wallPlate, passes)

    return plot
end

function PlotService.Release(player)
    local plot = plots[player.UserId]
    if not plot then
        return
    end
    if plot.model then
        plot.model:Destroy()
    end
    if plot.slot then
        usedSlots[plot.slot] = nil
    end
    plots[player.UserId] = nil
end

function PlotService.UpdateWall(player, plate, passes)
    return updateDisplay(player, plate, passes)
end

function PlotService.ApplyVipName(player, isVip)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return
    end

    if isVip then
        humanoid.DisplayName = "VIP • " .. player.DisplayName
    else
        humanoid.DisplayName = player.DisplayName
    end
end

local function applyVipBadge(player, isVip)
    local character = player.Character
    local head = character and character:FindFirstChild("Head")
    if not head then
        return
    end

    local existing = head:FindFirstChild("VipBadge")
    if existing then
        existing:Destroy()
    end
    if not isVip then
        return
    end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "VipBadge"
    billboard.Size = UDim2.fromOffset(96, 30)
    billboard.StudsOffset = Vector3.new(0, 4.8, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 90
    billboard.LightInfluence = 0
    billboard.Parent = head

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromScale(1, 1)
    frame.BackgroundColor3 = Color3.fromRGB(255, 196, 64)
    frame.BorderSizePixel = 0
    frame.Parent = billboard

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = frame

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBlack
    label.TextSize = 14
    label.TextColor3 = Color3.fromRGB(24, 18, 6)
    label.Text = "VIP"
    label.Parent = frame
end

function PlotService.ApplyHeadTag(player, plate, passes)
    local character = player.Character
    local head = character and character:FindFirstChild("Head")
    if not head then
        return
    end

    local existing = head:FindFirstChild("PlateTag")
    if existing then
        existing:Destroy()
    end
    if not plate then
        return
    end

    local rarity = Config.Rarities[plate.rarity] or Config.Rarities.common

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "PlateTag"
    billboard.Size = UDim2.fromOffset(230, 90)
    billboard.StudsOffset = Vector3.new(0, 3.6, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 90
    billboard.LightInfluence = 0

    local card = Instance.new("Frame")
    card.Size = UDim2.fromScale(1, 1)
    card.BackgroundColor3 = Color3.fromRGB(246, 246, 246)
    card.BorderSizePixel = 0
    card.Parent = billboard

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = card

    local stroke = Instance.new("UIStroke")
    stroke.Color = rarity.color
    stroke.Thickness = 3
    stroke.Parent = card

    local mainLabel = Instance.new("TextLabel")
    mainLabel.BackgroundTransparency = 1
    mainLabel.Size = UDim2.new(0.72, -10, 0.68, 0)
    mainLabel.Position = UDim2.new(0.02, 4, 0.04, 0)
    mainLabel.Font = Enum.Font.Code
    mainLabel.TextScaled = true
    mainLabel.TextColor3 = Color3.fromRGB(18, 18, 18)
    mainLabel.Text = plate.main
    mainLabel.Parent = card

    local mainConstraint = Instance.new("UITextSizeConstraint")
    mainConstraint.MaxTextSize = 32
    mainConstraint.MinTextSize = 12
    mainConstraint.Parent = mainLabel

    local regionLabel = Instance.new("TextLabel")
    regionLabel.BackgroundTransparency = 1
    regionLabel.Size = UDim2.new(0.22, 0, 0.5, 0)
    regionLabel.Position = UDim2.new(0.75, 0, 0.12, 0)
    regionLabel.Font = Enum.Font.GothamBlack
    regionLabel.TextScaled = true
    regionLabel.TextColor3 = Color3.fromRGB(18, 18, 18)
    regionLabel.Text = plate.region
    regionLabel.Parent = card

    local regionConstraint = Instance.new("UITextSizeConstraint")
    regionConstraint.MaxTextSize = 22
    regionConstraint.MinTextSize = 10
    regionConstraint.Parent = regionLabel

    local rarityLabel = Instance.new("TextLabel")
    rarityLabel.BackgroundTransparency = 1
    rarityLabel.Size = UDim2.new(1, 0, 0, 18)
    rarityLabel.Position = UDim2.new(0, 0, 1, -20)
    rarityLabel.Font = Enum.Font.GothamBold
    rarityLabel.TextSize = 11
    rarityLabel.TextColor3 = rarity.color
    rarityLabel.Text = string.upper(rarity.name)
    rarityLabel.Parent = card

    if passes and passes.vip then
        local vipLabel = Instance.new("TextLabel")
        vipLabel.BackgroundColor3 = Color3.fromRGB(255, 196, 64)
        vipLabel.Size = UDim2.fromOffset(38, 18)
        vipLabel.Position = UDim2.new(1, -44, 0, 6)
        vipLabel.Font = Enum.Font.GothamBlack
        vipLabel.TextSize = 11
        vipLabel.TextColor3 = Color3.fromRGB(20, 16, 6)
        vipLabel.Text = "VIP"
        vipLabel.Parent = card

        local vipCorner = Instance.new("UICorner")
        vipCorner.CornerRadius = UDim.new(0, 4)
        vipCorner.Parent = vipLabel
    end

    billboard.Parent = head
end

function PlotService.RefreshCharacter(player, data, passes)
    if not data then
        return
    end
    local isVip = passes and passes.vip == true
    PlotService.ApplyVipName(player, isVip)
    applyVipBadge(player, isVip)
    local plate = InventoryService.GetEquipped(data, "head")
    PlotService.ApplyHeadTag(player, plate, passes)
end

function PlotService.Teleport(player, destination)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        return false, "Персонаж ещё не загрузился."
    end

    local target = nil

    if destination == "garage" then
        local plot = plots[player.UserId]
        if not plot then
            return false, "Личный гараж ещё не готов. Попробуй через пару секунд."
        end
        local pivot = plot.model:GetPivot()
        local position = (pivot * CFrame.new(0, 4, 24)).Position
        target = CFrame.lookAt(position, pivot.Position + Vector3.new(0, 4, 0))
    else
        local spawnLocation = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
        if spawnLocation then
            target = CFrame.lookAt(
                spawnLocation.Position + Vector3.new(0, 5, 10),
                spawnLocation.Position + Vector3.new(0, 2, 0)
            )
        else
            target = CFrame.new(0, 8, 0)
        end
    end

    character:PivotTo(target)
    return true
end

return PlotService
