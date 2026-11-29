-- tony-country/core.lua | LuaU | Roblox | Solara | Windows 11
-- GUI: ScreenGui via Drawing (overlay nativo) seria mais furtivo,
-- mas DrawingLib não suporta clique — usando Instance para interação.
-- Evasion: nenhum serviço remoto, sem fingerprint de network.

-- ============================================================
-- GUARD
-- ============================================================
if getgenv().TC_LOADED then
    warn("[TC] já carregado — destruindo instância anterior")
    if getgenv().TC_DESTRUCT then getgenv().TC_DESTRUCT() end
end
getgenv().TC_LOADED = true

-- ============================================================
-- SERVICES
-- ============================================================
local Players        = game:GetService("Players")
local RunService     = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService   = game:GetService("TweenService")
local Stats          = game:GetService("Stats")

local lp            = Players.LocalPlayer
local cam           = workspace.CurrentCamera
local connections   = {}   -- { tag = RBXScriptConnection }
local function conn(tag, c) connections[tag] = c end

-- ============================================================
-- STATE
-- ============================================================
local cfg = {
    -- visual
    ui_theme       = Color3.fromRGB(10, 10, 10),
    ui_accent      = Color3.fromRGB(180, 20, 20),
    ui_text        = Color3.fromRGB(230, 230, 230),
    ui_sub         = Color3.fromRGB(120, 120, 120),
    -- esp
    esp_enabled    = false,
    esp_boxes      = true,
    esp_names      = true,
    esp_dist       = true,
    esp_health     = true,
    esp_skeleton   = false,
    esp_color      = Color3.fromRGB(220, 30, 30),
    esp_max_dist   = 500,
    teamcheck      = true,
    -- aimbot
    aim_enabled    = false,
    aim_fov        = 120,
    aim_smooth     = 0.18,
    aim_part       = "Head",
    aim_teamcheck  = true,
    -- camera
    cam_fov        = 70,
}

-- ============================================================
-- UTIL
-- ============================================================
local function lerp_v2(a, b, t)
    return Vector2.new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t)
end

local function w2s(pos)
    local ok, sp = pcall(cam.WorldToViewportPoint, cam, pos)
    if not ok then return nil end
    if not sp.Z or sp.Z <= 0 then return nil end
    return Vector2.new(sp.X, sp.Y)
end

local function get_root(char)
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function get_hum(char)
    return char and char:FindFirstChildOfClass("Humanoid")
end

-- ============================================================
-- ESP — Drawing layer (sobreposta, não-clicável, furtiva)
-- ============================================================
local esp_pool = {}   -- [player] = { box, name_lbl, dist_lbl, hp_bar, hp_bg, skeleton={} }

local function new_draw(type_, props)
    local d = Drawing.new(type_)
    for k,v in pairs(props) do d[k] = v end
    return d
end

local function esp_alloc(pl)
    local t = {
        box      = new_draw("Square",  { Visible=false, Thickness=1.5, Filled=false, Color=cfg.esp_color }),
        name_lbl = new_draw("Text",    { Visible=false, Size=13, Font=Drawing.Fonts.UI, Center=true, Outline=true, Color=cfg.ui_text }),
        dist_lbl = new_draw("Text",    { Visible=false, Size=11, Font=Drawing.Fonts.UI, Center=true, Outline=true, Color=cfg.ui_sub }),
        hp_bg    = new_draw("Square",  { Visible=false, Thickness=0, Filled=true, Color=Color3.fromRGB(20,20,20) }),
        hp_bar   = new_draw("Square",  { Visible=false, Thickness=0, Filled=true, Color=Color3.fromRGB(50,220,80) }),
        skeleton = {},
    }
    -- 15 linhas de skeleton (suficiente para R6+R15)
    for i=1,15 do
        t.skeleton[i] = new_draw("Line", { Visible=false, Thickness=1, Color=cfg.esp_color })
    end
    esp_pool[pl] = t
    return t
end

local function esp_hide(e)
    if not e then return end
    e.box.Visible      = false
    e.name_lbl.Visible = false
    e.dist_lbl.Visible = false
    e.hp_bg.Visible    = false
    e.hp_bar.Visible   = false
    for _, l in ipairs(e.skeleton) do l.Visible = false end
end

local function esp_free(pl)
    local e = esp_pool[pl]
    if not e then return end
    e.box:Remove(); e.name_lbl:Remove(); e.dist_lbl:Remove()
    e.hp_bg:Remove(); e.hp_bar:Remove()
    for _, l in ipairs(e.skeleton) do l:Remove() end
    esp_pool[pl] = nil
end

