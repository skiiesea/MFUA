--[[
    InventoryView.luau
    Коллекция: фильтры, сетка карточек, экипировка на голову/стену,
    продажа одного номера и оптовая продажа мусора.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Util = require(Shared.Util)

local GameState = require(script.Parent.Parent.Controllers.GameState)
local Notifications = require(script.Parent.Notifications)
local Theme = require(script.Parent.Theme)
local UIRouter = require(script.Parent.UIRouter)
local Widgets = require(script.Parent.Widgets)

local InventoryView = {}

local page = nil
local grid = nil
local scroll = nil
local subtitle = nil
local emptyLabel = nil
local selectionLabel = nil
local filtersRow = nil
local actionButtons = {}
local filterButtons = {}

local currentFilter = "all"
local selectedId = nil
local pendingSellId = nil

local FILTERS = {
    { id = "all", name = "ВСЕ" },
    { id = "common", name = "ОБЫЧНЫЕ" },
    { id = "neat", name = "ЗЕРКАЛА" },
    { id = "digits", name = "ТРИПЛЫ" },
    { id = "letters", name = "БУКВЫ" },
    { id = "blat", name = "БЛАТ" },
}

local function rarityOf(plate)
    return Config.Rarities[plate.rarity] or Config.Rarities.common
end

local function sellPriceOf(state, plate)
    local rarity = rarityOf(plate)
    local zoneBonus = state.zone and state.zone.moneyBonus or 0
    local vipMultiplier = state.passes and state.passes.vip and Config.Economy.VIPMoneyMultiplier or 1
    return math.max(1, math.floor(rarity.sellPrice * (1 + zoneBonus) * vipMultiplier))
end

local function sortPlates(list)
    table.sort(list, function(left, right)
        local leftRarity = rarityOf(left)
        local rightRarity = rarityOf(right)
        if leftRarity.index ~= rightRarity.index then
            return leftRarity.index > rightRarity.index
        end
        return (left.rolledAt or 0) > (right.rolledAt or 0)
    end)
    return list
end

local function findSelected(state)
    if not selectedId then
        return nil
    end
    for _, plate in ipairs(state.inventory) do
        if plate.id == selectedId then
            return plate
        end
    end
    return nil
end

local function updateSelectionVisuals(state)
    for _, card in ipairs(grid:GetChildren()) do
        if card:IsA("Frame") then
            local stroke = card:FindFirstChildOfClass("UIStroke")
            local plateId = card:GetAttribute("PlateId")
            if stroke then
                if plateId and plateId == selectedId then
                    stroke.Color = Theme.Colors.accent
                    stroke.Thickness = 2
                    stroke.Transparency = 0
                else
                    local plateRarity = card:GetAttribute("Rarity")
                    local rarity = plateRarity and Config.Rarities[plateRarity] or Config.Rarities.common
                    stroke.Color = rarity.color
                    stroke.Thickness = 1
                    stroke.Transparency = 0.45
                end
            end
        end
    end

    local plate = findSelected(state)
    local hasSelection = plate ~= nil

    for _, button in pairs(actionButtons) do
        Widgets.SetButtonEnabled(button, hasSelection)
    end
    Widgets.SetButtonEnabled(actionButtons.sellAll, true)

    if plate then
        selectionLabel.Text = plate.code .. "  •  " .. Util.FormatNumber(sellPriceOf(state, plate)) .. " монет"
        selectionLabel.TextColor3 = Theme.Colors.text
    else
        selectionLabel.Text = "Выбери номер в коллекции"
        selectionLabel.TextColor3 = Theme.Colors.textDim
    end

    if plate and state.equipped.head == plate.id then
        actionButtons.head.Text = "СНЯТЬ"
    else
        actionButtons.head.Text = "НА ГОЛОВУ"
    end

    if plate and state.equipped.wall == plate.id then
        actionButtons.wall.Text = "СНЯТЬ"
    else
        actionButtons.wall.Text = "НА СТЕНУ"
    end

    if pendingSellId and pendingSellId ~= selectedId then
        pendingSellId = nil
        actionButtons.sell.Text = "ПРОДАТЬ"
    end
end

local function createCard(state, plate, order)
    local rarity = rarityOf(plate)
    local isHead = state.equipped.head == plate.id
    local isWall = state.equipped.wall == plate.id

    local card = Widgets.Panel(grid, {
        properties = {
            Size = UDim2.fromOffset(150, 184),
            LayoutOrder = order,
        },
        corner = 10,
        color = Theme.Colors.panelLight,
        strokeColor = rarity.color,
        strokeTransparency = 0.45,
    })
    card:SetAttribute("PlateId", plate.id)
    card:SetAttribute("Rarity", plate.rarity)

    Widgets.Plate(card, {
        Size = UDim2.fromOffset(130, 62),
        Position = UDim2.fromOffset(10, 10),
        plate = plate,
        maxTextSize = 24,
        strokeThickness = 3,
        corner = 6,
        rusTextSize = 6,
        footerTextSize = 7,
    })

    Widgets.Label(card, {
        Size = UDim2.fromOffset(130, 16),
        Position = UDim2.fromOffset(10, 78),
        Text = string.upper(rarity.name),
        Font = Theme.Fonts.bold,
        TextSize = 10,
        Color = rarity.color,
    })

    Widgets.Label(card, {
        Size = UDim2.fromOffset(130, 18),
        Position = UDim2.fromOffset(10, 96),
        Text = Util.FormatNumber(sellPriceOf(state, plate)) .. " монет",
        Font = Theme.Fonts.bold,
        TextSize = 12,
        Color = Theme.Colors.text,
    })

    local equippedText = nil
    if isHead then
        equippedText = "НА ГОЛОВЕ"
    elseif isWall then
        equippedText = "В ГАРАЖЕ"
    end

    if equippedText then
        local badge = Widgets.Label(card, {
            Size = UDim2.fromOffset(130, 14),
            Position = UDim2.fromOffset(10, 118),
            Text = equippedText,
            Font = Theme.Fonts.black,
            TextSize = 9,
            Color = Theme.Colors.accent,
        })
        badge.ZIndex = 4
    end

    local dateLabel = Widgets.Label(card, {
        Size = UDim2.fromOffset(130, 14),
        Position = UDim2.fromOffset(10, 156),
        Text = os.date("%d.%m.%Y", plate.rolledAt or os.time()),
        Font = Theme.Fonts.regular,
        TextSize = 9,
        Color = Theme.Colors.textMuted,
    })
    dateLabel.ZIndex = 4

    if plate.flavor then
        local flavor = Widgets.Label(card, {
            Size = UDim2.fromOffset(130, 14),
            Position = UDim2.fromOffset(10, 140),
            Text = plate.flavor,
            Font = Theme.Fonts.regular,
            TextSize = 8,
            Color = rarity.color,
            zIndex = 4,
        })
        flavor.TextTruncate = Enum.TextTruncate.AtEnd
    end

    local hitbox = Theme.Create("TextButton", {
        Parent = card,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 5,
    })

    hitbox.MouseEnter:Connect(function()
        card.BackgroundColor3 = Theme.Colors.panelElevated
    end)

    hitbox.MouseLeave:Connect(function()
        card.BackgroundColor3 = Theme.Colors.panelLight
    end)

    hitbox.MouseButton1Click:Connect(function()
        selectedId = plate.id
        pendingSellId = nil
        actionButtons.sell.Text = "ПРОДАТЬ"
        updateSelectionVisuals(state)
    end)
end

local function styleFilter(button, active)
    local color = active and Theme.Colors.accent or Theme.Colors.panelLight
    button:SetAttribute("BaseColor", color)
    button:SetAttribute("BaseTextColor", active and Theme.Colors.black or Theme.Colors.textDim)
    button.BackgroundColor3 = color
    button.TextColor3 = active and Theme.Colors.black or Theme.Colors.textDim
end

local function rebuild(state)
    local snapshot = state or GameState.Get()
    if not snapshot then
        return
    end

    Widgets.Clear(grid)

    local list = {}
    for _, plate in ipairs(snapshot.inventory) do
        if currentFilter == "all" or plate.rarity == currentFilter then
            table.insert(list, plate)
        end
    end
    sortPlates(list)

    for index, plate in ipairs(list) do
        createCard(snapshot, plate, index)
    end

    if selectedId and not findSelected(snapshot) then
        selectedId = nil
    end

    emptyLabel.Visible = #list == 0
    emptyLabel.Text = currentFilter == "all" and "ПОКА ПУСТО — КРУТИ ГЕНЕРАТОР" or "В ЭТОМ ФИЛЬТРЕ НОМЕРОВ НЕТ"

    subtitle.Text = string.format(
        "%d / %d слотов  •  %s",
        snapshot.usedSlots,
        snapshot.slots,
        snapshot.zone and snapshot.zone.name or "Гараж"
    )

    updateSelectionVisuals(snapshot)
end

function InventoryView.Init(parent)
    local localContent
    page, localContent, subtitle = Widgets.ModalPage(parent, {
        title = "КОЛЛЕКЦИЯ",
        subtitle = "0 / 0 слотов",
        onClose = function()
            UIRouter.Close()
        end,
    })

    filtersRow = Theme.Create("Frame", {
        Parent = localContent,
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
        ZIndex = 33,
    })

    for index, filter in ipairs(FILTERS) do
        local filterData = filter
        local button = Widgets.Button(filtersRow, {
            text = filterData.name,
            size = UDim2.new(1 / #FILTERS, -6, 1, 0),
            position = UDim2.new((index - 1) / #FILTERS, 3, 0, 0),
            fontSize = 9,
            color = Theme.Colors.panelLight,
            textColor = Theme.Colors.textDim,
            corner = 8,
            zIndex = 34,
            onClick = function()
                currentFilter = filterData.id
                for filterId, buttonRef in pairs(filterButtons) do
                    styleFilter(buttonRef, filterId == currentFilter)
                end
                selectedId = nil
                pendingSellId = nil
                actionButtons.sell.Text = "ПРОДАТЬ"
                rebuild(GameState.Get())
            end,
        })
        filterButtons[filterData.id] = button
        styleFilter(button, filterData.id == currentFilter)
    end

    scroll = Widgets.Scroll(localContent, {
        size = UDim2.new(1, 0, 1, -142),
        position = UDim2.fromOffset(0, 44),
        padding = 4,
        zIndex = 33,
    })

    local gridLayout = Instance.new("UIGridLayout")
    gridLayout.CellSize = UDim2.fromOffset(150, 184)
    gridLayout.CellPadding = UDim2.fromOffset(8, 8)
    gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
    gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
    gridLayout.VerticalAlignment = Enum.VerticalAlignment.Top
    gridLayout.Parent = scroll

    -- Карточки кладём прямо в ScrollFrame: UIGridLayout уже его ребёнок.
    grid = scroll

    emptyLabel = Widgets.Label(localContent, {
        Size = UDim2.new(1, 0, 0, 30),
        Position = UDim2.new(0, 0, 0, 190),
        Text = "ПОКА ПУСТО — КРУТИ ГЕНЕРАТОР",
        Font = Theme.Fonts.bold,
        TextSize = 12,
        Color = Theme.Colors.textMuted,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 34,
    })

    local footer = Widgets.Panel(localContent, {
        properties = {
            Size = UDim2.new(1, 0, 0, 92),
            Position = UDim2.new(0, 0, 1, -92),
        },
        corner = 12,
        color = Theme.Colors.panelLight,
        strokeColor = Theme.Colors.strokeSoft,
    })

    selectionLabel = Widgets.Label(footer, {
        Size = UDim2.new(1, -28, 0, 28),
        Position = UDim2.fromOffset(14, 8),
        Text = "Выбери номер в коллекции",
        Font = Theme.Fonts.bold,
        TextSize = 13,
        Color = Theme.Colors.textDim,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    local buttonsRow = Theme.Create("Frame", {
        Parent = footer,
        Size = UDim2.new(1, -28, 0, 40),
        Position = UDim2.fromOffset(14, 42),
        BackgroundTransparency = 1,
        ZIndex = 34,
    })

    actionButtons.head = Widgets.Button(buttonsRow, {
        text = "НА ГОЛОВУ",
        size = UDim2.new(0.25, -6, 1, 0),
        position = UDim2.new(0, 0, 0, 0),
        fontSize = 10,
        color = Theme.Colors.blue,
        textColor = Theme.Colors.black,
        zIndex = 35,
        onClick = function()
            if not selectedId then
                return
            end
            local state = GameState.Get()
            if state and state.equipped.head == selectedId then
                Net.Get("Unequip"):FireServer("head")
            else
                Net.Get("Equip"):FireServer(selectedId, "head")
            end
        end,
    })

    actionButtons.wall = Widgets.Button(buttonsRow, {
        text = "НА СТЕНУ",
        size = UDim2.new(0.25, -6, 1, 0),
        position = UDim2.new(0.25, 0, 0, 0),
        fontSize = 10,
        color = Theme.Colors.purple,
        textColor = Theme.Colors.white,
        zIndex = 35,
        onClick = function()
            if not selectedId then
                return
            end
            local state = GameState.Get()
            if state and state.equipped.wall == selectedId then
                Net.Get("Unequip"):FireServer("wall")
            else
                Net.Get("Equip"):FireServer(selectedId, "wall")
            end
        end,
    })

    actionButtons.sell = Widgets.Button(buttonsRow, {
        text = "ПРОДАТЬ",
        size = UDim2.new(0.25, -6, 1, 0),
        position = UDim2.new(0.5, 0, 0, 0),
        fontSize = 10,
        color = Theme.Colors.red,
        textColor = Theme.Colors.white,
        zIndex = 35,
        onClick = function()
            if not selectedId then
                return
            end
            if pendingSellId == selectedId then
                Net.Get("Sell"):FireServer(selectedId)
                pendingSellId = nil
                selectedId = nil
                actionButtons.sell.Text = "ПРОДАТЬ"
            else
                pendingSellId = selectedId
                actionButtons.sell.Text = "ТОЧНО?"
                local plateId = selectedId
                task.delay(3, function()
                    if pendingSellId == plateId then
                        pendingSellId = nil
                        actionButtons.sell.Text = "ПРОДАТЬ"
                    end
                end)
            end
        end,
    })

    actionButtons.sellAll = Widgets.Button(buttonsRow, {
        text = "ПРОДАТЬ МУСОР",
        size = UDim2.new(0.25, -6, 1, 0),
        position = UDim2.new(0.75, 0, 0, 0),
        fontSize = 9,
        color = Theme.Colors.panel,
        textColor = Theme.Colors.text,
        zIndex = 35,
        onClick = function()
            Net.Get("SellAll"):FireServer()
        end,
    })

    for _, button in pairs(actionButtons) do
        Widgets.SetButtonEnabled(button, false)
    end
    Widgets.SetButtonEnabled(actionButtons.sellAll, true)

    UIRouter.Register("inventory", page)

    UIRouter.Opened:Connect(function(name)
        if name == "inventory" then
            rebuild(GameState.Get())
        end
    end)

    GameState.Changed:Connect(function(snapshot)
        if page.Visible then
            rebuild(snapshot)
        end
    end)
end

return InventoryView
