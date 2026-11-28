--!strict
-- Tony Country | Premium Neon UI
-- Script visual independente para execução via Solara/loadstring.
-- Não contém funções de mira, ESP ou interação com outros jogadores.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
if not player then
    error("Tony Country UI: jogador local não encontrado.")
end

-- Solara: tenta primeiro a interface protegida do executor; usa CoreGui como fallback.
local uiParent: Instance? = nil
local getHui = gethui
if typeof(getHui) == "function" then
    local ok, result = pcall(getHui)
    if ok and typeof(result) == "Instance" then
        uiParent = result
    end
end
if not uiParent then
    local ok, result = pcall(function()
        return game:GetService("CoreGui")
    end)
    if ok then uiParent = result end
end
if not uiParent then
    local ok, result = pcall(function()
        return player:WaitForChild("PlayerGui")
    end)
    if ok then uiParent = result end
end
if not uiParent then
    error("Tony Country UI: não foi possível encontrar onde exibir a interface.")
end

local old = uiParent:FindFirstChild("TonyCountryPremium")
if old then old:Destroy() end

local C = {
    bg = Color3.fromRGB(8, 11, 20),
    panel = Color3.fromRGB(13, 18, 31),
    panel2 = Color3.fromRGB(18, 25, 42),
    panel3 = Color3.fromRGB(22, 31, 51),
    cyan = Color3.fromRGB(0, 225, 255),
    blue = Color3.fromRGB(47, 118, 255),
    purple = Color3.fromRGB(155, 83, 255),
    white = Color3.fromRGB(238, 245, 255),
    muted = Color3.fromRGB(132, 148, 176),
    green = Color3.fromRGB(65, 235, 166),
}

local gui = Instance.new("ScreenGui")
gui.Name = "TonyCountryPremium"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = uiParent

local function corner(parent: Instance, radius: number)
    local u = Instance.new("UICorner")
    u.CornerRadius = UDim.new(0, radius)
    u.Parent = parent
    return u
end

local function stroke(parent: Instance, color: Color3, thickness: number, transparency: number?)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness
    s.Transparency = transparency or 0
    s.Parent = parent
    return s
end

local function gradient(parent: Instance, a: Color3, b: Color3, rotation: number?)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, a),
        ColorSequenceKeypoint.new(1, b),
    })
    g.Rotation = rotation or 0
    g.Parent = parent
    return g
end

local function label(parent: Instance, text: string, size: number, color: Color3, font: Enum.Font?)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = color
    l.TextSize = size
    l.Font = font or Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = parent
    return l
end

local shadow = Instance.new("Frame")
shadow.Name = "NeonAura"
shadow.AnchorPoint = Vector2.new(0.5, 0.5)
shadow.Position = UDim2.fromScale(0.5, 0.5)
shadow.Size = UDim2.fromOffset(710, 490)
shadow.BackgroundColor3 = C.cyan
shadow.BackgroundTransparency = 0.91
shadow.BorderSizePixel = 0
shadow.Parent = gui
corner(shadow, 22)
local auraStroke = stroke(shadow, C.cyan, 3, 0.38)
gradient(auraStroke, C.cyan, C.purple, 20)

local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.fromOffset(680, 460)
main.BackgroundColor3 = C.bg
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Parent = gui
corner(main, 18)
local mainStroke = stroke(main, C.cyan, 1.35, 0.18)
gradient(mainStroke, C.cyan, C.purple, 15)

local topGlow = Instance.new("Frame")
topGlow.Size = UDim2.new(1, 0, 0, 3)
topGlow.BackgroundColor3 = C.cyan
topGlow.BorderSizePixel = 0
topGlow.Parent = main
gradient(topGlow, C.cyan, C.purple, 0)

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 76)
header.BackgroundColor3 = C.panel
header.BorderSizePixel = 0
header.Parent = main
local headerLine = Instance.new("Frame")
headerLine.Position = UDim2.new(0, 22, 1, -1)
headerLine.Size = UDim2.new(1, -44, 0, 1)
headerLine.BackgroundColor3 = C.cyan
headerLine.BackgroundTransparency = 0.55
headerLine.BorderSizePixel = 0
headerLine.Parent = header

