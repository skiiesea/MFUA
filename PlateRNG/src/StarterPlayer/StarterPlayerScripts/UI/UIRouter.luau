--[[
    UIRouter.luau
    Одна модальная страница за раз + сигнал Opened, чтобы вьюхи
    обновляли данные только при открытии (а не на каждый roll).
--]]

local Signal = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Signal)

local UIRouter = {}

UIRouter.Opened = Signal.new()
UIRouter.Closed = Signal.new()

local layer = nil
local panelHost = nil
local pages = {}
local currentName = nil

function UIRouter.Init(modalLayer, backdropButton, host)
    layer = modalLayer
    panelHost = host
    layer.Visible = false

    backdropButton.MouseButton1Click:Connect(function()
        UIRouter.Close()
    end)
end

function UIRouter.Register(name, page)
    assert(name, "UIRouter.Register: нет имени страницы")
    pages[name] = page
    page.Visible = false
    page.Parent = panelHost
end

function UIRouter.GetPage(name)
    return pages[name]
end

function UIRouter.Open(name)
    local page = pages[name]
    if not page then
        warn("[UIRouter] Нет страницы " .. tostring(name))
        return
    end

    for pageName, otherPage in pairs(pages) do
        otherPage.Visible = pageName == name
    end

    currentName = name
    layer.Visible = true
    UIRouter.Opened:Fire(name)
end

function UIRouter.Close()
    if not currentName and not layer.Visible then
        return
    end

    for _, page in pairs(pages) do
        page.Visible = false
    end

    currentName = nil
    layer.Visible = false
    UIRouter.Closed:Fire()
end

function UIRouter.Toggle(name)
    if currentName == name then
        UIRouter.Close()
    else
        UIRouter.Open(name)
    end
end

function UIRouter.GetCurrent()
    return currentName
end

function UIRouter.IsOpen()
    return currentName ~= nil
end

return UIRouter
