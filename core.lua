-- Tony Country | Premium UI Demo
-- Uso: Roblox Studio, em um LocalScript dentro de StarterPlayer > StarterPlayerScripts.
-- Demonstração visual independente: não contém ESP, aimbot, executor ou integração com jogos de terceiros.

--!strict

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("TonyCountryPremiumDemo")
if old then old:Destroy() end

local C = {
    bg = Color3.fromRGB(10, 13, 19),
    panel = Color3.fromRGB(16, 21, 30),
    panel2 = Color3.fromRGB(21, 28, 39),
    stroke = Color3.fromRGB(39, 51, 68),
    blue = Color3.fromRGB(55, 139, 255),
    blueSoft = Color3.fromRGB(25, 59, 102),
    text = Color3.fromRGB(239, 244, 252),
    muted = Color3.fromRGB(135, 149, 169),
    green = Color3.fromRGB(77, 205, 150),
}

local function corner(parent: Instance, radius: number)
    local ui = Instance.new("UICorner")
    ui.CornerRadius = UDim.new(0, radius)
    ui.Parent = parent
    return ui
end

local function stroke(parent: Instance, color: Color3?, transparency: number?)
    local ui = Instance.new("UIStroke")
    ui.Color = color or C.stroke
    ui.Thickness = 1
    ui.Transparency = transparency or 0
    ui.Parent = parent
    return ui
end

local function label(parent: Instance, value: string, size: number, color: Color3, bold: boolean?)
    local obj = Instance.new("TextLabel")
    obj.BackgroundTransparency = 1
    obj.Text = value
    obj.TextColor3 = color
    obj.TextSize = size
    obj.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    obj.TextXAlignment = Enum.TextXAlignment.Left
    obj.TextYAlignment = Enum.TextYAlignment.Center
    obj.Parent = parent
    return obj
end

local function tween(obj: Instance, props: {[string]: any}, duration: number?)
    TweenService:Create(obj, TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props):Play()
end

local gui = Instance.new("ScreenGui")
gui.Name = "TonyCountryPremiumDemo"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local window = Instance.new("Frame")
window.Name = "Window"
window.AnchorPoint = Vector2.new(0.5, 0.5)
window.Position = UDim2.fromScale(0.5, 0.5)
window.Size = UDim2.fromOffset(720, 480)
window.BackgroundColor3 = C.bg
window.BorderSizePixel = 0
window.Parent = gui
corner(window, 14)
stroke(window, C.stroke, 0.1)

local scale = Instance.new("UIScale")
scale.Scale = 1
scale.Parent = window

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 62)
top.BackgroundColor3 = C.panel
 top.BorderSizePixel = 0
top.Parent = window
corner(top, 14)

local topCover = Instance.new("Frame")
topCover.Position = UDim2.new(0, 0, 1, -14)
topCover.Size = UDim2.new(1, 0, 0, 14)
topCover.BackgroundColor3 = C.panel
topCover.BorderSizePixel = 0
topCover.Parent = top

local logo = Instance.new("Frame")
logo.Position = UDim2.fromOffset(18, 13)
logo.Size = UDim2.fromOffset(36, 36)
logo.BackgroundColor3 = C.blueSoft
logo.BorderSizePixel = 0
logo.Parent = top
corner(logo, 10)
local logoText = label(logo, "TC", 14, C.text, true)
logoText.Size = UDim2.fromScale(1, 1)
logoText.TextXAlignment = Enum.TextXAlignment.Center

local title = label(top, "TONY COUNTRY", 14, C.text, true)
title.Position = UDim2.fromOffset(65, 10)
title.Size = UDim2.fromOffset(220, 20)
local subtitle = label(top, "PREMIUM INTERFACE  •  UI DEMO", 9, C.muted, true)
subtitle.Position = UDim2.fromOffset(66, 31)
subtitle.Size = UDim2.fromOffset(250, 16)