local avatarFrame = Instance.new("Frame")
avatarFrame.Position = UDim2.fromOffset(22, 17)
avatarFrame.Size = UDim2.fromOffset(42, 42)
avatarFrame.BackgroundColor3 = C.panel3
avatarFrame.BorderSizePixel = 0
avatarFrame.Parent = header
corner(avatarFrame, 13)
local avatarStroke = stroke(avatarFrame, C.cyan, 1.4, 0.08)
gradient(avatarStroke, C.cyan, C.purple, 45)

local avatar = Instance.new("ImageLabel")
avatar.Name = "PlayerAvatar"
avatar.AnchorPoint = Vector2.new(0.5, 0.5)
avatar.Position = UDim2.fromScale(0.5, 0.5)
avatar.Size = UDim2.fromOffset(36, 36)
avatar.BackgroundColor3 = C.panel2
avatar.BorderSizePixel = 0
avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(player.UserId) .. "&w=150&h=150"
avatar.ScaleType = Enum.ScaleType.Crop
avatar.Parent = avatarFrame
corner(avatar, 11)

-- Foto do avatar do jogador ao lado do nome
local avatar = Instance.new("ImageLabel")
avatar.Name = "PlayerAvatar"
avatar.Position = UDim2.fromOffset(77, 17)
avatar.Size = UDim2.fromOffset(42, 42)
avatar.BackgroundColor3 = C.panel3
avatar.BorderSizePixel = 0
avatar.ScaleType = Enum.ScaleType.Crop
avatar.Image = ""
avatar.Parent = header
corner(avatar, 12)
local avatarStroke = stroke(avatar, C.cyan, 1.2, 0.12)
gradient(avatarStroke, C.cyan, C.purple, 45)

task.spawn(function()
    local ok, image = pcall(function()
        local content, _ready = Players:GetUserThumbnailAsync(
            player.UserId,
            Enum.ThumbnailType.HeadShot,
            Enum.ThumbnailSize.Size100x100
        )
        return content
    end)
    if ok and typeof(image) == "string" and avatar.Parent then
        avatar.Image = image
    end
end)

local title = label(header, "TONY COUNTRY", 17, C.white, Enum.Font.GothamBold)
title.Position = UDim2.fromOffset(130, 18)
title.Size = UDim2.fromOffset(220, 22)
local subtitle = label(header, "PREMIUM INTERFACE  /  STUDIO", 9, C.muted, Enum.Font.GothamMedium)
subtitle.Position = UDim2.fromOffset(131, 42)
subtitle.Size = UDim2.fromOffset(250, 16)

local statusDot = Instance.new("Frame")
statusDot.Position = UDim2.new(1, -122, 0, 30)
statusDot.Size = UDim2.fromOffset(7, 7)
statusDot.BackgroundColor3 = C.green
statusDot.BorderSizePixel = 0
statusDot.Parent = header
corner(statusDot, 20)
local status = label(header, "SYSTEM ONLINE", 9, C.muted, Enum.Font.GothamBold)
status.Position = UDim2.new(1, -108, 0, 25)
status.Size = UDim2.fromOffset(92, 18)

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -49, 0, 19)
close.Size = UDim2.fromOffset(29, 29)
close.Text = "×"
close.TextSize = 22
close.Font = Enum.Font.Gotham
close.TextColor3 = C.muted
close.BackgroundColor3 = C.panel2
close.AutoButtonColor = false
close.Parent = header
corner(close, 9)
close.MouseEnter:Connect(function()
    TweenService:Create(close, TweenInfo.new(0.15), {TextColor3 = C.white, BackgroundColor3 = Color3.fromRGB(75, 34, 60)}):Play()
end)
close.MouseLeave:Connect(function()
    TweenService:Create(close, TweenInfo.new(0.15), {TextColor3 = C.muted, BackgroundColor3 = C.panel2}):Play()
end)

local sidebar = Instance.new("Frame")
sidebar.Position = UDim2.fromOffset(18, 94)
sidebar.Size = UDim2.fromOffset(154, 344)
sidebar.BackgroundColor3 = C.panel
sidebar.BorderSizePixel = 0
sidebar.Parent = main
corner(sidebar, 13)
stroke(sidebar, Color3.fromRGB(37, 52, 78), 1, 0.35)

local navTitle = label(sidebar, "MENU PRINCIPAL", 9, C.muted, Enum.Font.GothamBold)
navTitle.Position = UDim2.fromOffset(15, 17)
navTitle.Size = UDim2.new(1, -25, 0, 16)

