--[[
    TONY COUNTRY — Minimal UI
    Uso: Roblox Studio > StarterPlayer > StarterPlayerScripts > LocalScript
    Interface visual independente. Não contém funções de exploit, ESP ou aimbot.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("TonyCountryMinimal")
if old then
    old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "TonyCountryMinimal"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local function make(className, props, parent)
    local obj = Instance.new(className)
    for key, value in pairs(props) do
        obj[key] = value
    end
    obj.Parent = parent
    return obj
end

local function round(parent, radius)
    make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function stroke(parent, color, transparency, thickness)
    make("UIStroke", {
        Color = color,
        Transparency = transparency or 0,
        Thickness = thickness or 1
    }, parent)
end

local panel = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(330, 205),
    BackgroundColor3 = Color3.fromRGB(13, 16, 22),
    BorderSizePixel = 0
}, gui)
round(panel, 12)
stroke(panel, Color3.fromRGB(48, 205, 190), 0.55, 1)

local topLine = make("Frame", {
    Size = UDim2.new(1, -28, 0, 2),
    Position = UDim2.fromOffset(14, 0),
    BackgroundColor3 = Color3.fromRGB(48, 205, 190),
    BorderSizePixel = 0
}, panel)
round(topLine, 2)

local avatar = make("ImageLabel", {
    Name = "Avatar",
    Position = UDim2.fromOffset(17, 17),
    Size = UDim2.fromOffset(38, 38),
    BackgroundColor3 = Color3.fromRGB(25, 31, 39),
    BorderSizePixel = 0,
    Image = ""
}, panel)
round(avatar, 19)

task.spawn(function()
    local ok, image = pcall(function()
        return Players:GetUserThumbnailAsync(
            player.UserId,
            Enum.ThumbnailType.HeadShot,
            Enum.ThumbnailSize.Size100x100
        )
    end)
    if ok then
        avatar.Image = image
    end
end)

make("TextLabel", {
    Position = UDim2.fromOffset(66, 17),
    Size = UDim2.new(1, -110, 0, 21),
    BackgroundTransparency = 1,
    Text = "TONY COUNTRY",
    TextColor3 = Color3.fromRGB(240, 245, 248),
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
}, panel)

make("TextLabel", {
    Position = UDim2.fromOffset(66, 38),
    Size = UDim2.new(1, -110, 0, 16),
    BackgroundTransparency = 1,
    Text = "PAINEL PERSONALIZADO",
    TextColor3 = Color3.fromRGB(117, 132, 145),
    TextSize = 9,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left
}, panel)

local close = make("TextButton", {
    Name = "Close",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -14, 0, 19),
    Size = UDim2.fromOffset(25, 25),
    BackgroundColor3 = Color3.fromRGB(27, 34, 42),
    Text = "×",
    TextColor3 = Color3.fromRGB(190, 204, 213),
    TextSize = 18,
    Font = Enum.Font.Gotham,
    AutoButtonColor = false
}, panel)
round(close, 7)

local divider = make("Frame", {
    Position = UDim2.fromOffset(14, 68),
    Size = UDim2.new(1, -28, 0, 1),
    BackgroundColor3 = Color3.fromRGB(39, 48, 58),
    BorderSizePixel = 0
}, panel)

make("TextLabel", {
    Position = UDim2.fromOffset(17, 83),
    Size = UDim2.new(1, -34, 0, 17),
    BackgroundTransparency = 1,
    Text = "VISÃO GERAL",
    TextColor3 = Color3.fromRGB(105, 123, 137),
    TextSize = 10,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
}, panel)

local status = make("Frame", {
    Position = UDim2.fromOffset(17, 111),
    Size = UDim2.new(1, -34, 0, 48),
    BackgroundColor3 = Color3.fromRGB(20, 26, 34),
    BorderSizePixel = 0
}, panel)
round(status, 8)

make("Frame", {
    Position = UDim2.fromOffset(12, 17),
    Size = UDim2.fromOffset(7, 7),
    BackgroundColor3 = Color3.fromRGB(48, 205, 190),
    BorderSizePixel = 0
}, status)
round(status:FindFirstChildOfClass("Frame"), 4)

make("TextLabel", {
    Position = UDim2.fromOffset(29, 0),
    Size = UDim2.new(1, -40, 1, 0),
    BackgroundTransparency = 1,
    Text = "Interface carregada",
    TextColor3 = Color3.fromRGB(218, 228, 234),
    TextSize = 12,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left
}, status)

make("TextLabel", {
    Position = UDim2.fromOffset(17, 171),
    Size = UDim2.new(1, -34, 0, 17),
    BackgroundTransparency = 1,
    Text = "TONY COUNTRY  •  MINIMAL",
    TextColor3 = Color3.fromRGB(81, 96, 109),
    TextSize = 9,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left
}, panel)

local function setVisible()
    panel.Visible = not panel.Visible
end

close.MouseButton1Click:Connect(setVisible)

-- Animação discreta de entrada
panel.Position = UDim2.fromScale(0.5, 0.53)
panel.BackgroundTransparency = 1
TweenService:Create(panel, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 0
}):Play()
