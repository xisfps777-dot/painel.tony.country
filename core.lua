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
    bg = Color3.fromRGB(13, 13, 14),
    panel = Color3.fromRGB(20, 20, 22),
    panel2 = Color3.fromRGB(27, 27, 29),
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

local close = make("TextButton", {
    Position = UDim2.new(1, -43, 0, 17),
    Size = UDim2.fromOffset(26, 26),
    BackgroundColor3 = C.panel2,
    Text = "×",
    TextColor3 = C.soft,
    Font = Enum.Font.Gotham,
    TextSize = 20,
    AutoButtonColor = false,
    BorderSizePixel = 0
}, header)
corner(close, 7)
close.MouseButton1Click:Connect(function() gui:Destroy() end)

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
    BorderSizePixel = 0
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
    {name = "Aimbot", icon = "◎", description = "Área visual demonstrativa de configurações de mira."},
    {name = "ESP", icon = "◉", description = "Área visual demonstrativa de opções de destaque."},
    {name = "Configurações", icon = "⚙", description = "Personalização da interface."},
}

local selected = nil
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
    if i == 1 then selectPage(page, btn) end
end

-- Minimal placeholder card
local info = make("Frame", {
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
    Text = "PAINEL " .. string.upper(LocalPlayer.DisplayName),
    TextColor3 = C.white,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left
}, info)

make("TextLabel", {
    Position = UDim2.fromOffset(14, 35),
    Size = UDim2.new(1, -28, 0, 30),
    BackgroundTransparency = 1,
    Text = "Controles demonstrativos — não executam ações no jogo.",
    TextColor3 = C.soft,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left
}, info)

local function addDemoToggle(label, y)
    local row = make("Frame", {
        Position = UDim2.fromOffset(18, y),
        Size = UDim2.new(1, -36, 0, 42),
        BackgroundColor3 = C.panel2,
        BorderSizePixel = 0
    }, content)
    corner(row, 8)
    stroke(row, C.line, 0.5)

    make("TextLabel", {
        Position = UDim2.fromOffset(13, 0),
        Size = UDim2.new(1, -75, 1, 0),
        BackgroundTransparency = 1,
        Text = label,
        TextColor3 = C.white,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left
    }, row)

    local toggle = make("TextButton", {
        Position = UDim2.new(1, -55, 0.5, -10),
        Size = UDim2.fromOffset(42, 20),
        BackgroundColor3 = C.line,
        Text = "",
        AutoButtonColor = false,
        BorderSizePixel = 0
    }, row)
    corner(toggle, 10)

    local knob = make("Frame", {
        Position = UDim2.fromOffset(3, 3),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = C.soft,
        BorderSizePixel = 0
    }, toggle)
    corner(knob, 7)

    local enabled = false
    toggle.MouseButton1Click:Connect(function()
        enabled = not enabled
        TweenService:Create(toggle, TweenInfo.new(0.16), {
            BackgroundColor3 = enabled and Color3.fromRGB(95, 95, 100) or C.line
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.16), {
            Position = enabled and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3),
            BackgroundColor3 = enabled and C.white or C.soft
        }):Play()
    end)
end

addDemoToggle("Ativar aimbot (visual)", 181)
addDemoToggle("Ativar ESP (visual)", 231)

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

-- Drag window
local dragging, dragStart, startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