local status = Instance.new("Frame")
status.AnchorPoint = Vector2.new(1, 0.5)
status.Position = UDim2.new(1, -58, 0.5, 0)
status.Size = UDim2.fromOffset(92, 26)
status.BackgroundColor3 = Color3.fromRGB(18, 42, 39)
status.BorderSizePixel = 0
status.Parent = top
corner(status, 8)
local statusText = label(status, "●  READY", 9, C.green, true)
statusText.Size = UDim2.fromScale(1, 1)
statusText.TextXAlignment = Enum.TextXAlignment.Center

local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0.5)
close.Position = UDim2.new(1, -16, 0.5, 0)
close.Size = UDim2.fromOffset(28, 28)
close.BackgroundColor3 = C.panel2
close.Text = "×"
close.TextColor3 = C.muted
close.TextSize = 20
close.Font = Enum.Font.Gotham
close.BorderSizePixel = 0
close.Parent = top
corner(close, 8)
close.MouseButton1Click:Connect(function() gui:Destroy() end)
close.MouseEnter:Connect(function() tween(close, {BackgroundColor3 = Color3.fromRGB(105, 42, 50), TextColor3 = C.text}) end)
close.MouseLeave:Connect(function() tween(close, {BackgroundColor3 = C.panel2, TextColor3 = C.muted}) end)

local sidebar = Instance.new("Frame")
sidebar.Position = UDim2.fromOffset(14, 76)
sidebar.Size = UDim2.new(0, 174, 1, -90)
sidebar.BackgroundColor3 = C.panel
sidebar.BorderSizePixel = 0
sidebar.Parent = window
corner(sidebar, 11)

local sideCaption = label(sidebar, "WORKSPACE", 9, C.muted, true)
sideCaption.Position = UDim2.fromOffset(15, 15)
sideCaption.Size = UDim2.new(1, -25, 0, 20)

local navHolder = Instance.new("Frame")
navHolder.Position = UDim2.fromOffset(8, 43)
navHolder.Size = UDim2.new(1, -16, 0, 170)
navHolder.BackgroundTransparency = 1
navHolder.Parent = sidebar
local navLayout = Instance.new("UIListLayout")
navLayout.Padding = UDim.new(0, 7)
navLayout.SortOrder = Enum.SortOrder.LayoutOrder
navLayout.Parent = navHolder

local sideBottom = label(sidebar, "TONY COUNTRY  /  UI", 8, C.muted, true)
sideBottom.Position = UDim2.new(0, 14, 1, -30)
sideBottom.Size = UDim2.new(1, -25, 0, 16)

local content = Instance.new("Frame")
content.Position = UDim2.fromOffset(202, 76)
content.Size = UDim2.new(1, -216, 1, -90)
content.BackgroundTransparency = 1
content.Parent = window

local pages: {[string]: Frame} = {}
local navButtons: {[string]: TextButton} = {}
local activePage = "Overview"

local function makePage(name: string)
    local page = Instance.new("Frame")
    page.Name = name
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.Parent = content
    pages[name] = page
    return page
end

local function section(parent: Instance, pos: UDim2, size: UDim2, heading: string, detail: string?)
    local card = Instance.new("Frame")
    card.Position = pos
    card.Size = size
    card.BackgroundColor3 = C.panel
    card.BorderSizePixel = 0
    card.Parent = parent
    corner(card, 10)
    stroke(card, C.stroke, 0.25)
    local h = label(card, heading, 12, C.text, true)
    h.Position = UDim2.fromOffset(14, 10)
    h.Size = UDim2.new(1, -28, 0, 22)
    if detail then
        local d = label(card, detail, 9, C.muted, false)
        d.Position = UDim2.fromOffset(14, 32)
        d.Size = UDim2.new(1, -28, 0, 18)
    end
    return card
end

