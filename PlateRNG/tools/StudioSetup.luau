--[[
    StudioSetup.luau
    -----------------------------------------------------------------------
    ОДНОРАЗОВЫЙ скрипт для Command Bar в Roblox Studio (режим редактирования).

    Что делает:
      * создаёт лобби «Ржавый гараж» с NPC и подсветкой,
      * создаёт Workspace/NPCs с тремя NPC и ProximityPrompt,
      * создаёт ReplicatedStorage/Assets/GarageTemplate,
      * создаёт Workspace/Garages,
      * настраивает Lighting.

    Запуск:
      1. Открой place в Studio.
      2. View → Command Bar.
      3. Вставь весь этот файл, нажми Enter.
      4. Проверь Workspace.PlateRNG_Map и ReplicatedStorage.Assets.

    Скрипт идемпотентен: удаляет только PlateRNG_Map, Workspace/NPCs,
    Workspace/Garages и старый GarageTemplate. Свои постройки не трогает.
--]]

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local function ensureFolder(parent, name)
    local existing = parent:FindFirstChild(name)
    if existing and not existing:IsA("Folder") then
        existing:Destroy()
        existing = nil
    end
    if not existing then
        existing = Instance.new("Folder")
        existing.Name = name
        existing.Parent = parent
    end
    return existing
end

local function part(parent, name, size, position, color, material, shape)
    local instance = Instance.new("Part")
    instance.Name = name
    instance.Anchored = true
    instance.CanCollide = true
    instance.Size = size
    instance.Position = position
    instance.Color = color
    instance.Material = material or Enum.Material.SmoothPlastic
    instance.TopSurface = Enum.SurfaceType.Smooth
    instance.BottomSurface = Enum.SurfaceType.Smooth
    if shape then
        instance.Shape = shape
    end
    instance.Parent = parent
    return instance
end

local function billboard(parent, adornee, title, subtitle, color, offset)
    local gui = Instance.new("BillboardGui")
    gui.Name = "GeneratedBillboard"
    gui.Adornee = adornee
    gui.Size = UDim2.fromOffset(520, 150)
    gui.StudsOffsetWorldSpace = offset or Vector3.new(0, 2, 0)
    gui.AlwaysOnTop = false
    gui.MaxDistance = 140

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromScale(1, 1)
    frame.BackgroundTransparency = 1
    frame.Parent = gui

    local titleLabel = Instance.new("TextLabel")
    titleLabel.Size = UDim2.new(1, 0, 0.66, 0)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Font = Enum.Font.GothamBlack
    titleLabel.TextScaled = true
    titleLabel.TextColor3 = color
    titleLabel.Text = title
    titleLabel.Parent = frame

    local titleConstraint = Instance.new("UITextSizeConstraint")
    titleConstraint.MaxTextSize = 54
    titleConstraint.MinTextSize = 12
    titleConstraint.Parent = titleLabel

    local subLabel = Instance.new("TextLabel")
    subLabel.Size = UDim2.new(1, 0, 0.24, 0)
    subLabel.Position = UDim2.new(0, 0, 0.70, 0)
    subLabel.BackgroundTransparency = 1
    subLabel.Font = Enum.Font.GothamBold
    subLabel.TextSize = 16
    subLabel.TextColor3 = Color3.fromRGB(205, 214, 228)
    subLabel.Text = subtitle or ""
    subLabel.Parent = frame

    gui.Parent = parent
    return gui
end

-- Чистим только сгенерированное
for _, name in ipairs({ "PlateRNG_Map", "NPCs", "Garages" }) do
    local existing = Workspace:FindFirstChild(name)
    if existing then
        existing:Destroy()
    end
end

-- Убираем стандартный SpawnLocation Baseplate, чтобы не было двух точек спавна.
local defaultSpawn = Workspace:FindFirstChild("SpawnLocation")
if defaultSpawn and defaultSpawn:IsA("SpawnLocation") then
    defaultSpawn:Destroy()
end

local assets = ensureFolder(ReplicatedStorage, "Assets")
local oldTemplate = assets:FindFirstChild("GarageTemplate")
if oldTemplate then
    oldTemplate:Destroy()
end

local map = ensureFolder(Workspace, "PlateRNG_Map")

-- ===== Основа карты =====
part(
    map,
    "Asphalt",
    Vector3.new(720, 1, 720),
    Vector3.new(0, -0.45, 150),
    Color3.fromRGB(27, 29, 34),
    Enum.Material.Asphalt
)

-- ===== Лобби =====
local lobby = ensureFolder(map, "Lobby")

