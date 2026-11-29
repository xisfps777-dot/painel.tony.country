-- TONY COUNTRY | Minimal Monochrome UI
-- Interface visual independente. Sem aimbot, ESP ou funções de exploit.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Parent = LocalPlayer:WaitForChild("PlayerGui")

local old = Parent:FindFirstChild("TonyCountryMinimal")
if old then old:Destroy() end

local C = {
    bg = Color3.fromRGB(0, 0, 0),
    panel = Color3.fromRGB(8, 8, 9),
    panel2 = Color3.fromRGB(15, 15, 16),
    line = Color3.fromRGB(48, 48, 51),
    white = Color3.fromRGB(245, 245, 245),
    soft = Color3.fromRGB(175, 175, 180),
    muted = Color3.fromRGB(112, 112, 118),
}

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local function corner(parent, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 8)}, parent)
end

local function stroke(parent, color, transparency)
    make("UIStroke", {
        Color = color or C.line,
        Transparency = transparency or 0,
        Thickness = 1
    }, parent)
end

local gui = make("ScreenGui", {
    Name = "TonyCountryMinimal",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, Parent)

local main = make("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(570, 365),
    Position = UDim2.new(0.5, -285, 0.5, -182),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0
}, gui)
corner(main, 12)
stroke(main, C.line, 0.12)

-- Header
local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 66),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0
}, main)
corner(header, 12)
make("Frame", {
    Position = UDim2.new(0, 0, 1, -12),
    Size = UDim2.new(1, 0, 0, 12),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0
}, header)

local avatar = make("ImageLabel", {
    Position = UDim2.fromOffset(17, 12),
    Size = UDim2.fromOffset(42, 42),
    BackgroundColor3 = C.panel2,
    BorderSizePixel = 0,
    Image = ""
}, header)
corner(avatar, 21)
stroke(avatar, C.line, 0.1)

task.spawn(function()
    local ok, image = pcall(function()
        return Players:GetUserThumbnailAsync(
            LocalPlayer.UserId,
            Enum.ThumbnailType.HeadShot,
            Enum.ThumbnailSize.Size100x100
        )
    end)
    if ok then avatar.Image = image end
end)

make("TextLabel", {
    Position = UDim2.fromOffset(70, 14),
    Size = UDim2.fromOffset(260, 21),
    BackgroundTransparency = 1,
    Text = "TONY COUNTRY",
    TextColor3 = C.white,
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left
}, header)

make("TextLabel", {
    Position = UDim2.fromOffset(70, 36),
    Size = UDim2.fromOffset(260, 16),
    BackgroundTransparency = 1,
    Text = LocalPlayer.DisplayName .. "  (@" .. LocalPlayer.Name .. ")",
    TextColor3 = C.muted,
    Font = Enum.Font.Gotham,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left
}, header)

-- Sidebar
local sidebar = make("Frame", {
    Position = UDim2.fromOffset(14, 80),
    Size = UDim2.fromOffset(145, 270),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0
}, main)
corner(sidebar, 9)
stroke(sidebar, C.line, 0.35)

make("TextLabel", {
    Position = UDim2.fromOffset(14, 13),
    Size = UDim2.new(1, -25, 0, 15),
    BackgroundTransparency = 1,
    Text = "MENU",
    TextColor3 = C.muted,
    Font = Enum.Font.GothamBold,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left
}, sidebar)

local content = make("Frame", {
    Position = UDim2.fromOffset(172, 80),
    Size = UDim2.fromOffset(384, 270),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    ClipsDescendants = false
}, main)
corner(content, 9)
stroke(content, C.line, 0.35)

local pageTitle = make("TextLabel", {
    Position = UDim2.fromOffset(18, 15),
    Size = UDim2.new(1, -36, 0, 22),
    BackgroundTransparency = 1,
    Text = "INÍCIO",
    TextColor3 = C.white,
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left
}, content)

local pageSubtitle = make("TextLabel", {
    Position = UDim2.fromOffset(18, 39),
    Size = UDim2.new(1, -36, 0, 18),
    BackgroundTransparency = 1,
    Text = "Interface limpa e organizada.",
    TextColor3 = C.muted,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left
}, content)

local divider = make("Frame", {
    Position = UDim2.fromOffset(18, 68),
    Size = UDim2.new(1, -36, 0, 1),
    BackgroundColor3 = C.line,
    BorderSizePixel = 0
}, content)

local pages = {
    {name = "Início", icon = "⌂", description = "Visão geral da interface."},
    {name = "Visual", icon = "◉", description = "Espaço reservado para opções visuais."},
    {name = "Jogador", icon = "◎", description = "Espaço reservado para opções do jogador."},
    {name = "Configurações", icon = "⚙", description = "Personalização da interface."},
    {name = "Destruct", icon = "✕", description = "Fechar o painel."},
}

local info, destruct
local selected = nil
local tabButtons = {}
local destructPage = false
local function selectPage(page, button)
    if selected then
        TweenService:Create(selected, TweenInfo.new(0.15), {
            BackgroundColor3 = C.panel
        }):Play()
        selected.TextColor3 = C.soft
    end
    selected = button
    TweenService:Create(button, TweenInfo.new(0.15), {
        BackgroundColor3 = C.panel2
    }):Play()
    button.TextColor3 = C.white
    pageTitle.Text = string.upper(page.name)
    pageSubtitle.Text = page.description
    destructPage = (page.name == "Destruct")
    info.Visible = not destructPage
    destruct.Visible = destructPage