local content = Instance.new("Frame")
content.Position = UDim2.fromOffset(188, 94)
content.Size = UDim2.fromOffset(474, 344)
content.BackgroundTransparency = 1
content.Parent = main

local pages: {[string]: Frame} = {}
local navButtons: {[string]: TextButton} = {}
local currentPage = "Overview"

local function makePage(name: string): Frame
    local p = Instance.new("Frame")
    p.Name = name
    p.Size = UDim2.fromScale(1, 1)
    p.BackgroundTransparency = 1
    p.Visible = false
    p.Parent = content
    pages[name] = p
    return p
end

local overview = makePage("Overview")
local appearance = makePage("Appearance")
local about = makePage("About")

local function makeNav(name: string, iconText: string, y: number)
    local b = Instance.new("TextButton")
    b.Position = UDim2.fromOffset(9, y)
    b.Size = UDim2.new(1, -18, 0, 42)
    b.BackgroundColor3 = C.panel
    b.Text = ""
    b.AutoButtonColor = false
    b.Parent = sidebar
    corner(b, 9)
    local accent = Instance.new("Frame")
    accent.Size = UDim2.new(0, 3, 1, -14)
    accent.Position = UDim2.fromOffset(0, 7)
    accent.BackgroundColor3 = C.cyan
    accent.BorderSizePixel = 0
    accent.Visible = false
    accent.Parent = b
    corner(accent, 5)
    local ico = label(b, iconText, 14, C.muted, Enum.Font.GothamBold)
    ico.Position = UDim2.fromOffset(13, 0)
    ico.Size = UDim2.fromOffset(22, 42)
    local txt = label(b, name, 11, C.muted, Enum.Font.GothamSemibold)
    txt.Position = UDim2.fromOffset(42, 0)
    txt.Size = UDim2.new(1, -48, 1, 0)
    navButtons[name] = b
    b.MouseButton1Click:Connect(function()
        currentPage = name
        for pageName, page in pairs(pages) do page.Visible = pageName == name end
        for navName, button in pairs(navButtons) do
            local selected = navName == name
            button.BackgroundColor3 = selected and C.panel3 or C.panel
            local accentBar = button:FindFirstChildOfClass("Frame")
            if accentBar then accentBar.Visible = selected end
            for _, child in ipairs(button:GetChildren()) do
                if child:IsA("TextLabel") then child.TextColor3 = selected and C.white or C.muted end
            end
        end
    end)
    return b
end

makeNav("Overview", "⌂", 43)
makeNav("Appearance", "✧", 92)
makeNav("About", "ⓘ", 141)

local sideBottom = label(sidebar, "VERSION  2.0.1", 8, Color3.fromRGB(79, 96, 124), Enum.Font.GothamBold)
sideBottom.Position = UDim2.fromOffset(15, 315)
sideBottom.Size = UDim2.new(1, -25, 0, 15)

local welcome = label(overview, "Painel de controle", 21, C.white, Enum.Font.GothamBold)
welcome.Position = UDim2.fromOffset(3, 1)
welcome.Size = UDim2.new(1, -6, 0, 29)
local welcomeSub = label(overview, "Uma interface limpa, moderna e com personalidade.", 10, C.muted)
welcomeSub.Position = UDim2.fromOffset(4, 31)
welcomeSub.Size = UDim2.new(1, -8, 0, 18)