-- R6 skeleton pairs (joint name pairs → screen lines)
local R6_BONES = {
    {"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},
    {"Torso","Left Leg"},{"Torso","Right Leg"},
    {"Left Arm","Left Leg"},{"Right Arm","Right Leg"},
}

local function esp_skeleton_draw(char, e)
    local idx = 0
    for _, pair in ipairs(R6_BONES) do
        local a = char:FindFirstChild(pair[1])
        local b = char:FindFirstChild(pair[2])
        if a and b then
            idx += 1
            local sa = w2s(a.Position)
            local sb = w2s(b.Position)
            local line = e.skeleton[idx]
            if sa and sb and line then
                line.From    = sa
                line.To      = sb
                line.Color   = cfg.esp_color
                line.Visible = true
            elseif line then
                line.Visible = false
            end
        end
    end
    for i=idx+1,#e.skeleton do e.skeleton[i].Visible=false end
end

local desc_cache  = {}  -- [pl] = { parts={}, ts=0 }
local CACHE_TTL   = 2

local function update_esp()
    if not cfg.esp_enabled then
        for pl, e in pairs(esp_pool) do esp_hide(e) end
        return
    end

    local now     = tick()
    local vp      = cam.ViewportSize
    local lp_char = lp.Character
    local lp_root = get_root(lp_char)
    local lp_team = lp.Team

    for _, pl in ipairs(Players:GetPlayers()) do
        if pl == lp then goto continue end

        -- team check
        if cfg.teamcheck and pl.Team == lp_team and pl.Team ~= nil then
            if esp_pool[pl] then esp_hide(esp_pool[pl]) end
            goto continue
        end

        local char = pl.Character
        local root = get_root(char)
        local hum  = get_hum(char)

        if not char or not root or not hum or hum.Health <= 0 then
            if esp_pool[pl] then esp_hide(esp_pool[pl]) end
            goto continue
        end

        local root_pos = root.Position
        local dist     = lp_root and (root_pos - lp_root.Position).Magnitude or 0
        if dist > cfg.esp_max_dist then
            if esp_pool[pl] then esp_hide(esp_pool[pl]) end
            goto continue
        end

        -- bbox via desc_cache
        local dc = desc_cache[pl]
        if not dc or (now - dc.ts) > CACHE_TTL then
            local parts = {}
            if char then
                for _, v in ipairs(char:GetDescendants()) do
                    if v:IsA("BasePart") then parts[#parts+1] = v end
                end
            end
            dc = { parts=parts, ts=now }
            desc_cache[pl] = dc
        end

        local min_x, min_y, max_x, max_y = math.huge, math.huge, -math.huge, -math.huge
        for _, part in ipairs(dc.parts) do
            local sp = w2s(part.Position)
            if sp then
                local sz_sp = w2s(part.Position + Vector3.new(0, part.Size.Y/2, 0))
                local points = { sp }
                if sz_sp then points[2] = sz_sp end
                for _, p in ipairs(points) do
                    if p.X < min_x then min_x = p.X end
                    if p.Y < min_y then min_y = p.Y end
                    if p.X > max_x then max_x = p.X end
                    if p.Y > max_y then max_y = p.Y end
                end
            end
        end

        local on_screen = min_x < math.huge
        local e = esp_pool[pl] or esp_alloc(pl)

        if not on_screen then
            esp_hide(e)
            goto continue
        end

        local bx = min_x - 4
        local by = min_y - 4
        local bw = (max_x - min_x) + 8
        local bh = (max_y - min_y) + 8

        -- box
        if cfg.esp_boxes then
            e.box.Position  = Vector2.new(bx, by)
            e.box.Size      = Vector2.new(bw, bh)
            e.box.Color     = cfg.esp_color
            e.box.Visible   = true
        else
            e.box.Visible   = false
        end

        -- name
        if cfg.esp_names then
            e.name_lbl.Position = Vector2.new(bx + bw/2, by - 16)
            e.name_lbl.Text     = pl.DisplayName
            e.name_lbl.Visible  = true
        else
            e.name_lbl.Visible  = false
        end

        -- dist
        if cfg.esp_dist then
            e.dist_lbl.Position = Vector2.new(bx + bw/2, by + bh + 2)
            e.dist_lbl.Text     = string.format("%.0fm", dist)
            e.dist_lbl.Visible  = true
        else
            e.dist_lbl.Visible  = false
        end

        -- hp bar
        if cfg.esp_health then
            local hp_ratio  = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
            local bar_h     = bh * hp_ratio
            local bar_x     = bx - 7
            e.hp_bg.Position  = Vector2.new(bar_x, by)
            e.hp_bg.Size      = Vector2.new(4, bh)
            e.hp_bg.Visible   = true
            e.hp_bar.Position = Vector2.new(bar_x, by + bh - bar_h)
            e.hp_bar.Size     = Vector2.new(4, bar_h)
            e.hp_bar.Color    = Color3.fromRGB(50 + 170*(1-hp_ratio), 220*hp_ratio, 50)
            e.hp_bar.Visible  = true
        else
            e.hp_bg.Visible  = false
            e.hp_bar.Visible = false
        end

        -- skeleton
        if cfg.esp_skeleton then
            esp_skeleton_draw(char, e)
        else
            for _, l in ipairs(e.skeleton) do l.Visible=false end
        end

        ::continue::
    end
end

-- ============================================================
-- AIMBOT
-- ============================================================
-- FOV circle via Drawing (não usa Instance)
local fov_circle = Drawing.new("Circle")
fov_circle.Visible   = false
fov_circle.Filled    = false
fov_circle.Thickness = 1
fov_circle.Color     = Color3.fromRGB(220, 220, 220)
fov_circle.NumSides  = 64

local function update_fov_circle()
    local vp = cam.ViewportSize
    fov_circle.Position = Vector2.new(vp.X/2, vp.Y/2)
    fov_circle.Radius   = cfg.aim_fov
    fov_circle.Visible  = cfg.aim_enabled
end

local function get_aim_target()
    local vp      = cam.ViewportSize
    local center  = Vector2.new(vp.X/2, vp.Y/2)
    local lp_team = lp.Team
    local best_pl, best_sp = nil, nil
    local best_d  = math.huge

    for _, pl in ipairs(Players:GetPlayers()) do
        if pl == lp then continue end
        if cfg.aim_teamcheck and pl.Team == lp_team and pl.Team ~= nil then continue end
        local char = pl.Character
        local hum  = get_hum(char)
        if not hum or hum.Health <= 0 then continue end
        local part = char and char:FindFirstChild(cfg.aim_part)
        if not part then continue end
        local sp = w2s(part.Position)
        if not sp then continue end
        local d = (sp - center).Magnitude
        if d < cfg.aim_fov and d < best_d then
            best_d  = d
            best_pl = pl
            best_sp = sp
        end
    end
    return best_pl, best_sp
end

local aim_active = false

-- ============================================================
-- GUI BUILDER
-- ============================================================
local function make_instance(class, props, parent)
    local i = Instance.new(class)
    for k,v in pairs(props) do
        pcall(function() i[k] = v end)
    end
    if parent then i.Parent = parent end
    return i
end

local function tween(inst, goal, t, style, dir)
    local info = TweenInfo.new(t or 0.2,
        style or Enum.EasingStyle.Quad,
        dir   or Enum.EasingDirection.Out)
    local tw = TweenService:Create(inst, info, goal)
    tw:Play()
    return tw
end

-- ScreenGui
local sg = make_instance("ScreenGui", {
    Name            = "TonyCountryGUI",
    ResetOnSpawn    = false,
    ZIndexBehavior  = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset  = true,
}, lp:WaitForChild("PlayerGui"))

-- Main frame
local main = make_instance("Frame", {
    Name              = "Main",
    Size              = UDim2.new(0, 560, 0, 400),
    Position          = UDim2.new(0.5, -280, 0.5, -200),
    BackgroundColor3  = cfg.ui_theme,
    BackgroundTransparency = 0.08,
    BorderSizePixel   = 0,
    ClipsDescendants  = true,
}, sg)
make_instance("UICorner",   { CornerRadius = UDim.new(0,10) }, main)
make_instance("UIStroke",   { Color=Color3.fromRGB(40,40,40), Thickness=1 }, main)

-- ---- DRAG ----
do
    local dragging, drag_start, frame_start
    conn("drag_begin", main.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging    = true
            drag_start  = inp.Position
            frame_start = main.Position
        end
    end))
    conn("drag_change", UserInputService.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = inp.Position - drag_start
            main.Position = UDim2.new(
                frame_start.X.Scale,
                frame_start.X.Offset + delta.X,
                frame_start.Y.Scale,
                frame_start.Y.Offset + delta.Y
            )
        end
    end))
    conn("drag_end", UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end))
