--[[
    NPCService.luau
    -----------------------------------------------------------------------
    Находит NPC в Workspace/NPCs, вешает табличку с именем и слушает
    ProximityPrompt. Сам диалог собирает GameService — NPCService только
    сообщает «игрок заговорил с NPC X».
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestData = require(Shared.QuestData)

local NPCService = {}

local npcs = {}

local function createNameplate(model, adornee, npc)
    local existing = adornee:FindFirstChild("NpcNameplate")
    if existing then
        existing:Destroy()
    end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "NpcNameplate"
    billboard.Size = UDim2.fromOffset(230, 64)
    billboard.StudsOffsetWorldSpace = Vector3.new(0, 6.2, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 80
    billboard.Adornee = adornee

    local card = Instance.new("Frame")
    card.Size = UDim2.fromScale(1, 1)
    card.BackgroundTransparency = 0.25
    card.BackgroundColor3 = Color3.fromRGB(14, 17, 24)
    card.BorderSizePixel = 0
    card.Parent = billboard

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = card

    local stroke = Instance.new("UIStroke")
    stroke.Color = npc.color
    stroke.Thickness = 2
    stroke.Transparency = 0.35
    stroke.Parent = card

    local nameLabel = Instance.new("TextLabel")
    nameLabel.BackgroundTransparency = 1
    nameLabel.Size = UDim2.new(1, -16, 0, 30)
    nameLabel.Position = UDim2.fromOffset(8, 6)
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextColor3 = npc.color
    nameLabel.TextSize = 17
    nameLabel.TextXAlignment = Enum.TextXAlignment.Center
    nameLabel.Text = npc.name
    nameLabel.Parent = card

    local roleLabel = Instance.new("TextLabel")
    roleLabel.BackgroundTransparency = 1
    roleLabel.Size = UDim2.new(1, -16, 0, 22)
    roleLabel.Position = UDim2.fromOffset(8, 34)
    roleLabel.Font = Enum.Font.Gotham
    roleLabel.TextColor3 = Color3.fromRGB(176, 186, 202)
    roleLabel.TextSize = 13
    roleLabel.TextXAlignment = Enum.TextXAlignment.Center
    roleLabel.Text = npc.role
    roleLabel.Parent = card

    billboard.Parent = adornee
end

function NPCService.Init(onTalk)
    npcs = {}

    local folder = workspace:FindFirstChild("NPCs")
    if not folder then
        warn("[NPCService] Workspace/NPCs не найден. Запусти tools/StudioSetup.luau.")
        return
    end

    for npcId, npc in pairs(QuestData.NPCs) do
        local currentNpcId = npcId
        local model = folder:FindFirstChild(npc.modelName) or folder:FindFirstChild(npcId)
        local primaryPart = nil

        if model then
            primaryPart = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
        end

        if model and primaryPart then
            local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)

            if not prompt then
                prompt = Instance.new("ProximityPrompt")
                prompt.Name = "Talk"
                prompt.ActionText = "Поговорить"
                prompt.ObjectText = npc.name
                prompt.HoldDuration = 0
                prompt.MaxActivationDistance = 12
                prompt.RequiresLineOfSight = false
                prompt.KeyboardKeyCode = Enum.KeyCode.E
                prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
                prompt.Parent = primaryPart
            end

            prompt.Triggered:Connect(function(player)
                if onTalk then
                    onTalk(player, currentNpcId)
                end
            end)

            createNameplate(model, primaryPart, npc)

            npcs[currentNpcId] = {
                model = model,
                part = primaryPart,
                prompt = prompt,
            }
        else
            warn("[NPCService] NPC " .. npcId .. " не найден в Workspace/NPCs.")
        end
    end
end

function NPCService.IsPlayerNear(player, npcId, maxDistance)
    local entry = npcs[npcId]
    if not entry then
        return true
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        return false
    end

    local distance = (root.Position - entry.part.Position).Magnitude
    return distance <= (maxDistance or 25)
end

function NPCService.GetPosition(npcId)
    local entry = npcs[npcId]
    return entry and entry.part.Position or nil
end

function NPCService.GetAll()
    return npcs
end

return NPCService
