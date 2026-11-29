--[[
    Theme.luau
    Палитра, шрифты и маленькие фабрики UI-элементов.
    Весь интерфейс строится кодом — не нужно вручную собирать GUI в Explorer.
--]]

local Workspace = game:GetService("Workspace")

local Theme = {}

Theme.Colors = {
    bg = Color3.fromRGB(10, 12, 18),
    bgDeep = Color3.fromRGB(7, 9, 14),
    panel = Color3.fromRGB(19, 23, 32),
    panelLight = Color3.fromRGB(27, 32, 44),
    panelElevated = Color3.fromRGB(35, 41, 55),
    stroke = Color3.fromRGB(52, 60, 78),
    strokeSoft = Color3.fromRGB(38, 45, 59),

    text = Color3.fromRGB(236, 240, 248),
    textDim = Color3.fromRGB(148, 160, 180),
    textMuted = Color3.fromRGB(105, 116, 134),

    accent = Color3.fromRGB(255, 196, 64),
    accentDark = Color3.fromRGB(184, 130, 22),
    blue = Color3.fromRGB(86, 204, 242),
    green = Color3.fromRGB(88, 220, 142),
    red = Color3.fromRGB(255, 95, 95),
    purple = Color3.fromRGB(168, 108, 255),
    pink = Color3.fromRGB(255, 88, 176),
    white = Color3.fromRGB(248, 250, 252),
    black = Color3.fromRGB(15, 17, 23),
}

Theme.Fonts = {
    black = Enum.Font.GothamBlack,
    bold = Enum.Font.GothamBold,
    medium = Enum.Font.GothamMedium,
    regular = Enum.Font.Gotham,
    mono = Enum.Font.Code,
}

function Theme.Create(className, properties)
    local instance = Instance.new(className)
    local parent = nil

    for key, value in pairs(properties or {}) do
        if key == "Parent" then
            parent = value
        else
            instance[key] = value
        end
    end

    if parent then
        instance.Parent = parent
    end
    return instance
end

function Theme.Round(instance, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 10)
    corner.Parent = instance
    return corner
end

function Theme.Stroke(instance, color, thickness, transparency)
    local stroke = Instance.new("UIStroke")
    stroke.Color = color or Theme.Colors.stroke
    stroke.Thickness = thickness or 1
    stroke.Transparency = transparency or 0
    stroke.Parent = instance
    return stroke
end

function Theme.Gradient(instance, colorSequence, rotation)
    local gradient = Instance.new("UIGradient")
    gradient.Color = colorSequence
    gradient.Rotation = rotation or 90
    gradient.Parent = instance
    return gradient
end

function Theme.Padding(instance, top, right, bottom, left)
    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, top or 0)
    padding.PaddingRight = UDim.new(0, right or top or 0)
    padding.PaddingBottom = UDim.new(0, bottom or top or 0)
    padding.PaddingLeft = UDim.new(0, left or right or top or 0)
    padding.Parent = instance
    return padding
end

function Theme.List(parent, direction, padding, alignment)
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = direction or Enum.FillDirection.Vertical
    layout.Padding = UDim.new(0, padding or 8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.HorizontalAlignment = alignment or Enum.HorizontalAlignment.Left
    layout.VerticalAlignment = Enum.VerticalAlignment.Top
    layout.Parent = parent
    return layout
end

function Theme.GetViewport()
    local camera = Workspace.CurrentCamera
    if camera then
        return camera.ViewportSize
    end
    return Vector2.new(1280, 720)
end

function Theme.GetModalSize()
    local viewport = Theme.GetViewport()
    local width = math.clamp(viewport.X - 32, 300, 980)
    local height = math.clamp(viewport.Y - 120, 380, 740)
    return width, height
end

function Theme.Lighten(color, amount)
    local delta = amount or 0.08
    return Color3.new(
        math.clamp(color.R + delta, 0, 1),
        math.clamp(color.G + delta, 0, 1),
        math.clamp(color.B + delta, 0, 1)
    )
end

function Theme.Darken(color, amount)
    local delta = amount or 0.08
    return Color3.new(
        math.clamp(color.R - delta, 0, 1),
        math.clamp(color.G - delta, 0, 1),
        math.clamp(color.B - delta, 0, 1)
    )
end

return Theme