end

-- ---- HEADER ----
local header = make_instance("Frame", {
    Name             = "Header",
    Size             = UDim2.new(1,0,0,70),
    BackgroundColor3 = Color3.fromRGB(8,8,8),
    BorderSizePixel  = 0,
}, main)
make_instance("UIStroke", { Color=Color3.fromRGB(50,50,50), Thickness=1,
    ApplyStrokeMode=Enum.ApplyStrokeMode.Border }, header)

-- Avatar
local avatar_frame = make_instance("Frame", {
    Size             = UDim2.new(0,50,0,50),
    Position         = UDim2.new(0,12,0.5,-25),
    BackgroundColor3 = Color3.fromRGB(30,30,30),
    BorderSizePixel  = 0,
}, header)
make_instance("UICorner", { CornerRadius = UDim.new(1,0) }, avatar_frame)
make_instance("UIStroke", { Color=cfg.ui_accent, Thickness=1.5 }, avatar_frame)

local avatar_img = make_instance("ImageLabel", {
    Size                     = UDim2.new(1,0,1,0),
    BackgroundTransparency   = 1,
    Image                    = "",
}, avatar_frame)
make_instance("UICorner", { CornerRadius = UDim.new(1,0) }, avatar_img)

-- carrega thumbnail
local ok_thumb, uid = pcall(function() return lp.UserId end)
if ok_thumb then
    avatar_img.Image = "https://www.roblox.com/headshot-thumbnail/image?userId="..uid.."&width=100&height=100&format=png"
end

