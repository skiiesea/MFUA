--[[
    QuestView.luau
    Журнал заказов + диалог с NPC.
    Диалог приходит с сервера (remote Dialogue), клиент только отображает
    и отправляет AcceptQuest / ClaimQuest.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local QuestData = require(Shared.QuestData)
local Util = require(Shared.Util)

local GameState = require(script.Parent.Parent.Controllers.GameState)
local Theme = require(script.Parent.Theme)
local UIRouter = require(script.Parent.UIRouter)
local Widgets = require(script.Parent.Widgets)

local QuestView = {}

local page = nil
local subtitle = nil
local zoneLabel = nil
local questTitle = nil
local questNpc = nil
local questDescription = nil
local questHint = nil
local questStatus = nil
local questProgressLabel = nil
local questProgressFill = nil
local questReward = nil
local timelineRows = {}

local dialogueLayer = nil
local dialogueCard = nil
local dialoguePortrait = nil
local dialoguePortraitLabel = nil
local dialogueName = nil
local dialogueRole = nil
local dialogueText = nil
local dialogueProgress = nil
local dialogueCompleted = nil
local primaryButton = nil
local sellAllButton = nil
local closeButton = nil
local dialogueMode = nil

local function refreshTimeline(snapshot)
    local quest = snapshot.quest
    for index, row in ipairs(timelineRows) do
        local questConfig = QuestData.Quests[index]
        local isCompleted = index <= quest.completed
        local isActive = index == quest.index

        if isCompleted then
            row.marker.Text = "OK"
            row.marker.TextColor3 = Theme.Colors.green
            row.title.TextColor3 = Theme.Colors.textDim
            row.status.Text = "СДАНО"
            row.status.TextColor3 = Theme.Colors.green
            row.card.BackgroundTransparency = 0.55
        elseif isActive then
            row.marker.Text = tostring(index)
            row.marker.TextColor3 = Theme.Colors.accent
            row.title.TextColor3 = Theme.Colors.text
            row.status.Text = quest.ready and "ГОТОВО" or (quest.accepted and "В РАБОТЕ" or "ДОСТУПЕН")
            row.status.TextColor3 = quest.ready and Theme.Colors.accent or Theme.Colors.blue
            row.card.BackgroundTransparency = 0
        else
            row.marker.Text = tostring(index)
            row.marker.TextColor3 = Theme.Colors.textMuted
            row.title.TextColor3 = Theme.Colors.textMuted
            row.status.Text = "ЗАКРЫТО"
            row.status.TextColor3 = Theme.Colors.textMuted
            row.card.BackgroundTransparency = 0.6
        end

        row.title.Text = questConfig.title
        row.meta.Text = QuestData.GetNpcName(questConfig.npc) .. "  •  " .. questConfig.short
    end
end

local function refresh(state)
    local snapshot = state or GameState.Get()
    if not snapshot or not questTitle then
        return
    end

    local quest = snapshot.quest
    local total = quest.total
    local completed = quest.completed

    subtitle.Text = string.format("Сюжет: %d / %d  •  %s", completed, total, quest.zoneName or "—")
    zoneLabel.Text = "ЛОКАЦИЯ: " .. string.upper(quest.zoneName or "—")

    if quest.index > total then
        questTitle.Text = "СЮЖЕТ ПРОЙДЕН"
        questNpc.Text = "ВСЕ ЗАКАЗЫ ВЫПОЛНЕНЫ"
        questDescription.Text = "Теперь твоя цель — коллекция, блатные номера и место в топе сервера."
        questHint.Text = "Крути генератор, прокачивай удачу и собирай лучшие номера."
        questStatus.Text = "ЛЕГЕНДА"
        questStatus.TextColor3 = Theme.Colors.accent
        questProgressLabel.Text = "100%"
        questProgressFill.Size = UDim2.fromScale(1, 1)
        questReward.Text = "Все награды получены"
    else
        questTitle.Text = quest.title
        questNpc.Text = "ЗАКАЗЧИК: " .. string.upper(quest.npcName or "NPC")
        questDescription.Text = quest.description
        questHint.Text = quest.hint or ""
        questProgressLabel.Text = string.format("%d / %d", quest.progress, math.max(quest.goal, 1))
        questProgressFill.Size = UDim2.fromScale(math.clamp(quest.progress / math.max(quest.goal, 1), 0, 1), 1)

        local rewardText = "НАГРАДА: " .. Util.FormatNumber(quest.reward) .. " монет"
        if quest.unlockZoneName then
            rewardText = rewardText .. "  •  НОВАЯ ЛОКАЦИЯ: " .. quest.unlockZoneName
        end
        questReward.Text = rewardText

        if quest.ready then
            questStatus.Text = "ГОТОВО К СДАЧЕ"
            questStatus.TextColor3 = Theme.Colors.accent
        elseif quest.accepted then
            questStatus.Text = "В РАБОТЕ"
            questStatus.TextColor3 = Theme.Colors.blue
        else
            questStatus.Text = "ПОГОВОРИ С NPC"
            questStatus.TextColor3 = Theme.Colors.purple
        end
    end

    refreshTimeline(snapshot)
end

local function buildTimelineRow(parent, index, questConfig)
    local row = Widgets.Panel(parent, {
        properties = {
            Size = UDim2.new(1, 0, 0, 56),
            LayoutOrder = index,
        },
        corner = 9,
        color = Theme.Colors.panelLight,
        strokeColor = Theme.Colors.strokeSoft,
    })

    local marker = Widgets.Label(row, {
        Size = UDim2.fromOffset(30, 30),
        Position = UDim2.fromOffset(12, 13),
        Text = tostring(index),
        Font = Theme.Fonts.black,
        TextSize = 13,
        Color = Theme.Colors.textMuted,
        xAlign = Enum.TextXAlignment.Center,
    })

    local title = Widgets.Label(row, {
        Size = UDim2.new(0.55, -50, 0, 20),
        Position = UDim2.fromOffset(50, 10),
        Text = questConfig.title,
        Font = Theme.Fonts.bold,
        TextSize = 13,
        Color = Theme.Colors.textMuted,
    })

    local meta = Widgets.Label(row, {
        Size = UDim2.new(0.62, -50, 0, 18),
        Position = UDim2.fromOffset(50, 30),
        Text = QuestData.GetNpcName(questConfig.npc) .. "  •  " .. questConfig.short,
        Font = Theme.Fonts.regular,
        TextSize = 9,
        Color = Theme.Colors.textMuted,
    })

    local status = Widgets.Label(row, {
        Size = UDim2.new(0.3, -20, 0, 20),
        Position = UDim2.new(0.7, 0, 0, 18),
        Text = "ЗАКРЫТО",
        Font = Theme.Fonts.black,
        TextSize = 9,
        Color = Theme.Colors.textMuted,
        xAlign = Enum.TextXAlignment.Right,
    })

    timelineRows[index] = {
        card = row,
        marker = marker,
        title = title,
        meta = meta,
        status = status,
    }
end

local function hideDialogue()
    if dialogueLayer then
        dialogueLayer.Visible = false
    end
end

local function acceptQuest()
    if dialogueMode ~= "accept" then
        return
    end
    Widgets.SetButtonEnabled(primaryButton, false)
    Net.Get("AcceptQuest"):FireServer()
end

local function claimQuest()
    if dialogueMode ~= "claim" then
        return
    end
    Widgets.SetButtonEnabled(primaryButton, false)
    Net.Get("ClaimQuest"):FireServer()
end

local function buildDialogue(screenGui)
    local viewport = Theme.GetViewport()
    local width = math.clamp(viewport.X - 32, 320, 780)
    local isMobile = viewport.X < 900
    local height = isMobile and 370 or 318

    dialogueLayer = Theme.Create("Frame", {
        Parent = screenGui,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 45,
    })

    local backdrop = Theme.Create("TextButton", {
        Parent = dialogueLayer,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 45,
    })
    backdrop.MouseButton1Click:Connect(hideDialogue)

    dialogueCard = Theme.Create("Frame", {
        Parent = dialogueLayer,
        Size = UDim2.fromOffset(width, height),
        Position = UDim2.new(0.5, 0, 1, -22),
        AnchorPoint = Vector2.new(0.5, 1),
        BackgroundColor3 = Theme.Colors.panel,
        BorderSizePixel = 0,
        ZIndex = 46,
    })
    Theme.Round(dialogueCard, 16)
    Theme.Stroke(dialogueCard, Theme.Colors.stroke, 1, 0)

    Theme.Create("TextButton", {
        Parent = dialogueCard,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 46,
    })

    dialoguePortrait = Theme.Create("Frame", {
        Parent = dialogueCard,
        Size = UDim2.fromOffset(56, 56),
        Position = UDim2.fromOffset(18, 16),
        BackgroundColor3 = Theme.Colors.panelLight,
        BorderSizePixel = 0,
        ZIndex = 47,
    })
    Theme.Round(dialoguePortrait, 28)
    Theme.Stroke(dialoguePortrait, Theme.Colors.accent, 2, 0)

    dialoguePortraitLabel = Widgets.Label(dialoguePortrait, {
        Size = UDim2.fromScale(1, 1),
        Text = "?",
        Font = Theme.Fonts.black,
        TextSize = 22,
        Color = Theme.Colors.text,
        xAlign = Enum.TextXAlignment.Center,
        zIndex = 48,
    })

    dialogueName = Widgets.Label(dialogueCard, {
        Size = UDim2.new(1, -110, 0, 24),
        Position = UDim2.fromOffset(88, 18),
        Text = "NPC",
        Font = Theme.Fonts.black,
        TextSize = 19,
        Color = Theme.Colors.text,
        zIndex = 48,
    })

    dialogueRole = Widgets.Label(dialogueCard, {
        Size = UDim2.new(1, -110, 0, 16),
        Position = UDim2.fromOffset(88, 43),
        Text = "",
        Font = Theme.Fonts.regular,
        TextSize = 10,
        Color = Theme.Colors.textDim,
        zIndex = 48,
    })

    dialogueText = Widgets.Label(dialogueCard, {
        Size = UDim2.new(1, -36, 0, isMobile and 150 or 118),
        Position = UDim2.fromOffset(18, 84),
        Text = "",
        Font = Theme.Fonts.regular,
        TextSize = 13,
        Color = Theme.Colors.text,
        wrapped = true,
        richText = true,
        yAlign = Enum.TextYAlignment.Top,
        zIndex = 48,
    })

    Theme.Create("Frame", {
        Parent = dialogueCard,
        Size = UDim2.new(1, -36, 0, 1),
        Position = UDim2.new(0, 18, 0, isMobile and 242 or 210),
        BackgroundColor3 = Theme.Colors.strokeSoft,
        BorderSizePixel = 0,
        ZIndex = 48,
    })

    dialogueProgress = Widgets.Label(dialogueCard, {
        Size = UDim2.new(1, -36, 0, 20),
        Position = UDim2.new(0, 18, 0, isMobile and 252 or 220),
        Text = "",
        Font = Theme.Fonts.bold,
        TextSize = 11,
        Color = Theme.Colors.accent,
        textScaled = true,
        maxTextSize = 11,
        minTextSize = 8,
        zIndex = 48,
    })

    dialogueCompleted = Widgets.Label(dialogueCard, {
        Size = UDim2.new(1, -36, 0, 20),
        Position = UDim2.new(0, 18, 0, isMobile and 274 or 242),
        Text = "",
        Font = Theme.Fonts.black,
        TextSize = 11,
        Color = Theme.Colors.green,
        Visible = false,
        zIndex = 48,
    })

    primaryButton = Widgets.Button(dialogueCard, {
        text = "ВЗЯТЬ ЗАКАЗ",
        size = UDim2.fromOffset(math.clamp(width - 190, 130, 220), 40),
        position = UDim2.new(0, 18, 1, -54),
        fontSize = 12,
        color = Theme.Colors.accent,
        textColor = Theme.Colors.black,
        zIndex = 48,
        onClick = function()
            if dialogueMode == "accept" then
                acceptQuest()
            elseif dialogueMode == "claim" then
                claimQuest()
            end
        end,
    })

    sellAllButton = Widgets.Button(dialogueCard, {
        text = "ПРОДАТЬ МУСОР",
        size = UDim2.fromOffset(math.clamp(width - 190, 130, 220), 40),
        position = UDim2.new(0, 18, 1, -54),
        fontSize = 11,
        color = Theme.Colors.green,
        textColor = Theme.Colors.black,
        zIndex = 48,
        onClick = function()
            Widgets.SetButtonEnabled(sellAllButton, false)
            sellAllButton.Text = "ПРОДАЁМ..."
            Net.Get("SellAll"):FireServer()
            task.delay(1.2, function()
                if sellAllButton and sellAllButton.Parent then
                    sellAllButton.Text = "ПРОДАТЬ МУСОР"
                    Widgets.SetButtonEnabled(sellAllButton, true)
                end
            end)
        end,
    })
    sellAllButton.Visible = false

    closeButton = Widgets.Button(dialogueCard, {
        text = "ЗАКРЫТЬ",
        size = UDim2.fromOffset(110, 40),
        position = UDim2.new(1, -128, 1, -54),
        fontSize = 11,
        color = Theme.Colors.panelLight,
        textColor = Theme.Colors.text,
        zIndex = 48,
        onClick = hideDialogue,
    })
end

function QuestView.ShowDialogue(payload)
    if not dialogueLayer or type(payload) ~= "table" then
        return
    end

    local wasVisible = dialogueLayer.Visible
    local npc = payload.npc or {}
    local quest = payload.quest or {}
    local actions = payload.actions or {}

    dialogueLayer.Visible = true
    dialogueMode = nil

    dialoguePortrait.BackgroundColor3 = npc.color or Theme.Colors.panelLight
    dialoguePortraitLabel.Text = string.sub(npc.name or "?", 1, 1)
    dialogueName.Text = npc.name or "NPC"
    dialogueRole.Text = npc.role or ""

    dialogueText.Text = table.concat(payload.lines or { "..." }, "\n\n")

    if quest.index and quest.index <= (quest.total or 0) then
        dialogueProgress.Text = string.format(
            "«%s»  •  %d / %d  •  награда %s",
            quest.title or "",
            quest.progress or 0,
            quest.goal or 0,
            Util.FormatNumber(quest.reward or 0)
        )
    else
        dialogueProgress.Text = "Все заказы выполнены. Теперь дело за коллекцией."
    end

    if payload.completed then
        dialogueCompleted.Visible = true
        dialogueCompleted.Text = string.format(
            "ЗАКАЗ СДАН: %s  •  +%s монет",
            payload.completed.title or "",
            Util.FormatNumber(payload.completed.reward or 0)
        )
    else
        dialogueCompleted.Visible = false
    end

    if actions.accept then
        dialogueMode = "accept"
        primaryButton.Text = "ВЗЯТЬ ЗАКАЗ"
        primaryButton.Visible = true
        sellAllButton.Visible = false
        Widgets.SetButtonEnabled(primaryButton, true)
    elseif actions.claim then
        dialogueMode = "claim"
        primaryButton.Text = "ЗАБРАТЬ НАГРАДУ"
        primaryButton.Visible = true
        sellAllButton.Visible = false
        Widgets.SetButtonEnabled(primaryButton, true)
    else
        primaryButton.Visible = false
        sellAllButton.Text = "ПРОДАТЬ МУСОР"
        sellAllButton.Visible = actions.sellAll == true
        Widgets.SetButtonEnabled(sellAllButton, true)
    end

    Widgets.SetButtonEnabled(closeButton, true)

    if not wasVisible then
        dialogueCard.Position = UDim2.new(0.5, 0, 1, 40)
        TweenService:Create(dialogueCard, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = UDim2.new(0.5, 0, 1, -22),
        }):Play()
    end
end

function QuestView.Init(parent, screenGui)
    local content
    page, content, subtitle = Widgets.ModalPage(parent, {
        title = "ЗАКАЗЫ",
        subtitle = "Сюжет: 0 / 7",
        onClose = function()
            UIRouter.Close()
        end,
    })

    zoneLabel = Widgets.Label(content, {
        Size = UDim2.new(1, 0, 0, 18),
        Position = UDim2.fromOffset(0, 0),
        Text = "ЛОКАЦИЯ: —",
        Font = Theme.Fonts.black,
        TextSize = 9,
        Color = Theme.Colors.accent,
        zIndex = 33,
    })

    local questCard = Widgets.Panel(content, {
        properties = {
            Size = UDim2.new(1, 0, 0, 176),
            Position = UDim2.fromOffset(0, 24),
        },
        corner = 12,
        color = Theme.Colors.panelLight,
        strokeColor = Theme.Colors.strokeSoft,
    })

    questNpc = Widgets.Label(questCard, {
        Size = UDim2.new(1, -190, 0, 16),
        Position = UDim2.fromOffset(14, 12),
        Text = "ЗАКАЗЧИК: —",
        Font = Theme.Fonts.bold,
        TextSize = 9,
        Color = Theme.Colors.textDim,
        zIndex = 34,
    })

    questTitle = Widgets.Label(questCard, {
        Size = UDim2.new(0.68, -28, 0, 28),
        Position = UDim2.fromOffset(14, 28),
        Text = "—",
        Font = Theme.Fonts.black,
        TextSize = 19,
        Color = Theme.Colors.text,
        TextTruncate = Enum.TextTruncate.AtEnd,
        zIndex = 34,
    })

    questStatus = Widgets.Label(questCard, {
        Size = UDim2.new(0.32, -20, 0, 20),
        Position = UDim2.new(0.68, 0, 0, 32),
        Text = "—",
        Font = Theme.Fonts.black,
        TextSize = 9,
        Color = Theme.Colors.accent,
        xAlign = Enum.TextXAlignment.Right,
        zIndex = 34,
    })

    questDescription = Widgets.Label(questCard, {
        Size = UDim2.new(1, -28, 0, 40),
        Position = UDim2.fromOffset(14, 58),
        Text = "—",
        Font = Theme.Fonts.regular,
        TextSize = 11,
        Color = Theme.Colors.textDim,
        wrapped = true,
        yAlign = Enum.TextYAlignment.Top,
        zIndex = 34,
    })

    local track, fill = Widgets.ProgressBar(questCard, {
        width = UDim2.new(1, -220, 0, 8),
        position = UDim2.fromOffset(14, 102),
        color = Theme.Colors.accent,
    })
    questProgressFill = fill

    questProgressLabel = Widgets.Label(questCard, {
        Size = UDim2.new(0, 100, 0, 20),
        Position = UDim2.new(1, -186, 0, 94),
        Text = "0 / 0",
        Font = Theme.Fonts.bold,
        TextSize = 11,
        Color = Theme.Colors.text,
        xAlign = Enum.TextXAlignment.Right,
        zIndex = 34,
    })

    questHint = Widgets.Label(questCard, {
        Size = UDim2.new(1, -28, 0, 28),
        Position = UDim2.fromOffset(14, 116),
        Text = "—",
        Font = Theme.Fonts.regular,
        TextSize = 10,
        Color = Theme.Colors.textMuted,
        wrapped = true,
        yAlign = Enum.TextYAlignment.Top,
        zIndex = 34,
    })

    questReward = Widgets.Label(questCard, {
        Size = UDim2.new(1, -28, 0, 18),
        Position = UDim2.fromOffset(14, 148),
        Text = "НАГРАДА: —",
        Font = Theme.Fonts.bold,
        TextSize = 11,
        Color = Theme.Colors.accent,
        textScaled = true,
        maxTextSize = 11,
        minTextSize = 8,
        zIndex = 34,
    })

    Widgets.Label(content, {
        Size = UDim2.new(1, 0, 0, 20),
        Position = UDim2.fromOffset(0, 210),
        Text = "ИСТОРИЯ ЗАКАЗОВ",
        Font = Theme.Fonts.black,
        TextSize = 10,
        Color = Theme.Colors.textDim,
        zIndex = 33,
    })

    local scroll = Widgets.Scroll(content, {
        size = UDim2.new(1, 0, 1, -236),
        position = UDim2.fromOffset(0, 232),
        padding = 2,
        zIndex = 33,
    })
    Theme.List(scroll, Enum.FillDirection.Vertical, 6)

    for index, questConfig in ipairs(QuestData.Quests) do
        buildTimelineRow(scroll, index, questConfig)
    end

    UIRouter.Register("quests", page)
    buildDialogue(screenGui)

    UIRouter.Opened:Connect(function(name)
        if name == "quests" then
            refresh(GameState.Get())
        end
    end)

    GameState.Changed:Connect(function(snapshot)
        if page.Visible then
            refresh(snapshot)
        end
    end)

    refresh(GameState.Get())
end

return QuestView