local overview = makePage("Overview")
local welcome = label(overview, "Bem-vindo de volta.", 22, C.text, true)
welcome.Size = UDim2.new(1, 0, 0, 32)
local welcomeSub = label(overview, "Uma interface limpa, organizada e feita para personalização.", 10, C.muted)
welcomeSub.Position = UDim2.fromOffset(0, 34)
welcomeSub.Size = UDim2.new(1, 0, 0, 20)

local card1 = section(overview, UDim2.fromOffset(0, 72), UDim2.new(0.5, -7, 0, 112), "DESIGN SYSTEM", "Cores e componentes da interface")
local accent = Instance.new("Frame")
accent.Position = UDim2.fromOffset(14, 65)
accent.Size = UDim2.fromOffset(34, 5)
accent.BackgroundColor3 = C.blue
accent.BorderSizePixel = 0
accent.Parent = card1
corner(accent, 3)
local accentText = label(card1, "Electric blue accent", 9, C.muted)
accentText.Position = UDim2.fromOffset(58, 57)
accentText.Size = UDim2.new(1, -70, 0, 20)

local card2 = section(overview, UDim2.new(0.5, 7, 0, 72), UDim2.new(0.5, -7, 0, 112), "STATUS", "Demonstração visual")
local ready = label(card2, "●  Interface carregada", 10, C.green, true)
ready.Position = UDim2.fromOffset(14, 62)
ready.Size = UDim2.new(1, -28, 0, 20)

local preview = section(overview, UDim2.fromOffset(0, 198), UDim2.new(1, 0, 0, 150), "QUICK CUSTOMIZATION", "Exemplo de componentes visuais independentes")
local demoButton = Instance.new("TextButton")
demoButton.Position = UDim2.fromOffset(14, 70)
demoButton.Size = UDim2.fromOffset(142, 34)
demoButton.BackgroundColor3 = C.blue
 demoButton.Text = "Botão de exemplo"
demoButton.TextColor3 = Color3.new(1, 1, 1)
demoButton.TextSize = 10
demoButton.Font = Enum.Font.GothamBold
demoButton.BorderSizePixel = 0
demoButton.Parent = preview
corner(demoButton, 8)
demoButton.MouseEnter:Connect(function() tween(demoButton, {BackgroundColor3 = Color3.fromRGB(83, 157, 255)}) end)
demoButton.MouseLeave:Connect(function() tween(demoButton, {BackgroundColor3 = C.blue}) end)
demoButton.MouseButton1Click:Connect(function()
    demoButton.Text = "Funcionando ✓"
    task.delay(1.2, function() if demoButton.Parent then demoButton.Text = "Botão de exemplo" end end)
end)

local sampleSwitch = Instance.new("TextButton")
sampleSwitch.Position = UDim2.fromOffset(174, 70)
sampleSwitch.Size = UDim2.fromOffset(142, 34)
sampleSwitch.BackgroundColor3 = C.panel2
sampleSwitch.Text = "Alternância: OFF"
sampleSwitch.TextColor3 = C.muted
sampleSwitch.TextSize = 10
sampleSwitch.Font = Enum.Font.GothamBold
sampleSwitch.BorderSizePixel = 0
sampleSwitch.Parent = preview
corner(sampleSwitch, 8)
local switched = false
sampleSwitch.MouseButton1Click:Connect(function()
    switched = not switched
    sampleSwitch.Text = switched and "Alternância: ON" or "Alternância: OFF"
    tween(sampleSwitch, {BackgroundColor3 = switched and C.blueSoft or C.panel2, TextColor3 = switched and C.text or C.muted})
end)