-- Título + user info
local title_lbl = make_instance("TextLabel", {
    Size               = UDim2.new(0,220,0,22),
    Position           = UDim2.new(0,72,0,10),
    BackgroundTransparency = 1,
    Text               = "TONY COUNTRY",
    TextColor3         = Color3.fromRGB(255,255,255),
    TextSize           = 16,
    Font               = Enum.Font.GothamBold,
    TextXAlignment     = Enum.TextXAlignment.Left,
}, header)

local display_lbl = make_instance("TextLabel", {
    Size               = UDim2.new(0,220,0,16),
    Position           = UDim2.new(0,72,0,34),
    BackgroundTransparency = 1,
    Text               = lp.DisplayName,
    TextColor3         = cfg.ui_text,
    TextSize           = 12,
    Font               = Enum.Font.Gotham,
    TextXAlignment     = Enum.TextXAlignment.Left,
}, header)

local user_lbl = make_instance("TextLabel", {
    Size               = UDim2.new(0,220,0,14),
    Position           = UDim2.new(0,72,0,50),
    BackgroundTransparency = 1,
    Text               = "@"..lp.Name,
    TextColor3         = cfg.ui_sub,
    TextSize           = 11,
    Font               = Enum.Font.Gotham,
    TextXAlignment     = Enum.TextXAlignment.Left,
}, header)

-- Ping + FPS no header (direita)
local fps_lbl = make_instance("TextLabel", {
    Size               = UDim2.new(0,100,0,14),
    Position           = UDim2.new(1,-115,0,8),
    BackgroundTransparency = 1,
    Text               = "FPS: --",
    TextColor3         = cfg.ui_sub,
    TextSize           = 11,
    Font               = Enum.Font.Gotham,
    TextXAlignment     = Enum.TextXAlignment.Right,
}, header)

local ping_lbl = make_instance("TextLabel", {
    Size               = UDim2.new(0,100,0,14),
    Position           = UDim2.new(1,-115,0,25),
    BackgroundTransparency = 1,
    Text               = "PING: --",
    TextColor3         = cfg.ui_sub,
    TextSize           = 11,
    Font               = Enum.Font.Gotham,
    TextXAlignment     = Enum.TextXAlignment.Right,
}, header)

-- ---- SIDEBAR ----
local TABS = { "Início", "Visual", "Aimbot", "Ferramentas", "Destruct" }
local sidebar = make_instance("Frame", {
    Name             = "Sidebar",
    Size             = UDim2.new(0,120,1,-70),
    Position         = UDim2.new(0,0,0,70),
    BackgroundColor3 = Color3.fromRGB(14,14,14),
    BorderSizePixel  = 0,
}, main)

local sidebar_list = make_instance("UIListLayout", {
    FillDirection       = Enum.FillDirection.Vertical,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding             = UDim.new(0,2),
    SortOrder           = Enum.SortOrder.LayoutOrder,
}, sidebar)
make_instance("UIPadding", { PaddingTop=UDim.new(0,8) }, sidebar)

-- ---- CONTENT AREA ----
local content_area = make_instance("Frame", {
    Name             = "ContentArea",
    Size             = UDim2.new(1,-120,1,-70),
    Position         = UDim2.new(0,120,0,70),
    BackgroundColor3 = Color3.fromRGB(12,12,12),
    BorderSizePixel  = 0,
    ClipsDescendants = true,
}, main)
make_instance("UIStroke", { Color=Color3.fromRGB(30,30,30), Thickness=1,
    ApplyStrokeMode=Enum.ApplyStrokeMode.Border }, content_area)

-- ---- TAB PAGES ----
local pages = {}

local function new_page(name)
    local p = make_instance("ScrollingFrame", {
        Name                       = name,
        Size                       = UDim2.new(1,0,1,0),
        Position                   = UDim2.new(0,0,0,0),
        BackgroundTransparency     = 1,
        BorderSizePixel            = 0,
        ScrollBarThickness         = 3,
        ScrollBarImageColor3       = cfg.ui_accent,
        CanvasSize                 = UDim2.new(0,0,0,0),
        AutomaticCanvasSize        = Enum.AutomaticSize.Y,
        Visible                    = false,
    }, content_area)
    make_instance("UIPadding", {
        PaddingTop=UDim.new(0,10), PaddingLeft=UDim.new(0,12),
        PaddingRight=UDim.new(0,12), PaddingBottom=UDim.new(0,10)
    }, p)
    make_instance("UIListLayout", {
        FillDirection=Enum.FillDirection.Vertical,
        HorizontalAlignment=Enum.HorizontalAlignment.Center,
        Padding=UDim.new(0,8), SortOrder=Enum.SortOrder.LayoutOrder
    }, p)
    return p
end

for _, t in ipairs(TABS) do
    pages[t] = new_page(t)
end

-- ---- WIDGET BUILDERS ----
local function section_label(parent, text)
    local f = make_instance("Frame", {
        Size=UDim2.new(1,0,0,20), BackgroundTransparency=1
    }, parent)
    make_instance("TextLabel", {
        Size=UDim2.new(1,0,1,0), BackgroundTransparency=1,
        Text=text, TextColor3=cfg.ui_accent,
        TextSize=11, Font=Enum.Font.GothamBold,
        TextXAlignment=Enum.TextXAlignment.Left
    }, f)
    return f