part(lobby, "Floor", Vector3.new(112, 1, 96), Vector3.new(0, 0.5, -20), Color3.fromRGB(38, 40, 46), Enum.Material.Concrete)
part(lobby, "BackWall", Vector3.new(112, 26, 2), Vector3.new(0, 13, -68), Color3.fromRGB(48, 50, 56), Enum.Material.Concrete)
part(lobby, "LeftWall", Vector3.new(2, 26, 96), Vector3.new(-56, 13, -20), Color3.fromRGB(44, 46, 52), Enum.Material.Concrete)
part(lobby, "RightWall", Vector3.new(2, 26, 96), Vector3.new(56, 13, -20), Color3.fromRGB(44, 46, 52), Enum.Material.Concrete)
part(lobby, "Roof", Vector3.new(112, 1, 96), Vector3.new(0, 26, -20), Color3.fromRGB(24, 26, 31), Enum.Material.Metal)
part(lobby, "FrontBeam", Vector3.new(112, 2, 2), Vector3.new(0, 25, 28), Color3.fromRGB(24, 26, 31), Enum.Material.Metal)

local spawn = Instance.new("SpawnLocation")
spawn.Name = "LobbySpawn"
spawn.Anchored = true
spawn.CanCollide = true
spawn.Neutral = true
spawn.Duration = 0
spawn.Size = Vector3.new(10, 1, 10)
spawn.Position = Vector3.new(0, 1.5, -10)
spawn.Color = Color3.fromRGB(20, 20, 20)
spawn.Material = Enum.Material.Neon
spawn.Parent = lobby

-- Неоновые полосы
local neonColor = Color3.fromRGB(255, 196, 64)
for index = -2, 2 do
    part(lobby, "NeonStrip" .. index, Vector3.new(0.4, 0.4, 76), Vector3.new(index * 18, 24.5, -20), neonColor, Enum.Material.Neon)
end

part(lobby, "SignBoard", Vector3.new(58, 14, 1), Vector3.new(0, 16, -66.5), Color3.fromRGB(15, 17, 22), Enum.Material.SmoothPlastic)
billboard(lobby, lobby.SignBoard, "БЛАТНЫЕ НОМЕРА", "ЛИЦЕНЗИОННЫЙ RNG  •  ОХОТА ЗА СПЕЦСЕРИЕЙ", neonColor, Vector3.new(0, 2, 0))

-- Свет в лобби
for _, x in ipairs({ -30, 0, 30 }) do
    local lamp = part(lobby, "Lamp", Vector3.new(14, 0.4, 2), Vector3.new(x, 25, -40), Color3.fromRGB(255, 238, 200), Enum.Material.Neon)
    local light = Instance.new("PointLight")
    light.Brightness = 1.4
    light.Range = 38
    light.Color = Color3.fromRGB(255, 220, 170)
    light.Parent = lamp
end

-- ===== NPC =====
local npcsFolder = ensureFolder(Workspace, "NPCs")

local function createNpc(id, displayName, role, color, position, accent)
    local model = Instance.new("Model")
    model.Name = id
    model:SetAttribute("NpcId", id)

    local pedestal = part(model, "Pedestal", Vector3.new(8, 0.8, 8), position + Vector3.new(0, 0.4, 0), Color3.fromRGB(22, 24, 30), Enum.Material.Metal)
    part(model, "PedestalGlow", Vector3.new(6, 0.2, 6), position + Vector3.new(0, 0.9, 0), color, Enum.Material.Neon)

    local torso = part(model, "Torso", Vector3.new(4.4, 6, 2.2), position + Vector3.new(0, 4.8, 0), Color3.fromRGB(58, 62, 72), Enum.Material.SmoothPlastic)
    part(model, "Vest", Vector3.new(4.6, 2, 2.4), position + Vector3.new(0, 5.4, 0), color, Enum.Material.SmoothPlastic)
    part(model, "Head", Vector3.new(2.4, 2.4, 2.4), position + Vector3.new(0, 8.9, 0), Color3.fromRGB(216, 184, 152), Enum.Material.SmoothPlastic)
    part(model, "Cap", Vector3.new(2.7, 0.6, 2.7), position + Vector3.new(0, 10.2, 0), accent or color, Enum.Material.SmoothPlastic)
    part(model, "LeftArm", Vector3.new(1.2, 5, 1.2), position + Vector3.new(-2.9, 4.7, 0), Color3.fromRGB(58, 62, 72), Enum.Material.SmoothPlastic)
    part(model, "RightArm", Vector3.new(1.2, 5, 1.2), position + Vector3.new(2.9, 4.7, 0), Color3.fromRGB(58, 62, 72), Enum.Material.SmoothPlastic)

    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "Talk"
    prompt.ActionText = "Поговорить"
    prompt.ObjectText = displayName
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 12
    prompt.RequiresLineOfSight = false
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
    prompt.Parent = torso

    model.PrimaryPart = torso
    model.Parent = npcsFolder

    -- Имя и роль NPC над головой создаёт NPCService, чтобы не дублировать таблички.
    return model
end

createNpc(
    "baryga",
    "Скупой Барыга",
    "Скупщик номеров",
    Color3.fromRGB(255, 176, 86),
    Vector3.new(-26, 1, -38),
    Color3.fromRGB(120, 76, 22)
)