local hero = Instance.new("Frame")
hero.Position = UDim2.fromOffset(3, 66)
hero.Size = UDim2.new(1, -6, 0, 112)
hero.BackgroundColor3 = C.panel
hero.BorderSizePixel = 0
hero.Parent = overview
corner(hero, 13)
local heroStroke = stroke(hero, C.blue, 1, 0.48)
gradient(heroStroke, C.cyan, C.purple, 20)
local heroGlow = Instance.new("Frame")
heroGlow.Position = UDim2.new(1, -112, 0, 0)
heroGlow.Size = UDim2.fromOffset(112, 112)
heroGlow.BackgroundColor3 = C.purple
heroGlow.BackgroundTransparency = 0.88
heroGlow.BorderSizePixel = 0
heroGlow.Parent = hero
corner(heroGlow, 13)
local heroTag = label(hero, "DESTAQUE", 8, C.cyan, Enum.Font.GothamBold)
heroTag.Position = UDim2.fromOffset(18, 17)
heroTag.Size = UDim2.fromOffset(100, 14)
local heroTitle = label(hero, "Seu espaço.\nSeu estilo.", 20, C.white, Enum.Font.GothamBold)
heroTitle.Position = UDim2.fromOffset(18, 36)
heroTitle.Size = UDim2.fromOffset(240, 55)
heroTitle.TextYAlignment = Enum.TextYAlignment.Top
local heroMark = label(hero, "✦", 42, C.cyan, Enum.Font.GothamBold)
heroMark.Position = UDim2.new(1, -82, 0, 28)
heroMark.Size = UDim2.fromOffset(55, 55)
heroMark.TextXAlignment = Enum.TextXAlignment.Center

local function makeStat(x: number, captionText: string, valueText: string, accentColor: Color3)
    local card = Instance.new("Frame")
    card.Position = UDim2.fromOffset(x, 192)
    card.Size = UDim2.fromOffset(143, 76)
    card.BackgroundColor3 = C.panel
    card.BorderSizePixel = 0
    card.Parent = overview
    corner(card, 11)
    stroke(card, Color3.fromRGB(39, 55, 82), 1, 0.35)
    local bar = Instance.new("Frame")
    bar.Position = UDim2.fromOffset(13, 13)
    bar.Size = UDim2.fromOffset(3, 48)
    bar.BackgroundColor3 = accentColor
    bar.BorderSizePixel = 0
    bar.Parent = card
    corner(bar, 5)
    local cap = label(card, captionText, 9, C.muted, Enum.Font.GothamBold)
    cap.Position = UDim2.fromOffset(25, 14)
    cap.Size = UDim2.fromOffset(108, 15)
    local val = label(card, valueText, 16, C.white, Enum.Font.GothamBold)
    val.Position = UDim2.fromOffset(25, 34)
    val.Size = UDim2.fromOffset(108, 23)
end

makeStat(3, "INTERFACE", "Premium", C.cyan)
makeStat(158, "VISUAL", "Neon FX", C.purple)
makeStat(313, "STATUS", "Ativo", C.green)

local demo = Instance.new("TextButton")
demo.Position = UDim2.fromOffset(3, 284)
demo.Size = UDim2.new(1, -6, 0, 43)
demo.BackgroundColor3 = C.panel3
demo.Text = "  TESTAR EFEITO NEON"
demo.TextColor3 = C.white
demo.TextSize = 10
demo.Font = Enum.Font.GothamBold
demo.TextXAlignment = Enum.TextXAlignment.Left
demo.AutoButtonColor = false
demo.Parent = overview
corner(demo, 10)
local demoStroke = stroke(demo, C.cyan, 1, 0.25)
gradient(demoStroke, C.cyan, C.purple, 0)
local demoIcon = label(demo, "↗", 17, C.cyan, Enum.Font.GothamBold)
demoIcon.Position = UDim2.new(1, -37, 0, 0)
demoIcon.Size = UDim2.fromOffset(25, 43)
demoIcon.TextXAlignment = Enum.TextXAlignment.Center
demo.MouseButton1Click:Connect(function()
    local target = demoStroke.Transparency > 0.5 and 0.05 or 0.7
    TweenService:Create(demoStroke, TweenInfo.new(0.25), {Transparency = target}):Play()
    TweenService:Create(shadow, TweenInfo.new(0.25), {BackgroundTransparency = target > 0.5 and 0.96 or 0.84}):Play()
end)

local appearanceTitle = label(appearance, "Aparência", 21, C.white, Enum.Font.GothamBold)
appearanceTitle.Position = UDim2.fromOffset(3, 1)
appearanceTitle.Size = UDim2.new(1, -6, 0, 29)
local appearanceSub = label(appearance, "Detalhes visuais da interface.", 10, C.muted)
appearanceSub.Position = UDim2.fromOffset(4, 31)
appearanceSub.Size = UDim2.new(1, -8, 0, 18)