end

local function make_toggle(parent, label, default, callback)
    local row = make_instance("Frame", {
        Size=UDim2.new(1,0,0,32), BackgroundColor3=Color3.fromRGB(20,20,20),
        BorderSizePixel=0
    }, parent)
    make_instance("UICorner", { CornerRadius=UDim.new(0,6) }, row)

    make_instance("TextLabel", {
        Size=UDim2.new(1,-54,1,0), Position=UDim2.new(0,10,0,0),
        BackgroundTransparency=1, Text=label,
        TextColor3=cfg.ui_text, TextSize=12,
        Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left
    }, row)

    local track = make_instance("Frame", {
        Size=UDim2.new(0,38,0,20), Position=UDim2.new(1,-48,0.5,-10),
        BackgroundColor3=Color3.fromRGB(40,40,40), BorderSizePixel=0
    }, row)
    make_instance("UICorner", { CornerRadius=UDim.new(1,0) }, track)

    local knob = make_instance("Frame", {
        Size=UDim2.new(0,16,0,16), Position=UDim2.new(0,2,0.5,-8),
        BackgroundColor3=Color3.fromRGB(150,150,150), BorderSizePixel=0
    }, track)
    make_instance("UICorner", { CornerRadius=UDim.new(1,0) }, knob)

    local state = default or false
    local function refresh()
        tween(track, { BackgroundColor3=state and cfg.ui_accent or Color3.fromRGB(40,40,40) }, 0.15)
        tween(knob,  { Position=state and UDim2.new(1,-18,0.5,-8) or UDim2.new(0,2,0.5,-8), BackgroundColor3=state and Color3.new(1,1,1) or Color3.fromRGB(150,150,150) }, 0.15)
    end
    refresh()

    row.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            state = not state
            refresh()
            callback(state)
        end
    end)
    return row
end

local function make_slider(parent, label, min_, max_, default, fmt, callback)
    local row = make_instance("Frame", {
        Size=UDim2.new(1,0,0,46), BackgroundColor3=Color3.fromRGB(20,20,20),
        BorderSizePixel=0
    }, parent)
    make_instance("UICorner", { CornerRadius=UDim.new(0,6) }, row)

    make_instance("TextLabel", {
        Size=UDim2.new(1,-0,0,20), Position=UDim2.new(0,10,0,4),
        BackgroundTransparency=1, Text=label,
        TextColor3=cfg.ui_text, TextSize=12,
        Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left
    }, row)

    local val_lbl = make_instance("TextLabel", {
        Size=UDim2.new(0,60,0,20), Position=UDim2.new(1,-68,0,4),
        BackgroundTransparency=1,
        Text=string.format(fmt or "%d", default),
        TextColor3=cfg.ui_sub, TextSize=11,
        Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Right
    }, row)

    local track = make_instance("Frame", {
        Size=UDim2.new(1,-20,0,4), Position=UDim2.new(0,10,0,30),
        BackgroundColor3=Color3.fromRGB(40,40,40), BorderSizePixel=0
    }, row)
    make_instance("UICorner", { CornerRadius=UDim.new(1,0) }, track)

    local fill = make_instance("Frame", {
        Size=UDim2.new((default-min_)/(max_-min_),0,1,0),
        BackgroundColor3=cfg.ui_accent, BorderSizePixel=0
    }, track)
    make_instance("UICorner", { CornerRadius=UDim.new(1,0) }, fill)

    local knob = make_instance("Frame", {
        Size=UDim2.new(0,12,0,12), AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.new((default-min_)/(max_-min_),0,0.5,0),
        BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0
    }, track)
    make_instance("UICorner", { CornerRadius=UDim.new(1,0) }, knob)

    local dragging_sl = false
    knob.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging_sl=true end
    end)
    conn("sl_end_"..label, UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging_sl=false end
    end))
    conn("sl_move_"..label, UserInputService.InputChanged:Connect(function(i)
        if not dragging_sl then return end
        if i.UserInputType~=Enum.UserInputType.MouseMovement then return end
        local abs = track.AbsolutePosition
        local sz  = track.AbsoluteSize
        local t   = math.clamp((i.Position.X - abs.X)/sz.X, 0, 1)
        local v   = min_ + (max_-min_)*t
        v = math.floor(v*10+0.5)/10
        fill.Size            = UDim2.new(t,0,1,0)
        knob.Position        = UDim2.new(t,0,0.5,0)
        val_lbl.Text         = string.format(fmt or "%d", v)
        callback(v)
    end))
    return row
end

local function make_button(parent, label, color, callback)
    local btn = make_instance("TextButton", {
        Size=UDim2.new(1,0,0,34), BackgroundColor3=color or Color3.fromRGB(30,30,30),
        BorderSizePixel=0, Text=label,
        TextColor3=Color3.new(1,1,1), TextSize=13,
        Font=Enum.Font.GothamBold, AutoButtonColor=false
    }, parent)
    make_instance("UICorner", { CornerRadius=UDim.new(0,6) }, btn)

    btn.MouseEnter:Connect(function()
        tween(btn, { BackgroundTransparency=0.3 }, 0.1)
    end)
    btn.MouseLeave:Connect(function()
        tween(btn, { BackgroundTransparency=0 }, 0.1)
    end)
    btn.MouseButton1Click:Connect(callback)
    return btn
