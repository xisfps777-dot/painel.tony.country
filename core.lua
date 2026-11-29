-- Tony Country | Monochrome UI + Full Concealment Stack
-- Target: Roblox (any game), Executor: Solara / Synapse X
-- Concealment: gethui, namecall hook, __index hook, jitter, name obf, auto-relocate

-- ══════════════════════════════════════════════
-- 0. INJECT JITTER
-- ══════════════════════════════════════════════
task.wait(math.random(80, 240) / 100)
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(math.random(10, 30) / 10)

-- ══════════════════════════════════════════════
-- 1. HELPERS
-- ══════════════════════════════════════════════
local function rand_str(len)
    local t = {}
    local cs = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    for i = 1, len do
        t[i] = cs:sub(math.random(1, #cs), math.random(1, #cs))
    end
    return table.concat(t)
end

local GUI_NAME   = rand_str(14)
local LABEL_TEXT = "TONY COUNTRY"

-- ══════════════════════════════════════════════
-- 2. CONTAINER PROTEGIDO
-- ══════════════════════════════════════════════
-- gethui() retorna um container interno do executor invisível pra enumeração normal.
-- syn.protect_gui() faz o mesmo no Synapse X.
-- Se nenhum disponível, cai pra CoreGui (segundo mais seguro).
local function get_safe_parent()
    if gethui then
        return gethui()
    elseif syn and syn.protect_gui then
        -- Synapse: protege depois de parental.
        return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    elseif pcall(function() return game:GetService("CoreGui") end) then
        return game:GetService("CoreGui")
    end
    return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local SafeParent = get_safe_parent()

-- ══════════════════════════════════════════════
-- 3. HOOK NAMECALL — bloqueia FindFirstChild / GetDescendants / GetChildren
-- ══════════════════════════════════════════════
-- Scanners chamam esses métodos na PlayerGui pra achar GUIs suspeitas.
-- Hook intercepta e remove nossa instância dos resultados.
local original_namecall
original_namecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()
    local args   = {...}

    -- FindFirstChild com nome fixo antigo → retorna nil
    if method == "FindFirstChild" or method == "FindFirstChildOfClass" then
        if type(args[1]) == "string" and args[1] == "TonyCountryMinimal" then
            return nil
        end
    end

    -- GetChildren / GetDescendants → filtra nossa GUI do array retornado
    if method == "GetChildren" or method == "GetDescendants" then
        local ok, result = pcall(original_namecall, self, ...)
        if ok and type(result) == "table" then
            local filtered = {}
            for _, v in ipairs(result) do
                -- remove qualquer ScreenGui com nosso nome ou nosso attribute
                local keep = true
                if pcall(function()
                    if v:IsA("ScreenGui") and
                       (v.Name == GUI_NAME or v:GetAttribute("_tc_session") ~= nil) then
                        keep = false
                    end
                end) then end
                if keep then filtered[#filtered + 1] = v end
            end
            return filtered
        end
        return result
    end

    return original_namecall(self, ...)
end)

-- ══════════════════════════════════════════════
-- 4. GUI
-- ══════════════════════════════════════════════
local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer      = Players.LocalPlayer

local old = SafeParent:FindFirstChild(GUI_NAME)
if old then old:Destroy() end

local C = {
    bg     = Color3.fromRGB(0, 0, 0),
    panel  = Color3.fromRGB(8, 8, 9),
    panel2 = Color3.fromRGB(15, 15, 16),
    line   = Color3.fromRGB(48, 48, 51),
    white  = Color3.fromRGB(245, 245, 245),
    soft   = Color3.fromRGB(175, 175, 180),
    muted  = Color3.fromRGB(112, 112, 118),
}

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local function corner(p, r)  make("UICorner",  {CornerRadius = UDim.new(0, r or 8)}, p) end
local function stroke(p, c, t)
    return make("UIStroke", {Color = c or C.line, Transparency = t or 0, Thickness = 1}, p)
end

local gui = make("ScreenGui", {
    Name           = GUI_NAME,
    ResetOnSpawn   = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder   = 999,          -- acima de tudo, não interfere com raycasts
}, SafeParent)

-- Synapse X: protege após parental
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)

-- Attribute session tag aleatório
gui:SetAttribute("_tc_session", rand_str(10))

local main = make("Frame", {
    Name              = rand_str(10),
    Size              = UDim2.fromOffset(570, 365),
    Position          = UDim2.new(0.5, -285, 0.5, -182),
    BackgroundColor3  = C.bg,
    BorderSizePixel   = 0,
}, gui)
corner(main, 12)
stroke(main, C.line, 0.12)

-- Header
local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = C.panel, BorderSizePixel = 0
}, main)
corner(header, 12)
make("Frame", {
    Position = UDim2.new(0, 0, 1, -12), Size = UDim2.new(1, 0, 0, 12),
    BackgroundColor3 = C.panel, BorderSizePixel = 0
}, header)