local themeCard = Instance.new("Frame")
themeCard.Position = UDim2.fromOffset(3, 68)
themeCard.Size = UDim2.new(1, -6, 0, 94)
themeCard.BackgroundColor3 = C.panel
themeCard.BorderSizePixel = 0
themeCard.Parent = appearance
corner(themeCard, 12)
stroke(themeCard, Color3.fromRGB(39, 55, 82), 1, 0.35)
local themeLabel = label(themeCard, "TEMA ATUAL", 9, C.muted, Enum.Font.GothamBold)
themeLabel.Position = UDim2.fromOffset(16, 14)
themeLabel.Size = UDim2.fromOffset(150, 16)
local themeName = label(themeCard, "Cyber Neon", 16, C.white, Enum.Font.GothamBold)
themeName.Position = UDim2.fromOffset(16, 35)
themeName.Size = UDim2.fromOffset(180, 23)
local swatches = {C.cyan, C.blue, C.purple}
for i, color in ipairs(swatches) do
    local swatch = Instance.new("Frame")
    swatch.Position = UDim2.new(1, -112 + (i - 1) * 31, 0, 32)
    swatch.Size = UDim2.fromOffset(21, 21)
    swatch.BackgroundColor3 = color
    swatch.BorderSizePixel = 0
    swatch.Parent = themeCard
    corner(swatch, 7)
    stroke(swatch, Color3.fromRGB(255, 255, 255), 1, 0.7)
end

local aboutTitle = label(about, "Sobre o projeto", 21, C.white, Enum.Font.GothamBold)
aboutTitle.Position = UDim2.fromOffset(3, 1)
aboutTitle.Size = UDim2.new(1, -6, 0, 29)
local aboutSub = label(about, "Uma base visual para seu próprio jogo.", 10, C.muted)
aboutSub.Position = UDim2.fromOffset(4, 31)
aboutSub.Size = UDim2.new(1, -8, 0, 18)

local aboutCard = Instance.new("Frame")
aboutCard.Position = UDim2.fromOffset(3, 68)
aboutCard.Size = UDim2.new(1, -6, 0, 150)
aboutCard.BackgroundColor3 = C.panel
aboutCard.BorderSizePixel = 0
aboutCard.Parent = about
corner(aboutCard, 12)
stroke(aboutCard, Color3.fromRGB(39, 55, 82), 1, 0.35)
local aboutText = label(aboutCard, "TONY COUNTRY  /  PREMIUM UI\n\nInterface demonstrativa feita em Luau.\nPersonalize textos, cores e componentes\npara usar no seu próprio projeto.", 11, C.muted)
aboutText.Position = UDim2.fromOffset(17, 17)
aboutText.Size = UDim2.new(1, -34, 1, -34)
aboutText.TextYAlignment = Enum.TextYAlignment.Top

-- Seleção inicial
navButtons["Overview"].BackgroundColor3 = C.panel3
for _, child in ipairs(navButtons["Overview"]:GetChildren()) do
    if child:IsA("TextLabel") then child.TextColor3 = C.white end
end
local initialAccent = navButtons["Overview"]:FindFirstChildOfClass("Frame")
if initialAccent then initialAccent.Visible = true end
overview.Visible = true

-- Janela arrastável pelo cabeçalho
local dragging = false
local dragStart: Vector2? = nil
local startPosition: UDim2? = nil
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and dragStart and startPosition and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        shadow.Position = main.Position
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

close.MouseButton1Click:Connect(function()
    local tween = TweenService:Create(main, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Size = UDim2.fromOffset(640, 430),
        BackgroundTransparency = 1,
    })
    TweenService:Create(shadow, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
    tween:Play()
    tween.Completed:Wait()
    gui:Destroy()
end)

-- Entrada suave
main.Size = UDim2.fromOffset(640, 430)
main.BackgroundTransparency = 1
shadow.BackgroundTransparency = 1
TweenService:Create(main, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
    Size = UDim2.fromOffset(680, 460),
    BackgroundTransparency = 0,
}):Play()
TweenService:Create(shadow, TweenInfo.new(0.4), {BackgroundTransparency = 0.91}):Play()

-- Pulso discreto da aura
task.spawn(function()
    while gui.Parent do
        TweenService:Create(auraStroke, TweenInfo.new(1.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Transparency = 0.62}):Play()
        task.wait(1.35)
        if not gui.Parent then break end
        TweenService:Create(auraStroke, TweenInfo.new(1.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Transparency = 0.28}):Play()
        task.wait(1.35)
    end
end)