end

-- ============================================================
-- PAGE: INÍCIO
-- ============================================================
do
    local p = pages["Início"]
    section_label(p, "STATUS")

    -- info cards
    local function info_card(parent, key, val)
        local row = make_instance("Frame", {
            Size=UDim2.new(1,0,0,30), BackgroundColor3=Color3.fromRGB(20,20,20),
            BorderSizePixel=0
        }, parent)
        make_instance("UICorner", { CornerRadius=UDim.new(0,6) }, row)
        make_instance("TextLabel", {
            Size=UDim2.new(0.5,0,1,0), Position=UDim2.new(0,10,0,0),
            BackgroundTransparency=1, Text=key,
            TextColor3=cfg.ui_sub, TextSize=11, Font=Enum.Font.Gotham,
            TextXAlignment=Enum.TextXAlignment.Left
        }, row)
        local v_lbl = make_instance("TextLabel", {
            Size=UDim2.new(0.5,-10,1,0), Position=UDim2.new(0.5,0,0,0),
            BackgroundTransparency=1, Text=val,
            TextColor3=cfg.ui_text, TextSize=11, Font=Enum.Font.GothamBold,
            TextXAlignment=Enum.TextXAlignment.Right
        }, row)
        return v_lbl
    end

    info_card(p, "Executor", "Solara")
    info_card(p, "Versão GUI", "v6.0")
    local game_lbl = info_card(p, "Jogo", game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name or tostring(game.PlaceId))
    info_card(p, "Jogador", lp.Name)

    section_label(p, "QUICK TOGGLES")
    make_toggle(p, "ESP", cfg.esp_enabled, function(v) cfg.esp_enabled=v end)
    make_toggle(p, "Aimbot", cfg.aim_enabled, function(v) cfg.aim_enabled=v update_fov_circle() end)
    make_toggle(p, "Team Check", cfg.teamcheck, function(v) cfg.teamcheck=v cfg.aim_teamcheck=v end)
end

-- ============================================================
-- PAGE: VISUAL
-- ============================================================
do
    local p = pages["Visual"]
    section_label(p, "ESP")
    make_toggle(p, "Ativar ESP",        cfg.esp_enabled,  function(v) cfg.esp_enabled=v end)
    make_toggle(p, "Boxes",             cfg.esp_boxes,    function(v) cfg.esp_boxes=v end)
    make_toggle(p, "Nomes",             cfg.esp_names,    function(v) cfg.esp_names=v end)
    make_toggle(p, "Distância",         cfg.esp_dist,     function(v) cfg.esp_dist=v end)
    make_toggle(p, "Barra de HP",       cfg.esp_health,   function(v) cfg.esp_health=v end)
    make_toggle(p, "Skeleton",          cfg.esp_skeleton, function(v) cfg.esp_skeleton=v end)
    make_toggle(p, "Team Check (ESP)",  cfg.teamcheck,    function(v) cfg.teamcheck=v end)

    make_slider(p, "Distância Máxima", 50, 1000, cfg.esp_max_dist, "%d", function(v)
        cfg.esp_max_dist = v
    end)

    section_label(p, "CÂMERA")
    make_slider(p, "Campo de Visão", 30, 120, cfg.cam_fov, "%d°", function(v)
        cfg.cam_fov = v
        cam.FieldOfView = v
    end)

    section_label(p, "ILUMINAÇÃO")
    make_button(p, "Fullbright ON", Color3.fromRGB(25,25,25), function()
        local lighting = game:GetService("Lighting")
        lighting.Brightness   = 2
        lighting.ClockTime    = 14
        lighting.FogEnd       = 100000
        lighting.GlobalShadows = false
    end)
    make_button(p, "Fullbright OFF", Color3.fromRGB(25,25,25), function()
        local lighting = game:GetService("Lighting")
        lighting.Brightness   = 1
        lighting.ClockTime    = 14
        lighting.FogEnd       = 100000
        lighting.GlobalShadows = true
    end)
end

-- ============================================================
-- PAGE: AIMBOT
-- ============================================================
do
    local p = pages["Aimbot"]
    section_label(p, "AIMBOT")
    make_toggle(p, "Ativar Aimbot",    cfg.aim_enabled, function(v) cfg.aim_enabled=v update_fov_circle() end)
    make_toggle(p, "Team Check",       cfg.aim_teamcheck, function(v) cfg.aim_teamcheck=v end)

    make_slider(p, "FOV (px)",   20, 500, cfg.aim_fov, "%d", function(v)
        cfg.aim_fov = v
        update_fov_circle()
    end)
    make_slider(p, "Suavidade", 1, 100, math.floor(cfg.aim_smooth*100), "%d%%", function(v)
        cfg.aim_smooth = v/100
    end)

    section_label(p, "ALVO")
    -- Botões de parte
    local parts = { "Head", "HumanoidRootPart", "Torso" }
    for _, part in ipairs(parts) do
        make_button(p, "Alvo: "..part, Color3.fromRGB(25,25,25), function()
            cfg.aim_part = part
        end)
    end