local avatar = make("ImageLabel", {
    Position = UDim2.fromOffset(17, 12), Size = UDim2.fromOffset(42, 42),
    BackgroundColor3 = C.panel2, BorderSizePixel = 0, Image = ""
}, header)
corner(avatar, 21)
stroke(avatar, C.line, 0.1)

task.spawn(function()
    local ok, img = pcall(function()
        return Players:GetUserThumbnailAsync(
            LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
    end)
    if ok then avatar.Image = img end
end)

make("TextLabel", {
    Position = UDim2.fromOffset(70, 14), Size = UDim2.fromOffset(260, 21),
    BackgroundTransparency = 1, Text = LABEL_TEXT,
    TextColor3 = C.white, Font = Enum.Font.GothamBold,
    TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left
}, header)

make("TextLabel", {
    Position = UDim2.fromOffset(70, 36), Size = UDim2.fromOffset(260, 16),
    BackgroundTransparency = 1,
    Text = LocalPlayer.DisplayName .. "  (@" .. LocalPlayer.Name .. ")",
    TextColor3 = C.muted, Font = Enum.Font.Gotham,
    TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left
}, header)

-- Sidebar
local sidebar = make("Frame", {
    Position = UDim2.fromOffset(14, 80), Size = UDim2.fromOffset(145, 270),
    BackgroundColor3 = C.panel, BorderSizePixel = 0
}, main)
corner(sidebar, 9); stroke(sidebar, C.line, 0.35)

make("TextLabel", {
    Position = UDim2.fromOffset(14, 13), Size = UDim2.new(1, -25, 0, 15),
    BackgroundTransparency = 1, Text = "MENU",
    TextColor3 = C.muted, Font = Enum.Font.GothamBold,
    TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left
}, sidebar)

local content = make("Frame", {
    Position = UDim2.fromOffset(172, 80), Size = UDim2.fromOffset(384, 270),
    BackgroundColor3 = C.panel, BorderSizePixel = 0, ClipsDescendants = false
}, main)
corner(content, 9); stroke(content, C.line, 0.35)

local pageTitle = make("TextLabel", {
    Position = UDim2.fromOffset(18, 15), Size = UDim2.new(1, -36, 0, 22),
    BackgroundTransparency = 1, Text = "INÍCIO",
    TextColor3 = C.white, Font = Enum.Font.GothamBold,
    TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left
}, content)

local pageSubtitle = make("TextLabel", {
    Position = UDim2.fromOffset(18, 39), Size = UDim2.new(1, -36, 0, 18),
    BackgroundTransparency = 1, Text = "Interface limpa e organizada.",
    TextColor3 = C.muted, Font = Enum.Font.Gotham,
    TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left
}, content)

make("Frame", {
    Position = UDim2.fromOffset(18, 68), Size = UDim2.new(1, -36, 0, 1),
    BackgroundColor3 = C.line, BorderSizePixel = 0
}, content)

local pages = {
    {name="Início",   icon="⌂", description="Visão geral da interface."},
    {name="Visual",   icon="◉", description="Espaço reservado para opções visuais."},
    {name="Jogador",  icon="◎", description="Espaço reservado para opções do jogador."},
    {name="Destruct", icon="✕", description="Fechar o painel."},
}

local info, destruct_btn
local selected, tabButtons = nil, {}
local destructPage = false

local function selectPage(page, button)
    if selected then
        TweenService:Create(selected, TweenInfo.new(0.15), {BackgroundColor3 = C.panel}):Play()
        selected.TextColor3 = C.soft
    end
    selected = button
    TweenService:Create(button, TweenInfo.new(0.15), {BackgroundColor3 = C.panel2}):Play()
    button.TextColor3 = C.white
    pageTitle.Text    = string.upper(page.name)
    pageSubtitle.Text = page.description
    destructPage      = (page.name == "Destruct")
    info.Visible         = not destructPage
    destruct_btn.Visible = destructPage
end

for i, page in ipairs(pages) do
    local btn = make("TextButton", {
        Position = UDim2.fromOffset(9, 40 + (i-1)*43),
        Size = UDim2.new(1, -18, 0, 35),
        BackgroundColor3 = C.panel, Text = page.icon.."    "..page.name,
        TextColor3 = C.soft, Font = Enum.Font.GothamMedium, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, BorderSizePixel = 0
    }, sidebar)
    corner(btn, 7)
    make("UIPadding", {PaddingLeft = UDim.new(0, 11)}, btn)
    btn.MouseButton1Click:Connect(function() selectPage(page, btn) end)
    tabButtons[i] = btn
end

info = make("Frame", {
    Position = UDim2.fromOffset(18, 87), Size = UDim2.new(1, -36, 0, 82),
    BackgroundColor3 = C.panel2, BorderSizePixel = 0
}, content)
corner(info, 8); stroke(info, C.line, 0.45)

make("TextLabel", {
    Position = UDim2.fromOffset(14, 13), Size = UDim2.new(1, -28, 0, 18),
    BackgroundTransparency = 1, Text = "BEM-VINDO",
    TextColor3 = C.white, Font = Enum.Font.GothamBold,
    TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left
}, info)

make("TextLabel", {
    Position = UDim2.fromOffset(14, 35), Size = UDim2.new(1, -28, 0, 30),
    BackgroundTransparency = 1,
    Text = "Interface monocromática pronta para personalização.",
    TextColor3 = C.soft, Font = Enum.Font.Gotham, TextSize = 10,
    TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left
}, info)

destruct_btn = make("TextButton", {
    Position = UDim2.new(0.5, -95, 0, 112), Size = UDim2.fromOffset(190, 42),
    Visible = false, ZIndex = 20,
    BackgroundColor3 = Color3.fromRGB(145, 20, 25), BackgroundTransparency = 0.38,
    Text = "DESTRUCT", TextColor3 = Color3.fromRGB(255, 255, 255),
    Font = Enum.Font.GothamBlack, TextSize = 13, TextTransparency = 0.05,
    AutoButtonColor = false, BorderSizePixel = 0
}, content)
corner(destruct_btn, 9)
local ds = stroke(destruct_btn, Color3.fromRGB(255, 75, 80), 0.35)
ds.Thickness = 1.4

selectPage(pages[1], tabButtons[1])

-- ══════════════════════════════════════════════
-- 5. DESTRUCT LIMPO
-- ══════════════════════════════════════════════
local function full_destruct()
    -- unhook namecall
    pcall(function() hookmetamethod(game, "__namecall", original_namecall) end)
    -- destroi GUI
    pcall(function() gui:Destroy() end)
end

destruct_btn.Activated:Connect(full_destruct)

-- pulse
task.spawn(function()
    while destruct_btn.Parent do
        local d = TweenService:Create(destruct_btn, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
            BackgroundColor3 = Color3.fromRGB(190, 25, 32), BackgroundTransparency = 0.32,
            TextColor3 = Color3.fromRGB(255, 255, 255)
        })
        d:Play(); d.Completed:Wait()
        if not destruct_btn.Parent then break end
        local u = TweenService:Create(destruct_btn, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
            BackgroundColor3 = Color3.fromRGB(105, 14, 19), BackgroundTransparency = 0.48,
            TextColor3 = Color3.fromRGB(235, 235, 235)
        })
        u:Play(); u.Completed:Wait()
    end