createNpc(
    "collector",
    "Коллекционер",
    "Охотник за редкостями",
    Color3.fromRGB(86, 204, 242),
    Vector3.new(0, 1, -52),
    Color3.fromRGB(20, 92, 122)
)

createNpc(
    "mechanic",
    "Механик",
    "Тюнинг и удача",
    Color3.fromRGB(88, 220, 142),
    Vector3.new(26, 1, -38),
    Color3.fromRGB(22, 100, 62)
)

-- ===== Шаблон гаража =====
local garage = Instance.new("Model")
garage.Name = "GarageTemplate"

local base = part(garage, "Base", Vector3.new(30, 1, 30), Vector3.new(0, 0.5, 0), Color3.fromRGB(31, 34, 40), Enum.Material.Concrete)
part(garage, "BackWall", Vector3.new(30, 15, 1), Vector3.new(0, 8, -14.5), Color3.fromRGB(44, 47, 55), Enum.Material.Concrete)
part(garage, "LeftWall", Vector3.new(1, 15, 30), Vector3.new(-14.5, 8, 0), Color3.fromRGB(40, 43, 50), Enum.Material.Concrete)
part(garage, "RightWall", Vector3.new(1, 15, 30), Vector3.new(14.5, 8, 0), Color3.fromRGB(40, 43, 50), Enum.Material.Concrete)
part(garage, "Roof", Vector3.new(30, 1, 30), Vector3.new(0, 15.5, 0), Color3.fromRGB(23, 25, 30), Enum.Material.Metal)

local display = part(garage, "Display", Vector3.new(13, 6.4, 0.5), Vector3.new(0, 8.6, -13.9), Color3.fromRGB(246, 246, 246), Enum.Material.SmoothPlastic)
display.CanCollide = false

part(garage, "NeonFrameTop", Vector3.new(18, 0.3, 0.3), Vector3.new(0, 12.2, -13.6), Color3.fromRGB(255, 196, 64), Enum.Material.Neon)
part(garage, "NeonFrameBottom", Vector3.new(18, 0.3, 0.3), Vector3.new(0, 5.0, -13.6), Color3.fromRGB(255, 196, 64), Enum.Material.Neon)

local garageLight = part(garage, "GarageLight", Vector3.new(6, 0.4, 2), Vector3.new(0, 14.8, -4), Color3.fromRGB(255, 236, 200), Enum.Material.Neon)
local pointLight = Instance.new("PointLight")
pointLight.Brightness = 1.2
pointLight.Range = 26
pointLight.Color = Color3.fromRGB(255, 220, 170)
pointLight.Parent = garageLight

part(garage, "Toolbox", Vector3.new(3, 2, 1.6), Vector3.new(-10, 2, -3), Color3.fromRGB(170, 44, 40), Enum.Material.Metal)
part(garage, "Tire", Vector3.new(3.4, 3.4, 1.2), Vector3.new(10, 2.2, -4), Color3.fromRGB(22, 22, 24), Enum.Material.SmoothPlastic)

garage.PrimaryPart = base
garage.Parent = assets

local garagesFolder = ensureFolder(Workspace, "Garages")

-- ===== Свет и атмосфера =====
Lighting.ClockTime = 20.5
Lighting.Brightness = 1.1
Lighting.Ambient = Color3.fromRGB(38, 40, 48)
Lighting.OutdoorAmbient = Color3.fromRGB(46, 50, 62)
Lighting.EnvironmentDiffuseScale = 0.35
Lighting.EnvironmentSpecularScale = 0.4
Lighting.ExposureCompensation = -0.25
Lighting.GlobalShadows = true

for _, effectName in ipairs({ "PlateRNG_Atmosphere", "PlateRNG_Bloom", "PlateRNG_Color" }) do
    local oldEffect = Lighting:FindFirstChild(effectName)
    if oldEffect then
        oldEffect:Destroy()
    end
end

local atmosphere = Instance.new("Atmosphere")
atmosphere.Name = "PlateRNG_Atmosphere"
atmosphere.Density = 0.32
atmosphere.Haze = 2.2
atmosphere.Glare = 0.15
atmosphere.Color = Color3.fromRGB(180, 190, 210)
atmosphere.Decay = Color3.fromRGB(80, 70, 60)
atmosphere.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Name = "PlateRNG_Bloom"
bloom.Intensity = 0.45
bloom.Size = 22
bloom.Threshold = 1.1
bloom.Parent = Lighting

local colorCorrection = Instance.new("ColorCorrectionEffect")
colorCorrection.Name = "PlateRNG_Color"
colorCorrection.Brightness = 0.02
colorCorrection.Contrast = 0.08
colorCorrection.Saturation = 0.02
colorCorrection.TintColor = Color3.fromRGB(255, 248, 238)
colorCorrection.Parent = Lighting

print("[StudioSetup] Готово: лобби, 3 NPC и GarageTemplate созданы. Запускай Play.")