local appearance = makePage("Appearance")
local apTitle = label(appearance, "Aparência", 22, C.text, true)
apTitle.Size = UDim2.new(1, 0, 0, 32)
local apSub = label(appearance, "Paleta, contraste e identidade visual da demonstração.", 10, C.muted)
apSub.Position = UDim2.fromOffset(0, 34)
apSub.Size = UDim2.new(1, 0, 0, 20)
local palette = section(appearance, UDim2.fromOffset(0, 72), UDim2.new(1, 0, 0, 190), "PALETA PREMIUM", "Cores utilizadas nesta interface")
local swatches = {{"Background", C.bg}, {"Panel", C.panel}, {"Electric blue", C.blue}, {"Text", C.text}}
for i, item in ipairs(swatches) do
    local y = 62 + (i - 1) * 29
    local chip = Instance.new("Frame")
    chip.Position = UDim2.fromOffset(14, y)
    chip.Size = UDim2.fromOffset(18, 18)
    chip.BackgroundColor3 = item[2]
    chip.BorderSizePixel = 0
    chip.Parent = palette
    corner(chip, 5)
    stroke(chip, C.stroke, 0.2)
    local swatchName = label(palette, item[1], 10, C.text)
    swatchName.Position = UDim2.fromOffset(44, y - 1)
    swatchName.Size = UDim2.new(1, -58, 0, 20)
end

local about = makePage("About")
local aboutTitle = label(about, "Sobre", 22, C.text, true)
aboutTitle.Size = UDim2.new(1, 0, 0, 32)
local aboutCard = section(about, UDim2.fromOffset(0, 58), UDim2.new(1, 0, 0, 150), "TONY COUNTRY PREMIUM", "Demonstração independente de interface")
local aboutText = label(aboutCard, "Esta versão contém apenas elementos visuais e interações demonstrativas. Não está conectada a sistemas de jogo, automação ou funcionalidades externas.", 10, C.muted)
aboutText.Position = UDim2.fromOffset(14, 62)
aboutText.Size = UDim2.new(1, -28, 0, 65)
aboutText.TextWrapped = true
aboutText.TextYAlignment = Enum.TextYAlignment.Top

local navItems = {
    {name = "Overview", icon = "⌂"},
    {name = "Appearance", icon = "◈"},
    {name = "About", icon = "ⓘ"},
}

local function setPage(name: string)
    activePage = name
    for pageName, page in pairs(pages) do page.Visible = pageName == name end
    for buttonName, button in pairs(navButtons) do
        local selected = buttonName == name
        tween(button, {
            BackgroundColor3 = selected and C.blueSoft or C.panel,
            TextColor3 = selected and C.text or C.muted,
        })
    end
end

for index, item in ipairs(navItems) do
    local button = Instance.new("TextButton")
    button.Name = item.name
    button.Size = UDim2.new(1, 0, 0, 38)
    button.BackgroundColor3 = C.panel
    button.Text = "   " .. item.icon .. "     " .. item.name
    button.TextColor3 = C.muted
    button.TextSize = 10
    button.Font = Enum.Font.GothamSemibold
    button.TextXAlignment = Enum.TextXAlignment.Left
    button.BorderSizePixel = 0
    button.LayoutOrder = index
    button.Parent = navHolder
    corner(button, 8)
    navButtons[item.name] = button
    button.MouseButton1Click:Connect(function() setPage(item.name) end)
    button.MouseEnter:Connect(function()
        if activePage ~= item.name then tween(button, {BackgroundColor3 = C.panel2}) end
    end)
    button.MouseLeave:Connect(function()
        if activePage ~= item.name then tween(button, {BackgroundColor3 = C.panel}) end
    end)
end

setPage("Overview")

-- Arrastar a janela pela barra superior.
local dragging = false
local dragStart: Vector2? = nil
local startPosition: UDim2? = nil

top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPosition = window.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement and dragStart and startPosition then
        local delta = input.Position - dragStart
        window.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end)

-- Entrada suave.
window.BackgroundTransparency = 1
window.Position = UDim2.fromScale(0.5, 0.53)
tween(window, {BackgroundTransparency = 0, Position = UDim2.fromScale(0.5, 0.5)}, 0.35)