end

-- ============================================================
-- PAGE: FERRAMENTAS
-- ============================================================
do
    local p = pages["Ferramentas"]
    section_label(p, "PERFORMANCE")

    local fps_card = make_instance("Frame", {
        Size=UDim2.new(1,0,0,52), BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0
    }, p)
    make_instance("UICorner", { CornerRadius=UDim.new(0,6) }, fps_card)
    make_instance("TextLabel", {
        Size=UDim2.new(1,0,0,22), Position=UDim2.new(0,10,0,4),
        BackgroundTransparency=1, Text="FPS em tempo real",
        TextColor3=cfg.ui_sub, TextSize=11, Font=Enum.Font.Gotham,
        TextXAlignment=Enum.TextXAlignment.Left
    }, fps_card)
    local fps_big = make_instance("TextLabel", {
        Size=UDim2.new(1,-10,0,26), Position=UDim2.new(0,10,0,22),
        BackgroundTransparency=1, Text="--",
        TextColor3=cfg.ui_text, TextSize=20, Font=Enum.Font.GothamBold,
        TextXAlignment=Enum.TextXAlignment.Left
    }, fps_card)

    local ping_card = make_instance("Frame", {
        Size=UDim2.new(1,0,0,52), BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0
    }, p)
    make_instance("UICorner", { CornerRadius=UDim.new(0,6) }, ping_card)
    make_instance("TextLabel", {
        Size=UDim2.new(1,0,0,22), Position=UDim2.new(0,10,0,4),
        BackgroundTransparency=1, Text="Ping (ms)",
        TextColor3=cfg.ui_sub, TextSize=11, Font=Enum.Font.Gotham,
        TextXAlignment=Enum.TextXAlignment.Left
    }, ping_card)
    local ping_big = make_instance("TextLabel", {
        Size=UDim2.new(1,-10,0,26), Position=UDim2.new(0,10,0,22),
        BackgroundTransparency=1, Text="--",
        TextColor3=cfg.ui_text, TextSize=20, Font=Enum.Font.GothamBold,
        TextXAlignment=Enum.TextXAlignment.Left
    }, ping_card)

    -- atualiza a cada 1s
    local last_fps_t = 0
    local fps_acc    = 0
    local fps_count  = 0
    conn("fps_update", RunService.RenderStepped:Connect(function(dt)
        fps_acc   += 1/dt
        fps_count += 1
        local now = tick()
        if now - last_fps_t >= 1 then
            local avg_fps = math.floor(fps_acc/fps_count)
            local ping_v  = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
            fps_big.Text  = avg_fps.." FPS"
            ping_big.Text = ping_v.." ms"
            fps_lbl.Text  = "FPS: "..avg_fps
            ping_lbl.Text = "PING: "..ping_v.."ms"

            fps_big.TextColor3  = avg_fps < 30 and Color3.fromRGB(220,60,60)
                                or avg_fps < 60 and Color3.fromRGB(220,180,50)
                                or Color3.fromRGB(50,220,80)
            ping_big.TextColor3 = ping_v > 150 and Color3.fromRGB(220,60,60)
                                 or ping_v > 80  and Color3.fromRGB(220,180,50)
                                 or Color3.fromRGB(50,220,80)
            fps_acc   = 0
            fps_count = 0
            last_fps_t = now
        end
    end))

    section_label(p, "MISC")
    make_toggle(p, "No Clip", false, function(v)
        if v then
            conn("noclip", RunService.Stepped:Connect(function()
                local char = lp.Character
                if char then
                    for _, p_ in ipairs(char:GetDescendants()) do
                        if p_:IsA("BasePart") then
                            p_.CanCollide = false
                        end
                    end
                end
            end))
        else
            if connections["noclip"] then
                connections["noclip"]:Disconnect()
                connections["noclip"] = nil
            end
        end
    end)
end