end

for i, page in ipairs(pages) do
    local btn = make("TextButton", {
        Position = UDim2.fromOffset(9, 40 + (i - 1) * 43),
        Size = UDim2.new(1, -18, 0, 35),
        BackgroundColor3 = C.panel,
        Text = page.icon .. "    " .. page.name,
        TextColor3 = C.soft,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
        BorderSizePixel = 0
    }, sidebar)
    corner(btn, 7)
    make("UIPadding", {PaddingLeft = UDim.new(0, 11)}, btn)
    btn.MouseButton1Click:Connect(function()
        selectPage(page, btn)
    end)
    tabButtons[i] = btn
end

-- Minimal placeholder card
info = make("Frame", {
    Position = UDim2.fromOffset(18, 87),
    Size = UDim2.new(1, -36, 0, 82),
    BackgroundColor3 = C.panel2,
    BorderSizePixel = 0
}, content)
corner(info, 8)
stroke(info, C.line, 0.45)

make("TextLabel", {
    Position = UDim2.fromOffset(14, 13),
    Size = UDim2.new(1, -28, 0, 18),
    BackgroundTransparency = 1,
    Text = "BEM-VINDO",
    TextColor3 = C.white,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left
}, info)

make("TextLabel", {
    Position = UDim2.fromOffset(14, 35),
    Size = UDim2.new(1, -28, 0, 30),
    BackgroundTransparency = 1,
    Text = "Interface monocromática pronta para personalização.",
    TextColor3 = C.soft,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left
}, info)

destruct = make("TextButton", {
    Position = UDim2.new(0.5, -95, 0, 112),
    Size = UDim2.fromOffset(190, 42),
    Visible = false,
    ZIndex = 20,
    BackgroundColor3 = Color3.fromRGB(145, 20, 25),
    BackgroundTransparency = 0.38,
    Text = "DESTRUCT",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Font = Enum.Font.GothamBlack,
    TextSize = 13,
    TextTransparency = 0.05,
    AutoButtonColor = false,
    BorderSizePixel = 0
}, content)
corner(destruct, 9)
local destructStroke = stroke(destruct, Color3.fromRGB(255, 75, 80), 0.35)
destructStroke.Thickness = 1.4

-- Select the initial page after its page elements exist.
selectPage(pages[1], tabButtons[1])

-- The button only closes this interface.
destruct.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

-- Visual pulse animation.
task.spawn(function()
    while destruct.Parent do
        local down = TweenService:Create(destruct, TweenInfo.new(
            0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut
        ), {
            BackgroundColor3 = Color3.fromRGB(190, 25, 32),
            BackgroundTransparency = 0.32,
            TextColor3 = Color3.fromRGB(255, 255, 255)
        })
        down:Play()
        down.Completed:Wait()
        if not destruct.Parent then break end
        local up = TweenService:Create(destruct, TweenInfo.new(
            0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut
        ), {
            BackgroundColor3 = Color3.fromRGB(105, 14, 19),
            BackgroundTransparency = 0.48,
            TextColor3 = Color3.fromRGB(235, 235, 235)
        })
        up:Play()
        up.Completed:Wait()
    end
end)

make("TextLabel", {
    Position = UDim2.new(0, 18, 1, -27),
    Size = UDim2.new(1, -36, 0, 13),
    BackgroundTransparency = 1,
    Text = "TONY COUNTRY  •  MONOCHROME",
    TextColor3 = C.muted,
    Font = Enum.Font.Gotham,
    TextSize = 8,
    TextXAlignment = Enum.TextXAlignment.Left
}, content)

-- Subtle entrance animation
main.BackgroundTransparency = 1
main.Size = UDim2.fromOffset(550, 350)
main.Position = UDim2.new(0.5, -275, 0.5, -175)
TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
    BackgroundTransparency = 0,
    Size = UDim2.fromOffset(570, 365),
    Position = UDim2.new(0.5, -285, 0.5, -182)
}):Play()

-- Drag window freely by holding the top header area.
local dragging = false
local dragStart = nil
local startPos = nil
local activeTouch = nil

local function pointInsideHeader(point)
    local pos = header.AbsolutePosition
    local size = header.AbsoluteSize
    return point.X >= pos.X and point.X <= pos.X + size.X
        and point.Y >= pos.Y and point.Y <= pos.Y + size.Y
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end

    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        local mousePoint = UserInputService:GetMouseLocation()
        if pointInsideHeader(mousePoint) then
            dragging = true
            dragStart = mousePoint
            startPos = main.Position
        end
    elseif input.UserInputType == Enum.UserInputType.Touch then
        if pointInsideHeader(input.Position) then
            dragging = true
            activeTouch = input
            dragStart = input.Position
            startPos = main.Position
        end
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if not dragging then return end

    local pointerPosition
    if input.UserInputType == Enum.UserInputType.MouseMovement then
        pointerPosition = UserInputService:GetMouseLocation()
    elseif input.UserInputType == Enum.UserInputType.Touch and input == activeTouch then
        pointerPosition = input.Position
    end

    if pointerPosition then
        local delta = pointerPosition - dragStart
        main.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or (input.UserInputType == Enum.UserInputType.Touch and input == activeTouch) then
        dragging = false
        activeTouch = nil
    end
end)