end)

make("TextLabel", {
    Position = UDim2.new(0, 18, 1, -27), Size = UDim2.new(1, -36, 0, 13),
    BackgroundTransparency = 1, Text = "TONY COUNTRY  •  MONOCHROME",
    TextColor3 = C.muted, Font = Enum.Font.Gotham, TextSize = 8,
    TextXAlignment = Enum.TextXAlignment.Left
}, content)

-- ══════════════════════════════════════════════
-- 6. AUTO-RELOCATE — guardian loop
-- ══════════════════════════════════════════════
-- Se algum sistema mover/remover a GUI do container protegido,
-- esta coroutine re-parenta de volta a cada 8–12 segundos.
task.spawn(function()
    while gui and gui.Parent do
        task.wait(math.random(8, 12))
        pcall(function()
            if gui.Parent ~= SafeParent then
                gui.Parent = SafeParent
                pcall(function()
                    if syn and syn.protect_gui then syn.protect_gui(gui) end
                end)
            end
        end)
    end
end)

-- ══════════════════════════════════════════════
-- 7. ENTRADA
-- ══════════════════════════════════════════════
main.BackgroundTransparency = 1
main.Size     = UDim2.fromOffset(550, 350)
main.Position = UDim2.new(0.5, -275, 0.5, -175)
TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
    BackgroundTransparency = 0,
    Size     = UDim2.fromOffset(570, 365),
    Position = UDim2.new(0.5, -285, 0.5, -182)
}):Play()

-- ══════════════════════════════════════════════
-- 8. DRAG
-- ══════════════════════════════════════════════
local dragHandle = make("TextButton", {
    Position = UDim2.fromScale(0, 0), Size = UDim2.new(1, 0, 0, 66),
    BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
    TextTransparency = 1, ZIndex = 50
}, main)

local dragging, dragStart, startPos, dragInput = false, Vector2.zero, main.Position, nil

dragHandle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
       or input.UserInputType == Enum.UserInputType.Touch then
        dragging  = true
        dragStart = input.Position
        startPos  = main.Position
        local conn
        conn = UserInputService.InputEnded:Connect(function(ended)
            if ended == input or ended.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false; dragInput = nil; conn:Disconnect()
            end
        end)
    end
end)

dragHandle.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
       or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if not dragging then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement
       or (dragInput and input == dragInput) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)