-- ============================================================
-- PAGE: DESTRUCT
-- ============================================================
do
    local p = pages["Destruct"]

    local spacer = make_instance("Frame", {
        Size=UDim2.new(1,0,0,80), BackgroundTransparency=1
    }, p)

    local warn_lbl = make_instance("TextLabel", {
        Size=UDim2.new(1,0,0,40), BackgroundTransparency=1,
        Text="Fechar a interface remove todos os\nefeitos visuais e conexões.",
        TextColor3=cfg.ui_sub, TextSize=11, Font=Enum.Font.Gotham,
        TextXAlignment=Enum.TextXAlignment.Center
    }, p)

    local destruct_btn = make_instance("TextButton", {
        Size=UDim2.new(1,0,0,48), BackgroundColor3=cfg.ui_accent,
        BackgroundTransparency=0.15, BorderSizePixel=0,
        Text="⬛  DESTRUCT", TextColor3=Color3.new(1,1,1),
        TextSize=15, Font=Enum.Font.GothamBold, AutoButtonColor=false
    }, p)
    make_instance("UICorner", { CornerRadius=UDim.new(0,8) }, destruct_btn)
    make_instance("UIStroke", { Color=cfg.ui_accent, Thickness=1 }, destruct_btn)

    -- pulso
    local pulse_up = true
    conn("pulse", RunService.Heartbeat:Connect(function(dt)
        local cur = destruct_btn.BackgroundTransparency
        if pulse_up then
            destruct_btn.BackgroundTransparency = math.min(cur + dt*0.4, 0.5)
            if destruct_btn.BackgroundTransparency >= 0.5 then pulse_up=false end
        else
            destruct_btn.BackgroundTransparency = math.max(cur - dt*0.4, 0.1)
            if destruct_btn.BackgroundTransparency <= 0.1 then pulse_up=true end
        end
    end))

    destruct_btn.MouseEnter:Connect(function()
        tween(destruct_btn, { BackgroundColor3=Color3.fromRGB(220,20,20), BackgroundTransparency=0 }, 0.15)
    end)
    destruct_btn.MouseLeave:Connect(function()
        tween(destruct_btn, { BackgroundColor3=cfg.ui_accent, BackgroundTransparency=0.15 }, 0.15)
    end)
    destruct_btn.MouseButton1Click:Connect(function()
        getgenv().TC_DESTRUCT()
    end)
end

-- ============================================================
-- TAB SWITCHING
-- ============================================================
local current_tab = nil
local tab_buttons = {}

local function switch_tab(name)
    if current_tab == name then return end
    if pages[current_tab] then
        pages[current_tab].Visible = false
    end
    pages[name].Visible = true
    current_tab = name
    for tab, btn in pairs(tab_buttons) do
        local active = tab == name
        tween(btn, {
            BackgroundColor3  = active and Color3.fromRGB(25,25,25) or Color3.fromRGB(14,14,14),
            BackgroundTransparency = active and 0 or 1
        }, 0.15)
        btn.TextColor3 = active and Color3.new(1,1,1) or cfg.ui_sub
    end
end

for i, name in ipairs(TABS) do
    local is_destruct = name == "Destruct"
    local btn = make_instance("TextButton", {
        LayoutOrder       = i,
        Size              = UDim2.new(1,-16,0,34),
        BackgroundColor3  = Color3.fromRGB(14,14,14),
        BackgroundTransparency = 1,
        BorderSizePixel   = 0,
        Text              = name,
        TextColor3        = is_destruct and cfg.ui_accent or cfg.ui_sub,
        TextSize          = 12,
        Font              = Enum.Font.GothamBold,
        AutoButtonColor   = false,
    }, sidebar)
    make_instance("UICorner", { CornerRadius=UDim.new(0,6) }, btn)

    btn.MouseEnter:Connect(function()
        if current_tab ~= name then
            tween(btn, { TextColor3=cfg.ui_text }, 0.1)
        end
    end)
    btn.MouseLeave:Connect(function()
        if current_tab ~= name then
            tween(btn, { TextColor3=is_destruct and cfg.ui_accent or cfg.ui_sub }, 0.1)
        end
    end)
    btn.MouseButton1Click:Connect(function() switch_tab(name) end)
    tab_buttons[name] = btn
end

switch_tab("Início")

-- ============================================================
-- MAIN LOOPS
-- ============================================================
conn("esp_loop", RunService.RenderStepped:Connect(function()
    -- aimbot
    if cfg.aim_enabled and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        local _, sp = get_aim_target()
        if sp then
            local vp     = cam.ViewportSize
            local center = Vector2.new(vp.X/2, vp.Y/2)
            local delta  = lerp_v2(center, sp, cfg.aim_smooth) - center
            -- mousemoverel disponível no Solara
            if mousemoverel then
                mousemoverel(delta.X, delta.Y)
            end
        end
    end
    update_esp()
    update_fov_circle()
end))

-- ============================================================
-- DESTRUCT
-- ============================================================
local function destruct()
    -- desconecta tudo
    for tag, c in pairs(connections) do
        if c then pcall(function() c:Disconnect() end) end
        connections[tag] = nil
    end
    -- limpa Drawing
    for _, e in pairs(esp_pool) do
        pcall(esp_free, _)
    end
    table.clear(esp_pool)
    table.clear(desc_cache)
    fov_circle:Remove()
    -- destroy GUI
    sg:Destroy()
    getgenv().TC_LOADED   = nil
    getgenv().TC_DESTRUCT = nil
end

getgenv().TC_DESTRUCT = destruct

-- ============================================================
-- ABERTURA ANIMADA
-- ============================================================
main.Size = UDim2.new(0,0,0,0)
main.Position = UDim2.new(0.5,0,0.5,0)
tween(main, { Size=UDim2.new(0,560,0,400), Position=UDim2.new(0.5,-280,0.5,-200) }, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
