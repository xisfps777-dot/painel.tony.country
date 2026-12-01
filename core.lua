-- tony-country/core.lua | LuaU | Roblox | Solara | Windows 11 | v8.7
-- v8.3: chams_maintain detecta morte universal + re-apply no respawn + loop 0.15s
-- v8.6: Inventory Viewer — aba Inventário (itens, ícone, equipado, quantidade, expandir/recolher, ordem por distância)
-- v8.7: Radar Player (aba Radar) + toggles duplicados agora sincronizam entre abas
-- evasion: identity scramble, hook de namecheck, gui sob radar do anticheat

-- ── GUARD ────────────────────────────────────────────────────
if getgenv().TC_LOADED then
    if getgenv().TC_DESTRUCT then getgenv().TC_DESTRUCT() end
end
getgenv().TC_LOADED = true
pcall(function() if cleardrawcache then cleardrawcache() end end)

-- ── EVASION ──────────────────────────────────────────────────
local function rand_str(n)
    local t = {}
    local chars = "abcdefghijklmnopqrstuvwxyz"
    for i=1,n do
        local idx = math.random(1, #chars)
        t[i] = chars:sub(idx,idx)
    end
    return table.concat(t)
end
local GUI_NAME  = "RobloxGui_"..rand_str(6)
local CONN_TAG  = rand_str(4)

local _rawget = rawget
local _pairs  = pairs

task.defer(function() end)

-- ── SERVICES ─────────────────────────────────────────────────
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Stats            = game:GetService("Stats")
local lp               = Players.LocalPlayer
local cam              = workspace.CurrentCamera
local connections      = {}
local function conn(tag, c) connections[tag..CONN_TAG] = c end

-- ── CLEANUP ──────────────────────────────────────────────────
local drawings, guis, cleanups = {}, {}, {}
local function destruct()
    for _, f in ipairs(cleanups) do pcall(f) end
    for _, c in pairs(connections) do
        if c then pcall(function() c:Disconnect() end) end
    end
    table.clear(connections)
    for _, d in ipairs(drawings) do pcall(function() d:Remove() end) end
    table.clear(drawings)
    for _, g in ipairs(guis) do pcall(function() g:Destroy() end) end
    table.clear(guis)
    getgenv().TC_LOADED   = nil
    getgenv().TC_DESTRUCT = nil
end
getgenv().TC_DESTRUCT = destruct

-- ── CFG ──────────────────────────────────────────────────────
local cfg = {
    ui_theme      = Color3.fromRGB(10,10,10),
    ui_accent     = Color3.fromRGB(180,20,20),
    ui_text       = Color3.fromRGB(230,230,230),
    ui_sub        = Color3.fromRGB(120,120,120),
    esp_enabled   = false,
    esp_boxes     = false,
    esp_names     = false,
    esp_dist      = false,
    esp_health    = false,
    esp_color     = Color3.fromRGB(220,30,30),
    esp_max_dist  = 500,
    teamcheck     = false,
    aim_enabled   = false,
    aim_fov       = 120,
    aim_smooth    = 0.85,   -- v7.9: default mais agressivo (era 0.18)
    aim_predict   = true,   -- v7.9: compensação de velocidade do alvo
    aim_accel     = 0.6,    -- v7.9: expoente da curva (0.3=snap puro, 0.9=linear)
    aim_part      = "Head",
    aim_teamcheck = false,
    aim_key       = Enum.UserInputType.MouseButton2,  -- v8.0: botão configurável
    aim_is_key    = false,
    cam_fov       = 70,
    -- v8.2: Chams
    chams_enabled      = false,
    chams_fill         = Color3.fromRGB(220,30,30),
    chams_outline      = Color3.fromRGB(255,255,255),
    chams_ally         = Color3.fromRGB(60,200,90),
    chams_fill_t       = 0.5,
    chams_outline_t    = 0,
    chams_rainbow      = false,
    chams_rb_speed     = 0.25,   -- ciclos por segundo
    chams_team_check   = false,
    chams_enemies_only = false,
    -- v8.7: Radar
    radar_enabled    = false,
    radar_size       = 180,                          -- px
    radar_zoom       = 1.0,                          -- multiplicador (2 = metade do alcance)
    radar_range      = 200,                          -- studs na borda com zoom 1x
    radar_circular   = true,                         -- false = quadrado
    radar_bg         = Color3.fromRGB(10,10,10),
    radar_bg_op      = 0.6,                          -- opacidade do fundo (0-1)
    radar_bg_clear   = false,                        -- fundo totalmente transparente
    radar_dot_op     = 1.0,                          -- opacidade dos pontos/textos
    radar_enemy      = Color3.fromRGB(220,30,30),
    radar_ally       = Color3.fromRGB(60,200,90),
    radar_self       = Color3.fromRGB(255,255,255),
    radar_rotate     = true,                         -- gira com a câmera (frente = topo)
    radar_names      = true,
    radar_dist       = true,
    radar_height     = true,
    radar_height_thr = 6,                            -- studs de diferença p/ mostrar ▲▼
    radar_dir        = true,
    radar_show_allies= true,
    radar_clamp      = true,                         -- fora do alcance: fixa na borda
    -- v8.3+: teclas de toggle do painel
    toggle_keys = { Enum.KeyCode.RightShift },  -- lista de teclas ativas
    -- v8.8: teclas de toggle do aimbot (liga/desliga sem abrir o painel)
    aim_toggle_keys = { Enum.KeyCode.F },
}

-- ── TEMA ─────────────────────────────────────────────────────
local THEME_FILE = "tc_theme.txt"
pcall(function()
    if isfile and readfile and isfile(THEME_FILE) then
        local r, g, b = readfile(THEME_FILE):match("(%d+),(%d+),(%d+)")
        if r then
            cfg.ui_accent = Color3.fromRGB(
                math.clamp(tonumber(r), 0, 255),
                math.clamp(tonumber(g), 0, 255),
                math.clamp(tonumber(b), 0, 255))
        end
    end
end)

local themed, theme_fns = {}, {}
local function reg(inst, prop)
    themed[#themed+1] = {inst, prop}
    return inst
end
local function apply_accent(c)
    cfg.ui_accent = c
    for _, t in ipairs(themed) do
        if t[1] and t[1].Parent then pcall(function() t[1][t[2]] = c end) end
    end
    for _, f in ipairs(theme_fns) do pcall(f) end
end
local save_tok = 0
local function save_theme()
    save_tok += 1
    local my = save_tok
    task.delay(0.5, function()
        if my ~= save_tok then return end
        local c = cfg.ui_accent
        pcall(function()
            if writefile then
                writefile(THEME_FILE, string.format("%d,%d,%d",
                    math.floor(c.R*255+0.5), math.floor(c.G*255+0.5), math.floor(c.B*255+0.5)))
            end
        end)
    end)
end

-- ── ESP UNIVERSAL ─────────────────────────────────────────────
-- cobertura máxima com fallback em cascata para qualquer jogo roblox

local esp_pool = {}

local function w2s(pos)
    local ok, sp = pcall(cam.WorldToViewportPoint, cam, pos)
    if not ok or not sp or sp.Z <= 0 then return nil end
    return Vector2.new(sp.X, sp.Y)
end
local function get_root(char) return char and char:FindFirstChild("HumanoidRootPart") end
local function get_hum(char)  return char and char:FindFirstChildOfClass("Humanoid") end

local function new_draw(t, props)
    local d = Drawing.new(t)
    drawings[#drawings+1] = d
    for k,v in pairs(props) do d[k] = v end
    return d
end

-- ── BOUNDING BOX UNIVERSAL ────────────────────────────────────
-- tenta 3 métodos em cascata; sempre retorna top_world, bot_world, anchor_world
local function get_char_bounds(char)
    -- método 1: GetBoundingBox() — funciona em qualquer char com BaseParts
    local ok, cf, sz = pcall(function() return char:GetBoundingBox() end)
    if ok and cf and sz and sz.Magnitude > 0.1 then
        local half = sz.Y / 2
        return cf.Position + Vector3.new(0, half, 0),
               cf.Position - Vector3.new(0, half, 0),
               cf.Position
    end

    -- método 2: HumanoidRootPart com offset estimado por Humanoid
    local root = get_root(char)
    local hum  = get_hum(char)
    if root then
        local hip = hum and hum.HipHeight or 0
        local top_off = hip + 2.5
        local bot_off = -(hip + 0.1)
        return root.Position + Vector3.new(0, top_off, 0),
               root.Position + Vector3.new(0, bot_off, 0),
               root.Position
    end

    -- método 3: varrer todas as BaseParts e calcular AABB manual
    local min_y, max_y = math.huge, -math.huge
    local sum, cnt = Vector3.zero, 0
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            local py = p.Position.Y
            local hs = p.Size.Y / 2
            if py + hs > max_y then max_y = py + hs end
            if py - hs < min_y then min_y = py - hs end
            sum = sum + p.Position; cnt += 1
        end
    end
    if cnt > 0 then
        local cen = sum / cnt
        return Vector3.new(cen.X, max_y, cen.Z),
               Vector3.new(cen.X, min_y, cen.Z),
               cen
    end

    return nil, nil, nil
end

-- ── HEALTH UNIVERSAL ──────────────────────────────────────────
-- retorna ratio 0-1; nil = desconhecido (mostra barra cinza)
-- nomes comuns de atributo de HP em jogos customizados
local HP_ATTR_NAMES  = {"Health","HP","Vida","hp","vida","health","hp_atual","currenthp","Hp"}
local HP_VALUE_NAMES = {"Health","HP","Vida","hp","vida","health","CurrentHealth","MaxHealth",
                        "Hp","HpValue","HealthValue","hp_value","hp_atual"}

local hp_cache = {}   -- [pl] = { ratio, method }

local function resolve_hp(pl, char, hum)
    -- método 1: Humanoid padrão (cobre a maioria dos jogos)
    if hum and hum.MaxHealth and hum.MaxHealth > 0 then
        local r = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
        hp_cache[pl] = {r=r, m=1}
        return r
    end

    -- método 2: Attribute no char (jogos modernos usam :SetAttribute)
    for _, name in ipairs(HP_ATTR_NAMES) do
        local cur = pcall(function() return char:GetAttribute(name) end) and char:GetAttribute(name)
        if type(cur) == "number" and cur >= 0 then
            local max_v = 100
            for _, mn in ipairs({"MaxHealth","MaxHP","MaxHp","max_hp","maxhealth","MaxVida"}) do
                local mv = pcall(function() return char:GetAttribute(mn) end) and char:GetAttribute(mn)
                if type(mv) == "number" and mv > 0 then max_v = mv; break end
            end
            local r = math.clamp(cur / max_v, 0, 1)
            hp_cache[pl] = {r=r, m=2}
            return r
        end
    end

    -- método 3: varrer descendentes por IntValue/NumberValue com nome conhecido
    for _, name in ipairs(HP_VALUE_NAMES) do
        local v = char:FindFirstChild(name, true)   -- recursive
        if v and (v:IsA("IntValue") or v:IsA("NumberValue")) then
            local cur = v.Value
            local max_v = 100
            local par = v.Parent
            if par then
                for _, mn in ipairs({"MaxHealth","MaxHP","MaxHp","max_hp"}) do
                    local mv = par:FindFirstChild(mn)
                    if mv and (mv:IsA("IntValue") or mv:IsA("NumberValue")) and mv.Value > 0 then
                        max_v = mv.Value; break
                    end
                end
            end
            local r = math.clamp(cur / max_v, 0, 1)
            hp_cache[pl] = {r=r, m=3}
            return r
        end
    end

    -- método 4: Arsenal-style DamageScr com SpawnedTick reset
    local dmg_scr = char:FindFirstChild("DamageScr")
    local dmg_val = dmg_scr and dmg_scr:FindFirstChild("Damage")
    if dmg_val and (dmg_val:IsA("IntValue") or dmg_val:IsA("NumberValue")) then
        local st = char:GetAttribute("SpawnedTick") or 0
        local cache = hp_cache[pl]
        if not cache or cache.spawn_tick ~= st then
            hp_cache[pl] = {spawn_tick=st, m=4}
            dmg_val.Value = 0
        end
        local r = math.clamp(1 - dmg_val.Value / 100, 0, 1)
        hp_cache[pl].r = r
        return r
    end

    -- nenhum método funcionou — retorna nil (barra cinza)
    hp_cache[pl] = {r=nil, m=0}
    return nil
end

-- ── CHAR ALIVE CHECK UNIVERSAL ───────────────────────────────
-- verifica se o personagem está vivo sem depender só de Humanoid
local function char_is_alive(char, hum)
    if not char then return false end
    if hum then
        return hum.Health > 0
    end
    for _, p in ipairs(char:GetChildren()) do
        if p:IsA("BasePart") then return true end
    end
    return false
end

-- ── AIMBOT: anchor point universal ───────────────────────────
local AIM_FALLBACK_PARTS = {
    "Head","HumanoidRootPart","Torso","UpperTorso","LowerTorso",
    "Neck","Spine","Chest","hrp","root","body"
}
local function get_aim_pos(char, prefer)
    if not char then return nil end
    local p = char:FindFirstChild(prefer)
    if p and p:IsA("BasePart") then return p.Position end
    for _, name in ipairs(AIM_FALLBACK_PARTS) do
        local fp = char:FindFirstChild(name)
        if fp and fp:IsA("BasePart") then return fp.Position end
    end
    local sum, cnt = Vector3.zero, 0
    for _, bp in ipairs(char:GetDescendants()) do
        if bp:IsA("BasePart") then sum = sum + bp.Position; cnt += 1 end
    end
    if cnt > 0 then return sum / cnt end
    return nil
end

-- ── ESP POOL ─────────────────────────────────────────────────
local function esp_alloc(pl)
    local e = {
        box      = new_draw("Square", {Visible=false,Thickness=1.5,Filled=false,Color=cfg.esp_color}),
        name_lbl = new_draw("Text",   {Visible=false,Size=13,Font=Drawing.Fonts.UI,Center=true,Outline=true,Color=cfg.ui_text}),
        dist_lbl = new_draw("Text",   {Visible=false,Size=11,Font=Drawing.Fonts.UI,Center=true,Outline=true,Color=cfg.ui_sub}),
        hp_bg    = new_draw("Square", {Visible=false,Thickness=0,Filled=true,Color=Color3.fromRGB(20,20,20)}),
        hp_bar   = new_draw("Square", {Visible=false,Thickness=0,Filled=true,Color=Color3.fromRGB(50,220,80)}),
    }
    esp_pool[pl] = e
    return e
end

local function esp_hide(e)
    if not e then return end
    e.box.Visible=false; e.name_lbl.Visible=false; e.dist_lbl.Visible=false
    e.hp_bg.Visible=false; e.hp_bar.Visible=false
end

local function esp_free(pl)
    local e = esp_pool[pl]; if not e then return end
    e.box:Remove(); e.name_lbl:Remove(); e.dist_lbl:Remove()
    e.hp_bg:Remove(); e.hp_bar:Remove()
    esp_pool[pl] = nil
    hp_cache[pl] = nil
end

conn("esp_leave", Players.PlayerRemoving:Connect(function(pl)
    esp_free(pl)
end))

-- ── UPDATE ESP ───────────────────────────────────────────────
local function update_esp()
    if not cfg.esp_enabled then
        for _, e in pairs(esp_pool) do esp_hide(e) end
        return
    end
    local lp_char = lp.Character
    local lp_root = get_root(lp_char)
    local lp_team = lp.Team

    for _, pl in ipairs(Players:GetPlayers()) do
        if pl == lp then continue end
        if cfg.teamcheck and pl.Team == lp_team and pl.Team ~= nil then
            if esp_pool[pl] then esp_hide(esp_pool[pl]) end
            continue
        end

        local char = pl.Character
        if not char then
            if esp_pool[pl] then esp_hide(esp_pool[pl]) end
            continue
        end

        local hum = get_hum(char)

        if not char_is_alive(char, hum) then
            if esp_pool[pl] then esp_hide(esp_pool[pl]) end
            hp_cache[pl] = nil
            continue
        end

        local anchor_pos
        do
            local root = get_root(char)
            if root then
                anchor_pos = root.Position
            else
                local sum, cnt = Vector3.zero, 0
                for _, bp in ipairs(char:GetDescendants()) do
                    if bp:IsA("BasePart") then sum = sum + bp.Position; cnt += 1 end
                end
                anchor_pos = cnt > 0 and (sum / cnt) or nil
            end
        end

        if not anchor_pos then
            if esp_pool[pl] then esp_hide(esp_pool[pl]) end
            continue
        end

        local dist = lp_root and (anchor_pos - lp_root.Position).Magnitude or 0
        if dist > cfg.esp_max_dist then
            if esp_pool[pl] then esp_hide(esp_pool[pl]) end
            continue
        end

        local top_w, bot_w = get_char_bounds(char)
        if not top_w or not bot_w then
            if esp_pool[pl] then esp_hide(esp_pool[pl]) end
            continue
        end

        local tsp = w2s(top_w)
        local bsp = w2s(bot_w)
        local e   = esp_pool[pl] or esp_alloc(pl)
        if not tsp or not bsp then esp_hide(e); continue end

        local bh = math.abs(bsp.Y - tsp.Y)
        if bh < 2 then esp_hide(e); continue end
        local bw = bh * 0.55
        local bx = (tsp.X + bsp.X) / 2 - bw / 2
        local by = math.min(tsp.Y, bsp.Y)

        if cfg.esp_boxes then
            e.box.Position = Vector2.new(bx, by)
            e.box.Size     = Vector2.new(bw, bh)
            e.box.Color    = cfg.esp_color
            e.box.Visible  = true
        else e.box.Visible = false end

        if cfg.esp_names then
            e.name_lbl.Position = Vector2.new(bx + bw/2, by - 16)
            e.name_lbl.Text     = pl.DisplayName
            e.name_lbl.Visible  = true
        else e.name_lbl.Visible = false end

        if cfg.esp_dist then
            e.dist_lbl.Position = Vector2.new(bx + bw/2, by + bh + 2)
            e.dist_lbl.Text     = string.format("%.0fm", dist)
            e.dist_lbl.Visible  = true
        else e.dist_lbl.Visible = false end

        if cfg.esp_health then
            local r   = resolve_hp(pl, char, hum)
            local bx_ = bx - 7

            e.hp_bg.Position = Vector2.new(bx_, by)
            e.hp_bg.Size     = Vector2.new(4, bh)
            e.hp_bg.Visible  = true

            if r ~= nil then
                local bh_ = math.max(bh * r, 1)
                e.hp_bar.Position = Vector2.new(bx_, by + bh - bh_)
                e.hp_bar.Size     = Vector2.new(4, bh_)
                e.hp_bar.Color    = Color3.fromRGB(
                    math.floor(50  + 170 * (1 - r) + 0.5),
                    math.floor(220 * r              + 0.5),
                    50)
            else
                e.hp_bar.Position = Vector2.new(bx_, by)
                e.hp_bar.Size     = Vector2.new(4, bh)
                e.hp_bar.Color    = Color3.fromRGB(130, 130, 130)
            end
            e.hp_bar.Visible = true
        else
            e.hp_bg.Visible  = false
            e.hp_bar.Visible = false
        end
    end
end

-- ── FOV CIRCLE ───────────────────────────────────────────────
local fov_circle = Drawing.new("Circle")
fov_circle.Visible=false; fov_circle.Filled=false
fov_circle.Thickness=1; fov_circle.Color=Color3.fromRGB(220,220,220)
fov_circle.NumSides=64
drawings[#drawings+1] = fov_circle

local function update_fov_circle()
    local vp = cam.ViewportSize
    fov_circle.Position = Vector2.new(vp.X/2, vp.Y/2)
    fov_circle.Radius   = cfg.aim_fov
    fov_circle.Visible  = cfg.aim_enabled
end

-- ── AIM STATE ─────────────────────────────────────────────────
local aim_last_sp = nil   -- última screen pos do target (para prediction)
local aim_last_t  = 0     -- tick do último frame com target válido

local function get_aim_target()
    local vp      = cam.ViewportSize
    local center  = Vector2.new(vp.X/2, vp.Y/2)
    local lp_team = lp.Team
    local best_pl, best_sp, best_d = nil, nil, math.huge
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl == lp then continue end
        if cfg.aim_teamcheck and pl.Team == lp_team and pl.Team ~= nil then continue end
        local char = pl.Character
        if not char then continue end
        local hum = get_hum(char)
        if not char_is_alive(char, hum) then continue end
        local aim_pos = get_aim_pos(char, cfg.aim_part)
        if not aim_pos then continue end
        local sp = w2s(aim_pos)
        if not sp then continue end
        local d = (sp - center).Magnitude
        if d < cfg.aim_fov and d < best_d then
            best_d=d; best_pl=pl; best_sp=sp
        end
    end
    return best_pl, best_sp
end

-- ── CHAMS (Highlight) ─────────────────────────────────────────
-- Orientado a eventos: com o Chams desligado NADA roda (sem conexões, sem loops).
-- Ligado: 1 loop leve a cada 0,15s (morte + limite de highlights) e, só com
-- Rainbow ligado, 1 Heartbeat limitado a 30 Hz.
local MAX_HIGHLIGHTS = 31   -- limite do Roblox: acima disso o motor não desenha

local Chams = {
    on      = false,
    hl      = {},   -- [Player] = Highlight
    ally    = {},   -- [Player] = true se o último estilo aplicado foi o de aliado
    pconns  = {},   -- [Player] = { conexões do jogador }
    gconns  = {},   -- conexões globais (PlayerAdded / PlayerRemoving / Team)
    folder  = nil,
    rb_conn = nil,
    loop_id = 0,
}

local function chams_folder()
    local f = Chams.folder
    if f and f.Parent then return f end
    f = Instance.new("Folder")
    f.Name = rand_str(8)
    pcall(function() f.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
    if not f.Parent then
        pcall(function() f.Parent = lp:FindFirstChildOfClass("PlayerGui") end)
    end
    Chams.folder = f
    guis[#guis+1] = f          -- o destruct também limpa por aqui
    return f
end

local function chams_is_ally(pl)
    local t = pl.Team
    return t ~= nil and t == lp.Team
end

local function chams_style(pl, h)
    local ally = cfg.chams_team_check and chams_is_ally(pl)
    Chams.ally[pl] = ally
    if ally then
        h.FillColor    = cfg.chams_ally
        h.OutlineColor = cfg.chams_ally
    elseif not cfg.chams_rainbow then      -- com Rainbow quem pinta é o Heartbeat
        h.FillColor    = cfg.chams_fill
        h.OutlineColor = cfg.chams_outline
    end
    h.FillTransparency    = cfg.chams_fill_t
    h.OutlineTransparency = cfg.chams_outline_t
end

local function chams_apply(pl)
    if not Chams.on or pl == lp then return end
    local h    = Chams.hl[pl]
    local char = pl.Character
    if not char or (cfg.chams_enemies_only and chams_is_ally(pl)) then
        if h then h.Adornee = nil; h.Enabled = false end
        return
    end
    if not h then
        h = Instance.new("Highlight")
        h.Name      = rand_str(6)
        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent    = chams_folder()
        Chams.hl[pl] = h
    end
    h.Adornee = char
    h.Enabled = true
    chams_style(pl, h)
end

local function chams_restyle_all()
    for pl, h in pairs(Chams.hl) do chams_style(pl, h) end
end

local function chams_refresh_all()
    for _, pl in ipairs(Players:GetPlayers()) do chams_apply(pl) end
end

-- morte + limite de 31 highlights + re-apply quando char muda (Arsenal e jogos similares)
-- v8.4: full-scan universal — garante cobertura em qualquer experiência,
--       inclusive jogos com spawn lento, chars customizados ou CharacterAdded perdido
local function chams_maintain()
    local count = 0

    -- ── passo 1: mantém e valida highlights já existentes ────────
    for pl, h in pairs(Chams.hl) do
        local char = pl.Character

        if char and h.Adornee ~= char then
            chams_apply(pl)
            h = Chams.hl[pl]
            if not h then continue end
        end

        if not char then
            h.Enabled = false
            continue
        end

        local hum  = get_hum(char)
        local dead = not char_is_alive(char, hum)

        if dead then
            h.Enabled = false
        else
            h.Enabled = true
            count += 1
        end
    end

    -- ── passo 2: full-scan — cobre players sem highlight ainda ───
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl == lp then continue end
        if Chams.hl[pl] then continue end
        local char = pl.Character
        if not char then continue end
        local hum  = get_hum(char)
        if not char_is_alive(char, hum) then continue end
        chams_apply(pl)
    end

    if count <= MAX_HIGHLIGHTS then return end

    local lp_root = get_root(lp.Character)
    local origin  = lp_root and lp_root.Position or cam.CFrame.Position
    local live = {}
    for pl, h in pairs(Chams.hl) do
        if h.Enabled then
            local char = pl.Character
            local root = get_root(char) or (char and char.PrimaryPart)
            live[#live+1] = {h=h, d=root and (root.Position-origin).Magnitude or math.huge}
        end
    end
    table.sort(live, function(a, b) return a.d < b.d end)
    for i = MAX_HIGHLIGHTS+1, #live do live[i].h.Enabled = false end
end

local function chams_hook(pl)
    if pl == lp or Chams.pconns[pl] then return end
    Chams.pconns[pl] = {
        -- v8.5: aguarda o char estar pronto antes de aplicar
        pl.CharacterAdded:Connect(function(char)
            local ok = pcall(function()
                char:WaitForChild("HumanoidRootPart", 4)
            end)
            if not ok then
                task.wait()
            end
            if Chams.on then chams_apply(pl) end
        end),
        -- v8.5: desabilita o highlight mas mantém o objeto pra reusar no respawn
        pl.CharacterRemoving:Connect(function()
            local h = Chams.hl[pl]
            if h then h.Adornee = nil; h.Enabled = false end
        end),
        pl:GetPropertyChangedSignal("Team"):Connect(function() chams_apply(pl) end),
    }
    chams_apply(pl)
end

local function chams_unhook(pl)
    local list = Chams.pconns[pl]
    if list then
        for _, c in ipairs(list) do pcall(function() c:Disconnect() end) end
        Chams.pconns[pl] = nil
    end
    local h = Chams.hl[pl]
    if h then pcall(function() h:Destroy() end); Chams.hl[pl] = nil end
    Chams.ally[pl] = nil
end

-- Heartbeat do Rainbow só existe enquanto Chams E Rainbow estão ligados
local function chams_sync_rainbow()
    local want = Chams.on and cfg.chams_rainbow
    if want and not Chams.rb_conn then
        local acc = 0
        Chams.rb_conn = RunService.Heartbeat:Connect(function(dt)
            acc += dt
            if acc < 1/30 then return end
            acc = 0
            local c = Color3.fromHSV((os.clock() * cfg.chams_rb_speed) % 1, 1, 1)
            for pl, h in pairs(Chams.hl) do
                if h.Enabled and not Chams.ally[pl] then
                    h.FillColor = c; h.OutlineColor = c
                end
            end
        end)
    elseif not want and Chams.rb_conn then
        Chams.rb_conn:Disconnect()
        Chams.rb_conn = nil
        chams_restyle_all()
    end
end

local function chams_disable()
    Chams.on = false
    Chams.loop_id += 1
    for _, c in ipairs(Chams.gconns) do pcall(function() c:Disconnect() end) end
    table.clear(Chams.gconns)
    for pl in pairs(Chams.pconns) do chams_unhook(pl) end
    for pl, h in pairs(Chams.hl) do pcall(function() h:Destroy() end); Chams.hl[pl] = nil end
    table.clear(Chams.ally)
    chams_sync_rainbow()
    if Chams.folder then pcall(function() Chams.folder:Destroy() end); Chams.folder = nil end
end

local function chams_enable()
    if Chams.on then return end
    Chams.on = true
    for _, pl in ipairs(Players:GetPlayers()) do chams_hook(pl) end
    Chams.gconns[#Chams.gconns+1] = Players.PlayerAdded:Connect(chams_hook)
    Chams.gconns[#Chams.gconns+1] = Players.PlayerRemoving:Connect(chams_unhook)
    Chams.gconns[#Chams.gconns+1] = lp:GetPropertyChangedSignal("Team"):Connect(chams_refresh_all)

    Chams.loop_id += 1
    local id = Chams.loop_id
    task.spawn(function()
        while Chams.on and Chams.loop_id == id do
            chams_maintain()
            task.wait(0.15)
        end
    end)
    chams_sync_rainbow()
end

local function chams_set_enabled(v)
    cfg.chams_enabled = v
    if v then chams_enable() else chams_disable() end
end
cleanups[#cleanups+1] = chams_disable

-- ── GUI HELPERS ───────────────────────────────────────────────
local function mi(class, props, parent)
    local i = Instance.new(class)
    if class == "ScreenGui" then guis[#guis+1] = i end
    for k,v in pairs(props) do pcall(function() i[k]=v end) end
    if parent then i.Parent = parent end
    return i
end

local function tw(inst, goal, t, st, dir)
    local info = TweenInfo.new(t or 0.2, st or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
    local t_ = TweenService:Create(inst, info, goal); t_:Play(); return t_
end

-- ── SCREENGUI ────────────────────────────────────────────────
local sg = mi("ScreenGui", {
    Name=GUI_NAME,
    ResetOnSpawn=false,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset=true,
}, lp:WaitForChild("PlayerGui"))

local main = mi("Frame", {
    Name="Main",
    ZIndex=2,
    Size=UDim2.new(0,560,0,420),
    Position=UDim2.new(0.5,-280,0.5,-210),
    BackgroundColor3=cfg.ui_theme,
    BackgroundTransparency=0.05,
    BorderSizePixel=0,
    ClipsDescendants=true,
}, sg)
mi("UICorner", {CornerRadius=UDim.new(0,10)}, main)
mi("UIStroke", {Color=Color3.fromRGB(45,45,45), Thickness=1}, main)

-- ── HEADER ───────────────────────────────────────────────────
local header = mi("Frame", {
    Size=UDim2.new(1,0,0,70),
    BackgroundColor3=Color3.fromRGB(8,8,8),
    BorderSizePixel=0,
}, main)
mi("UIStroke", {
    Color=Color3.fromRGB(40,40,40), Thickness=1,
    ApplyStrokeMode=Enum.ApplyStrokeMode.Border
}, header)

local AV_SIZE = UDim2.new(0,50,0,50)
local AV_POS  = UDim2.new(0,12,0.5,-25)

local av_f = mi("Frame", {
    Size=AV_SIZE, Position=AV_POS,
    BackgroundColor3=Color3.fromRGB(30,30,30), BorderSizePixel=0,
}, header)
mi("UICorner", {CornerRadius=UDim.new(1,0)}, av_f)
local av_img = mi("ImageLabel", {
    Size=UDim2.new(0.96,0,0.96,0), Position=UDim2.new(0.02,0,0.02,0),
    BackgroundTransparency=1,
    Image="rbxthumb://type=AvatarHeadShot&id="..lp.UserId.."&w=100&h=100",
}, av_f)
mi("UICorner", {CornerRadius=UDim.new(1,0)}, av_img)

local av_mask = mi("Frame", {
    Size=AV_SIZE, Position=AV_POS, BackgroundTransparency=1, BorderSizePixel=0,
}, header)
mi("UICorner", {CornerRadius=UDim.new(1,0)}, av_mask)
mi("UIStroke", {
    Color=Color3.fromRGB(8,8,8), Thickness=10,
    ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
}, av_mask)

local av_ring = mi("Frame", {
    Size=AV_SIZE, Position=AV_POS, BackgroundTransparency=1, BorderSizePixel=0,
}, header)
mi("UICorner", {CornerRadius=UDim.new(1,0)}, av_ring)
reg(mi("UIStroke", {
    Color=cfg.ui_accent, Thickness=1.5,
    ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
}, av_ring), "Color")

mi("TextLabel", {
    Size=UDim2.new(0,250,0,22), Position=UDim2.new(0,72,0,8),
    BackgroundTransparency=1, Text="TONY COUNTRY",
    TextColor3=Color3.new(1,1,1), TextSize=16, Font=Enum.Font.GothamBold,
    TextXAlignment=Enum.TextXAlignment.Left,
}, header)
mi("TextLabel", {
    Size=UDim2.new(0,250,0,16), Position=UDim2.new(0,72,0,32),
    BackgroundTransparency=1, Text=lp.DisplayName,
    TextColor3=cfg.ui_text, TextSize=12, Font=Enum.Font.Gotham,
    TextXAlignment=Enum.TextXAlignment.Left,
}, header)
mi("TextLabel", {
    Size=UDim2.new(0,250,0,14), Position=UDim2.new(0,72,0,50),
    BackgroundTransparency=1, Text="@"..lp.Name,
    TextColor3=cfg.ui_sub, TextSize=11, Font=Enum.Font.Gotham,
    TextXAlignment=Enum.TextXAlignment.Left,
}, header)

local fps_lbl = mi("TextLabel", {
    Size=UDim2.new(0,100,0,14), Position=UDim2.new(1,-112,0,8),
    BackgroundTransparency=1, Text="FPS: --",
    TextColor3=cfg.ui_sub, TextSize=11, Font=Enum.Font.Gotham,
    TextXAlignment=Enum.TextXAlignment.Right,
}, header)
local ping_lbl = mi("TextLabel", {
    Size=UDim2.new(0,100,0,14), Position=UDim2.new(1,-112,0,25),
    BackgroundTransparency=1, Text="PING: --",
    TextColor3=cfg.ui_sub, TextSize=11, Font=Enum.Font.Gotham,
    TextXAlignment=Enum.TextXAlignment.Right,
}, header)

-- ── DRAG ─────────────────────────────────────────────────────
do
    local drag, ds, fs = false, nil, nil
    conn("db", header.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            drag=true; ds=inp.Position; fs=main.Position
        end
    end))
    conn("dc", UserInputService.InputChanged:Connect(function(inp)
        if drag and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local d = inp.Position - ds
            main.Position = UDim2.new(fs.X.Scale, fs.X.Offset+d.X, fs.Y.Scale, fs.Y.Offset+d.Y)
        end
    end))
    conn("de", UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then drag=false end
    end))
end

-- ── SIDEBAR ───────────────────────────────────────────────────
local sidebar = mi("Frame", {
    Size=UDim2.new(0,120,1,-70), Position=UDim2.new(0,0,0,70),
    BackgroundColor3=Color3.fromRGB(14,14,14), BorderSizePixel=0,
}, main)
mi("UIListLayout", {
    FillDirection=Enum.FillDirection.Vertical,
    HorizontalAlignment=Enum.HorizontalAlignment.Center,
    Padding=UDim.new(0,2), SortOrder=Enum.SortOrder.LayoutOrder,
}, sidebar)
mi("UIPadding", {PaddingTop=UDim.new(0,8)}, sidebar)

local content = mi("Frame", {
    Size=UDim2.new(1,-120,1,-70), Position=UDim2.new(0,120,0,70),
    BackgroundColor3=Color3.fromRGB(12,12,12), BorderSizePixel=0,
    ClipsDescendants=true,
}, main)

-- ── PAGES ─────────────────────────────────────────────────────
local TABS  = {"Início","Visual","Chams","Radar","Inventário","Aimbot","Ferramentas","Destruct"}
local pages = {}
for _, name in ipairs(TABS) do
    local p = mi("ScrollingFrame", {
        Name=name, Size=UDim2.new(1,0,1,0), BackgroundTransparency=1,
        BorderSizePixel=0, ScrollBarThickness=3,
        ScrollBarImageColor3=cfg.ui_accent,
        CanvasSize=UDim2.new(0,0,0,0),
        AutomaticCanvasSize=Enum.AutomaticSize.Y,
        Visible=false,
    }, content)
    reg(p, "ScrollBarImageColor3")
    mi("UIPadding", {
        PaddingTop=UDim.new(0,10), PaddingLeft=UDim.new(0,12),
        PaddingRight=UDim.new(0,12), PaddingBottom=UDim.new(0,10),
    }, p)
    mi("UIListLayout", {
        FillDirection=Enum.FillDirection.Vertical,
        HorizontalAlignment=Enum.HorizontalAlignment.Center,
        Padding=UDim.new(0,8), SortOrder=Enum.SortOrder.LayoutOrder,
    }, p)
    pages[name] = p
end

-- ── WIDGETS ───────────────────────────────────────────────────
local function sec(parent, text)
    local f = mi("Frame", {Size=UDim2.new(1,0,0,20), BackgroundTransparency=1}, parent)
    reg(mi("TextLabel", {
        Size=UDim2.new(1,0,1,0), BackgroundTransparency=1,
        Text=text, TextColor3=cfg.ui_accent, TextSize=11,
        Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Left,
    }, f), "TextColor3")
end

-- v8.7: toggles que controlam o mesmo valor em abas diferentes compartilham uma `key`.
-- Clicar em um atualiza o visual de todos os outros (sem disparar o callback de novo).
-- toggle_set(key, v) faz o mesmo por código.
local toggle_reg = {}
local function toggle_set(key, v)
    for _, setter in ipairs(toggle_reg[key] or {}) do setter(v) end
end

local function make_toggle(parent, label, default, cb, key)
    local row = mi("Frame", {
        Size=UDim2.new(1,0,0,32),
        BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0,
    }, parent)
    mi("UICorner", {CornerRadius=UDim.new(0,6)}, row)
    mi("TextLabel", {
        Size=UDim2.new(1,-54,1,0), Position=UDim2.new(0,10,0,0),
        BackgroundTransparency=1, Text=label, TextColor3=cfg.ui_text,
        TextSize=12, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left,
    }, row)
    local track = mi("Frame", {
        Size=UDim2.new(0,38,0,20), Position=UDim2.new(1,-48,0.5,-10),
        BackgroundColor3=Color3.fromRGB(40,40,40), BorderSizePixel=0,
    }, row)
    mi("UICorner", {CornerRadius=UDim.new(1,0)}, track)
    local knob = mi("Frame", {
        Size=UDim2.new(0,16,0,16), Position=UDim2.new(0,2,0.5,-8),
        BackgroundColor3=Color3.fromRGB(150,150,150), BorderSizePixel=0,
    }, track)
    mi("UICorner", {CornerRadius=UDim.new(1,0)}, knob)
    local state = default or false
    local function refresh()
        tw(track, {BackgroundColor3=state and cfg.ui_accent or Color3.fromRGB(40,40,40)}, 0.15)
        tw(knob, {
            Position=state and UDim2.new(1,-18,0.5,-8) or UDim2.new(0,2,0.5,-8),
            BackgroundColor3=state and Color3.new(1,1,1) or Color3.fromRGB(150,150,150),
        }, 0.15)
    end
    local function set_state(v)
        state = v and true or false
        refresh()
    end
    if key then
        toggle_reg[key] = toggle_reg[key] or {}
        table.insert(toggle_reg[key], set_state)
    end
    theme_fns[#theme_fns+1] = function()
        if state then track.BackgroundColor3 = cfg.ui_accent end
    end
    refresh()
    row.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            state = not state; refresh(); cb(state)
            if key then
                for _, setter in ipairs(toggle_reg[key]) do
                    if setter ~= set_state then setter(state) end
                end
            end
        end
    end)
end

local function make_slider(parent, label, min_, max_, default, fmt, cb)
    local row = mi("Frame", {
        Size=UDim2.new(1,0,0,46),
        BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0,
    }, parent)
    mi("UICorner", {CornerRadius=UDim.new(0,6)}, row)
    mi("TextLabel", {
        Size=UDim2.new(1,0,0,20), Position=UDim2.new(0,10,0,4),
        BackgroundTransparency=1, Text=label, TextColor3=cfg.ui_text,
        TextSize=12, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left,
    }, row)
    local val_lbl = mi("TextLabel", {
        Size=UDim2.new(0,60,0,20), Position=UDim2.new(1,-68,0,4),
        BackgroundTransparency=1, Text=string.format(fmt or "%d", default),
        TextColor3=cfg.ui_sub, TextSize=11, Font=Enum.Font.Gotham,
        TextXAlignment=Enum.TextXAlignment.Right,
    }, row)
    local track = mi("Frame", {
        Size=UDim2.new(1,-20,0,4), Position=UDim2.new(0,10,0,30),
        BackgroundColor3=Color3.fromRGB(40,40,40), BorderSizePixel=0,
    }, row)
    mi("UICorner", {CornerRadius=UDim.new(1,0)}, track)
    local ratio = (default-min_)/(max_-min_)
    local fill = mi("Frame", {
        Size=UDim2.new(ratio,0,1,0),
        BackgroundColor3=cfg.ui_accent, BorderSizePixel=0,
    }, track)
    mi("UICorner", {CornerRadius=UDim.new(1,0)}, fill)
    reg(fill, "BackgroundColor3")
    local knob = mi("Frame", {
        Size=UDim2.new(0,12,0,12), AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.new(ratio,0,0.5,0),
        BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0,
    }, track)
    mi("UICorner", {CornerRadius=UDim.new(1,0)}, knob)

    local hit = mi("TextButton", {
        Size=UDim2.new(1,-10,0,26), Position=UDim2.new(0,5,0,20),
        BackgroundTransparency=1, Text="", AutoButtonColor=false, ZIndex=3,
    }, row)

    local dragging_sl = false
    local function apply(x)
        local abs = track.AbsolutePosition; local sz = track.AbsoluteSize
        local t_  = math.clamp((x - abs.X)/sz.X, 0, 1)
        local v   = math.floor(min_ + (max_-min_)*t_ + 0.5)
        local tt  = (v-min_)/(max_-min_)
        fill.Size     = UDim2.new(tt,0,1,0)
        knob.Position = UDim2.new(tt,0,0.5,0)
        val_lbl.Text  = string.format(fmt or "%d", v)
        cb(v)
    end
    hit.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then
            dragging_sl = true
            apply(i.Position.X)
        end
    end)
    conn("sle_"..label, UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging_sl=false end
    end))
    conn("slm_"..label, UserInputService.InputChanged:Connect(function(i)
        if not dragging_sl then return end
        if i.UserInputType~=Enum.UserInputType.MouseMovement then return end
        apply(i.Position.X)
    end))
end

local function make_btn(parent, label, color, cb)
    local btn = mi("TextButton", {
        Size=UDim2.new(1,0,0,34), BackgroundColor3=color or Color3.fromRGB(30,30,30),
        BorderSizePixel=0, Text=label, TextColor3=Color3.new(1,1,1),
        TextSize=13, Font=Enum.Font.GothamBold, AutoButtonColor=false,
    }, parent)
    mi("UICorner", {CornerRadius=UDim.new(0,6)}, btn)
    btn.MouseEnter:Connect(function() tw(btn,{BackgroundTransparency=0.3},0.1) end)
    btn.MouseLeave:Connect(function() tw(btn,{BackgroundTransparency=0},0.1) end)
    btn.MouseButton1Click:Connect(cb)
    return btn
end

local function make_gradient_bar(parent, label, init_t, seq, on_change)
    local row = mi("Frame", {
        Size=UDim2.new(1,0,0,46),
        BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0,
    }, parent)
    mi("UICorner", {CornerRadius=UDim.new(0,6)}, row)
    mi("TextLabel", {
        Size=UDim2.new(1,0,0,20), Position=UDim2.new(0,10,0,4),
        BackgroundTransparency=1, Text=label, TextColor3=cfg.ui_text,
        TextSize=12, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left,
    }, row)
    local track = mi("Frame", {
        Size=UDim2.new(1,-20,0,10), Position=UDim2.new(0,10,0,28),
        BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0,
    }, row)
    mi("UICorner", {CornerRadius=UDim.new(1,0)}, track)
    local grad = mi("UIGradient", {Color=seq}, track)
    local knob = mi("Frame", {
        Size=UDim2.new(0,14,0,14), AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.new(init_t,0,0.5,0),
        BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0, ZIndex=2,
    }, track)
    mi("UICorner", {CornerRadius=UDim.new(1,0)}, knob)
    mi("UIStroke", {Color=Color3.new(0,0,0), Thickness=1.5}, knob)

    local hit = mi("TextButton", {
        Size=UDim2.new(1,-10,0,26), Position=UDim2.new(0,5,0,20),
        BackgroundTransparency=1, Text="", AutoButtonColor=false, ZIndex=3,
    }, row)
    local dragging = false
    local function apply(x)
        local abs = track.AbsolutePosition; local sz = track.AbsoluteSize
        local t_  = math.clamp((x - abs.X)/sz.X, 0, 1)
        knob.Position = UDim2.new(t_,0,0.5,0)
        on_change(t_)
    end
    hit.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then
            dragging = true; apply(i.Position.X)
        end
    end)
    conn("cbe_"..label, UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false end
    end))
    conn("cbm_"..label, UserInputService.InputChanged:Connect(function(i)
        if dragging and i.UserInputType==Enum.UserInputType.MouseMovement then apply(i.Position.X) end
    end))
    return {
        set_seq = function(sq) grad.Color = sq end,
        set_t   = function(t_) knob.Position = UDim2.new(math.clamp(t_,0,1),0,0.5,0) end,
    }
end

local function hex3(c)
    return string.format("#%02X%02X%02X",
        math.floor(c.R*255+0.5), math.floor(c.G*255+0.5), math.floor(c.B*255+0.5))
end

-- seletor RGB: prévia + 3 barras com gradiente (cada barra mostra o resultado
-- de mexer naquele canal com os outros dois fixos)
local function make_rgb_picker(parent, title, init, on_change)
    local r, g, b = init.R, init.G, init.B

    local row = mi("Frame", {
        Size=UDim2.new(1,0,0,34),
        BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0,
    }, parent)
    mi("UICorner", {CornerRadius=UDim.new(0,6)}, row)
    mi("TextLabel", {
        Size=UDim2.new(0.5,0,1,0), Position=UDim2.new(0,10,0,0),
        BackgroundTransparency=1, Text=title, TextColor3=cfg.ui_text,
        TextSize=12, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left,
    }, row)
    local hex_lbl = mi("TextLabel", {
        Size=UDim2.new(0,70,1,0), Position=UDim2.new(1,-120,0,0),
        BackgroundTransparency=1, Text=hex3(init), TextColor3=cfg.ui_sub,
        TextSize=11, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Right,
    }, row)
    local swatch = mi("Frame", {
        Size=UDim2.new(0,30,0,18), Position=UDim2.new(1,-40,0.5,-9),
        BackgroundColor3=init, BorderSizePixel=0,
    }, row)
    mi("UICorner", {CornerRadius=UDim.new(0,4)}, swatch)
    mi("UIStroke", {Color=Color3.fromRGB(60,60,60), Thickness=1}, swatch)

    local bar_r, bar_g, bar_b
    local function refresh()
        bar_r.set_seq(ColorSequence.new(Color3.new(0,g,b), Color3.new(1,g,b)))
        bar_g.set_seq(ColorSequence.new(Color3.new(r,0,b), Color3.new(r,1,b)))
        bar_b.set_seq(ColorSequence.new(Color3.new(r,g,0), Color3.new(r,g,1)))
        local c = Color3.new(r,g,b)
        swatch.BackgroundColor3 = c
        hex_lbl.Text = hex3(c)
    end
    local function changed() refresh(); on_change(Color3.new(r,g,b)) end

    bar_r = make_gradient_bar(parent, title.." · R", r,
        ColorSequence.new(Color3.new(0,g,b), Color3.new(1,g,b)),
        function(t_) r = t_; changed() end)
    bar_g = make_gradient_bar(parent, title.." · G", g,
        ColorSequence.new(Color3.new(r,0,b), Color3.new(r,1,b)),
        function(t_) g = t_; changed() end)
    bar_b = make_gradient_bar(parent, title.." · B", b,
        ColorSequence.new(Color3.new(r,g,0), Color3.new(r,g,1)),
        function(t_) b = t_; changed() end)
end

-- ── INVENTORY VIEWER ──────────────────────────────────────────
-- Três camadas, sem acoplamento entre elas:
--   1) COLETA  inv_collect(pl)  — lê Tools/containers de UM jogador (sem UI, sem estado)
--   2) ESTADO  hooks por evento só marcam o jogador como "sujo"; nada é lido sem necessidade
--   3) UI      cards reutilizáveis; só atualiza o que mudou e só com a aba visível
-- Nota: o Roblox só replica o Backpack para o próprio dono. De outros jogadores o item
-- EQUIPADO (Tool dentro do Character) sempre aparece; o resto depende do jogo replicar.
-- Desligado = zero conexões e zero loops.

local INV_CUSTOM_NAMES = {"Inventory","Items","Loadout","Weapons","Gear","Inv"}
local INV_CUSTOM_SET   = {}
for _, n in ipairs(INV_CUSTOM_NAMES) do INV_CUSTOM_SET[n] = true end
local INV_QTY_ATTRS    = {"Quantity","Amount","Count","Stack","Qty"}
local INV_ROW_H        = 26

local Inv = {
    on          = false,
    loop_id     = 0,
    max_players = 15,
    list        = nil,   -- Frame que recebe os cards (criado junto com a página)
    status      = nil,   -- TextLabel de estado ("desativado", "ninguém no servidor")
    hooks       = {},    -- [Player] = { conns = {}, watched = { [Instance] = {conns} } }
    data        = {},    -- [Player] = { list, total, equipped, sig }
    cards       = {},    -- [Player] = card (UI)
    expanded    = {},    -- [Player] = bool
    dirty       = {},    -- [Player] = true quando algo mudou desde a última leitura
    dist        = {},    -- [Player] = distância em studs
    shown       = {},    -- [Player] = true se está entre os N mais próximos
    gconns      = {},    -- PlayerAdded / PlayerRemoving
}

-- ── 1) COLETA ────────────────────────────────────────────────
local function inv_qty_of(inst)
    for _, a in ipairs(INV_QTY_ATTRS) do
        local v = inst:GetAttribute(a)
        if type(v) == "number" and v > 0 then return math.floor(v) end
    end
    return 1
end

-- retorna list (itens agrupados por nome), total, nome do equipado, assinatura
local function inv_collect(pl)
    local by_name, list = {}, {}
    local total, equipped = 0, nil

    local function add(name, icon, qty, eq)
        local it = by_name[name]
        if not it then
            it = {name = name, icon = icon or "", qty = 0, eq = false}
            by_name[name] = it
            list[#list+1] = it
        elseif it.icon == "" and icon and icon ~= "" then
            it.icon = icon
        end
        it.qty += qty
        total  += qty
        if eq then it.eq = true; equipped = equipped or name end
    end

    local function scan(container, is_equipped, allow_values)
        for _, c in ipairs(container:GetChildren()) do
            if c:IsA("Tool") then
                add(c.Name, c.TextureId, inv_qty_of(c), is_equipped)
            elseif allow_values and (c:IsA("IntValue") or c:IsA("NumberValue")) and c.Value > 0 then
                add(c.Name, "", math.floor(c.Value), false)
            end
        end
    end

    local char = pl.Character
    if char then scan(char, true, false) end                 -- equipado
    local bp = pl:FindFirstChildOfClass("Backpack")
    if bp then scan(bp, false, false) end                    -- mochila (se replicada)
    for _, name in ipairs(INV_CUSTOM_NAMES) do               -- inventários customizados
        local f = pl:FindFirstChild(name) or (char and char:FindFirstChild(name))
        if f and not f:IsA("BasePart") and not f:IsA("Tool") then scan(f, false, true) end
    end

    table.sort(list, function(a, b)
        if a.eq ~= b.eq then return a.eq end
        return a.name < b.name
    end)

    local parts = table.create(#list)
    for i, it in ipairs(list) do
        parts[i] = it.name.."|"..it.qty.."|"..(it.eq and 1 or 0).."|"..it.icon
    end
    return list, total, equipped, table.concat(parts, ";")
end

-- ── 3) UI ────────────────────────────────────────────────────
local function inv_make_row(parent)
    local row = mi("Frame", {
        Size=UDim2.new(1,0,0,INV_ROW_H),
        BackgroundColor3=Color3.fromRGB(26,26,26), BorderSizePixel=0,
    }, parent)
    mi("UICorner", {CornerRadius=UDim.new(0,5)}, row)
    local stroke = mi("UIStroke", {Color=cfg.ui_accent, Thickness=1, Enabled=false}, row)
    reg(stroke, "Color")

    local icon_bg = mi("Frame", {
        Size=UDim2.new(0,20,0,20), Position=UDim2.new(0,6,0.5,-10),
        BackgroundColor3=Color3.fromRGB(38,38,38), BorderSizePixel=0,
    }, row)
    mi("UICorner", {CornerRadius=UDim.new(0,4)}, icon_bg)
    local letter = mi("TextLabel", {
        Size=UDim2.new(1,0,1,0), BackgroundTransparency=1, Text="",
        TextColor3=cfg.ui_sub, TextSize=11, Font=Enum.Font.GothamBold,
    }, icon_bg)
    local img = mi("ImageLabel", {
        Size=UDim2.new(1,0,1,0), BackgroundTransparency=1, Image="",
        ScaleType=Enum.ScaleType.Fit, Visible=false,
    }, icon_bg)

    local name = mi("TextLabel", {
        Size=UDim2.new(1,-134,1,0), Position=UDim2.new(0,34,0,0),
        BackgroundTransparency=1, Text="", TextColor3=cfg.ui_text,
        TextSize=11, Font=Enum.Font.Gotham,
        TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd,
    }, row)
    local qty = mi("TextLabel", {
        Size=UDim2.new(0,34,1,0), Position=UDim2.new(1,-98,0,0),
        BackgroundTransparency=1, Text="", TextColor3=cfg.ui_sub,
        TextSize=11, Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Right,
    }, row)
    local tag = mi("TextLabel", {
        Size=UDim2.new(0,58,1,0), Position=UDim2.new(1,-62,0,0),
        BackgroundTransparency=1, Text="EQUIPADO", TextColor3=cfg.ui_accent,
        TextSize=9, Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Right,
        Visible=false,
    }, row)
    reg(tag, "TextColor3")

    return {row=row, stroke=stroke, letter=letter, img=img, name=name, qty=qty, tag=tag}
end

-- reaproveita as linhas existentes: só muda propriedades, não recria instâncias
local function inv_render_items(pl)
    local card, d = Inv.cards[pl], Inv.data[pl]
    if not card or not d then return end
    local list = d.list
    card.empty.Visible = (#list == 0)

    for i, it in ipairs(list) do
        local r = card.rows[i]
        if not r then
            r = inv_make_row(card.body)
            r.row.LayoutOrder = i
            card.rows[i] = r
        end
        r.row.Visible    = true
        r.name.Text      = it.name
        r.qty.Text       = it.qty > 1 and ("x"..it.qty) or ""
        r.tag.Visible    = it.eq
        r.stroke.Enabled = it.eq
        local has_icon   = it.icon ~= ""
        r.img.Visible    = has_icon
        if has_icon then r.img.Image = it.icon end
        r.letter.Visible = not has_icon
        r.letter.Text    = string.upper(string.sub(it.name, 1, 1))
    end
    for i = #list + 1, #card.rows do card.rows[i].row.Visible = false end
    card.stale = false
end

local function inv_set_info(pl)
    local card, d = Inv.cards[pl], Inv.data[pl]
    if not card then return end
    local dist = Inv.dist[pl]
    local ds   = (dist and dist ~= math.huge) and string.format("%.0fm", dist) or "--"
    local txt  = d and string.format("%d itens | %s", d.total, ds) or ds
    if card.info_lbl.Text ~= txt then card.info_lbl.Text = txt end
end

local function inv_ensure_card(pl)
    local card = Inv.cards[pl]
    if card then return card end

    local root = mi("Frame", {
        Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0, Visible=false,
    }, Inv.list)
    mi("UICorner", {CornerRadius=UDim.new(0,6)}, root)
    mi("UIListLayout", {
        FillDirection=Enum.FillDirection.Vertical,
        SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,2),
    }, root)

    local head = mi("TextButton", {
        LayoutOrder=1, Size=UDim2.new(1,0,0,36), BackgroundTransparency=1,
        Text="", AutoButtonColor=false,
    }, root)
    local name_lbl = mi("TextLabel", {
        Size=UDim2.new(1,-150,0,16), Position=UDim2.new(0,10,0,3),
        BackgroundTransparency=1, Text=pl.DisplayName, TextColor3=cfg.ui_text,
        TextSize=12, Font=Enum.Font.GothamBold,
        TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd,
    }, head)
    local eq_lbl = mi("TextLabel", {
        Size=UDim2.new(1,-150,0,14), Position=UDim2.new(0,10,0,19),
        BackgroundTransparency=1, Text="", TextColor3=cfg.ui_sub,
        TextSize=10, Font=Enum.Font.Gotham,
        TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd,
    }, head)
    local info_lbl = mi("TextLabel", {
        Size=UDim2.new(0,112,1,0), Position=UDim2.new(1,-136,0,0),
        BackgroundTransparency=1, Text="", TextColor3=cfg.ui_sub,
        TextSize=11, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Right,
    }, head)
    local arrow = mi("TextLabel", {
        Size=UDim2.new(0,20,1,0), Position=UDim2.new(1,-24,0,0),
        BackgroundTransparency=1, Text="+", TextColor3=cfg.ui_accent,
        TextSize=16, Font=Enum.Font.GothamBold,
    }, head)
    reg(arrow, "TextColor3")

    local body = mi("Frame", {
        LayoutOrder=2, Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundTransparency=1, Visible=false,
    }, root)
    mi("UIListLayout", {SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,3)}, body)
    mi("UIPadding", {
        PaddingLeft=UDim.new(0,8), PaddingRight=UDim.new(0,8), PaddingBottom=UDim.new(0,8),
    }, body)
    local empty = mi("TextLabel", {
        LayoutOrder=0, Size=UDim2.new(1,0,0,22), BackgroundTransparency=1,
        Text="Nenhum item visível", TextColor3=cfg.ui_sub,
        TextSize=10, Font=Enum.Font.Gotham, Visible=false,
    }, body)

    card = {
        root=root, body=body, empty=empty, rows={}, stale=false,
        name_lbl=name_lbl, eq_lbl=eq_lbl, info_lbl=info_lbl, arrow=arrow,
    }
    Inv.cards[pl] = card

    function card.set_expanded(v)
        Inv.expanded[pl] = v
        body.Visible     = v
        arrow.Text       = v and "-" or "+"
        if v then
            if card.stale then inv_render_items(pl) end
            Inv.dirty[pl] = true            -- pega o estado mais recente ao abrir
        end
    end
    head.MouseButton1Click:Connect(function() card.set_expanded(not Inv.expanded[pl]) end)
    return card
end

local function inv_refresh_data(pl)
    local card = inv_ensure_card(pl)
    local list, total, equipped, sig = inv_collect(pl)
    local old = Inv.data[pl]
    Inv.data[pl] = {list=list, total=total, equipped=equipped, sig=sig}

    local eq_txt = equipped and ("Segurando: "..equipped) or "Nada equipado"
    if card.eq_lbl.Text ~= eq_txt then card.eq_lbl.Text = eq_txt end
    inv_set_info(pl)

    if not old or old.sig ~= sig then                 -- só mexe nas linhas se mudou de fato
        if Inv.expanded[pl] then inv_render_items(pl) else card.stale = true end
    end
end

-- ── 2) ESTADO / EVENTOS ──────────────────────────────────────
local function inv_mark(pl) Inv.dirty[pl] = true end

local function inv_watch(pl, inst)
    local h = Inv.hooks[pl]
    if not h or h.watched[inst] then return end
    h.watched[inst] = {
        inst.ChildAdded:Connect(function() inv_mark(pl) end),
        inst.ChildRemoved:Connect(function() inv_mark(pl) end),
    }
end

-- varre os containers atuais do jogador; só roda em eventos de estrutura
local function inv_rewatch(pl)
    local h = Inv.hooks[pl]
    if not h then return end
    for inst, cs in pairs(h.watched) do               -- descarta containers destruídos
        if not inst.Parent then
            for _, c in ipairs(cs) do pcall(function() c:Disconnect() end) end
            h.watched[inst] = nil
        end
    end
    local char = pl.Character
    if char then inv_watch(pl, char) end
    local bp = pl:FindFirstChildOfClass("Backpack")
    if bp then inv_watch(pl, bp) end
    for _, name in ipairs(INV_CUSTOM_NAMES) do
        local f = pl:FindFirstChild(name) or (char and char:FindFirstChild(name))
        if f and not f:IsA("BasePart") and not f:IsA("Tool") then inv_watch(pl, f) end
    end
    inv_mark(pl)
end

local function inv_hook(pl)
    if pl == lp or Inv.hooks[pl] then return end
    local h = {conns = {}, watched = {}}
    Inv.hooks[pl] = h
    h.conns[1] = pl.CharacterAdded:Connect(function() inv_rewatch(pl) end)
    h.conns[2] = pl.ChildAdded:Connect(function(c)
        if c:IsA("Backpack") or INV_CUSTOM_SET[c.Name] then inv_rewatch(pl) end
    end)
    inv_rewatch(pl)
end

local function inv_unhook(pl)
    local h = Inv.hooks[pl]
    if h then
        for _, c in ipairs(h.conns) do pcall(function() c:Disconnect() end) end
        for _, cs in pairs(h.watched) do
            for _, c in ipairs(cs) do pcall(function() c:Disconnect() end) end
        end
        Inv.hooks[pl] = nil
    end
    local card = Inv.cards[pl]
    if card then pcall(function() card.root:Destroy() end); Inv.cards[pl] = nil end
    Inv.data[pl], Inv.dirty[pl], Inv.expanded[pl] = nil, nil, nil
    Inv.dist[pl], Inv.shown[pl] = nil, nil
end

-- distância + ordenação; só cria/mostra card para os N mais próximos
local function inv_update_order()
    local lr     = get_root(lp.Character)
    local origin = lr and lr.Position or cam.CFrame.Position

    local arr = {}
    for pl in pairs(Inv.hooks) do
        local ch   = pl.Character
        local root = get_root(ch) or (ch and ch.PrimaryPart)
        local d    = root and (root.Position - origin).Magnitude or math.huge
        Inv.dist[pl] = d
        arr[#arr+1]  = {pl = pl, d = d}
    end
    table.sort(arr, function(a, b) return a.d < b.d end)

    for rank, e in ipairs(arr) do
        local pl   = e.pl
        local show = rank <= Inv.max_players
        Inv.shown[pl] = show
        if show then
            local card = inv_ensure_card(pl)
            if card.root.LayoutOrder ~= rank then card.root.LayoutOrder = rank end
            if not card.root.Visible then
                card.root.Visible = true
                Inv.dirty[pl] = true                  -- acabou de entrar no top-N: lê agora
            end
            inv_set_info(pl)
        else
            local card = Inv.cards[pl]
            if card and card.root.Visible then card.root.Visible = false end
        end
    end

    if Inv.status then
        Inv.status.Visible = (#arr == 0)
        Inv.status.Text    = "Nenhum outro jogador no servidor"
    end
end

local function inv_process_dirty()
    for pl in pairs(Inv.dirty) do
        Inv.dirty[pl] = nil
        if Inv.shown[pl] and Inv.hooks[pl] then inv_refresh_data(pl) end
    end
end

local function inv_ui_visible()
    local pg = pages["Inventário"]
    return pg ~= nil and pg.Visible and main.Visible
end

local function inv_start_loop()
    Inv.loop_id += 1
    local id = Inv.loop_id
    task.spawn(function()
        local n = 0
        while Inv.on and Inv.loop_id == id do
            task.wait(0.25)
            n += 1
            -- com a aba fechada nada é lido: os eventos só acumulam "sujo"
            if inv_ui_visible() then
                if n % 2 == 0 then inv_update_order() end          -- 0,5s: distância/ordem
                if n % 12 == 0 then                                -- 3s: quantidade por atributo
                    for pl, v in pairs(Inv.expanded) do
                        if v then Inv.dirty[pl] = true end
                    end
                end
                inv_process_dirty()
            end
        end
    end)
end

local function inv_disable()
    Inv.on = false
    Inv.loop_id += 1
    for _, c in ipairs(Inv.gconns) do pcall(function() c:Disconnect() end) end
    table.clear(Inv.gconns)
    for pl in pairs(Inv.hooks) do inv_unhook(pl) end
    if Inv.status then
        Inv.status.Text    = "Desativado — ligue o Inventory Viewer acima"
        Inv.status.Visible = true
    end
end

local function inv_enable()
    if Inv.on then return end
    Inv.on = true
    for _, pl in ipairs(Players:GetPlayers()) do inv_hook(pl) end
    Inv.gconns[#Inv.gconns+1] = Players.PlayerAdded:Connect(inv_hook)
    Inv.gconns[#Inv.gconns+1] = Players.PlayerRemoving:Connect(inv_unhook)
    inv_update_order()
    inv_process_dirty()
    inv_start_loop()
end

local function inv_set_all(v)
    for _, card in pairs(Inv.cards) do
        if card.root.Visible then card.set_expanded(v) end
    end
end

cleanups[#cleanups+1] = inv_disable

-- ── PAGE: INVENTÁRIO ──────────────────────────────────────────
do
    local p = pages["Inventário"]
    sec(p, "INVENTORY VIEWER")
    make_toggle(p, "Ativar Inventory Viewer", false, function(v)
        if v then inv_enable() else inv_disable() end
    end)
    make_slider(p, "Máx. de jogadores listados", 3, 30, 15, "%d", function(v)
        Inv.max_players = v
        if Inv.on then inv_update_order() end
    end)
    make_btn(p, "Expandir todos",  Color3.fromRGB(25,25,25), function() inv_set_all(true)  end)
    make_btn(p, "Recolher todos",  Color3.fromRGB(25,25,25), function() inv_set_all(false) end)

    local hint = mi("TextLabel", {
        Size=UDim2.new(1,0,0,44), BackgroundTransparency=1,
        Text="O Roblox só replica o Backpack para o dono. De outros jogadores o item EQUIPADO sempre aparece; o resto só se o jogo replicar.",
        TextColor3=cfg.ui_sub, TextSize=10, Font=Enum.Font.Gotham,
        TextWrapped=true, TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Top,
    }, p)

    sec(p, "JOGADORES (mais próximos primeiro)")
    Inv.status = mi("TextLabel", {
        Size=UDim2.new(1,0,0,26), BackgroundTransparency=1,
        Text="Desativado — ligue o Inventory Viewer acima",
        TextColor3=cfg.ui_sub, TextSize=11, Font=Enum.Font.Gotham,
    }, p)

    Inv.list = mi("Frame", {
        Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundTransparency=1,
    }, p)
    mi("UIListLayout", {
        FillDirection=Enum.FillDirection.Vertical,
        SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,6),
    }, Inv.list)
end

-- ── PAGE: INÍCIO ──────────────────────────────────────────────
do
    local p = pages["Início"]
    sec(p, "STATUS")
    local function info_row(par, key, val)
        local row = mi("Frame", {
            Size=UDim2.new(1,0,0,30),
            BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0,
        }, par)
        mi("UICorner", {CornerRadius=UDim.new(0,6)}, row)
        mi("TextLabel", {
            Size=UDim2.new(0.5,0,1,0), Position=UDim2.new(0,10,0,0),
            BackgroundTransparency=1, Text=key, TextColor3=cfg.ui_sub,
            TextSize=11, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left,
        }, row)
        mi("TextLabel", {
            Size=UDim2.new(0.5,-10,1,0), Position=UDim2.new(0.5,0,0,0),
            BackgroundTransparency=1, Text=val, TextColor3=cfg.ui_text,
            TextSize=11, Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Right,
        }, row)
    end
    info_row(p, "Executor", "Solara")
    info_row(p, "Versão GUI", "v8.7")
    info_row(p, "PlaceId", tostring(game.PlaceId))
    info_row(p, "Jogador", lp.Name)
    local function tgl_keys_str()
        local names = {}
        for _, kc in ipairs(cfg.toggle_keys) do
            names[#names+1] = tostring(kc):match("KeyCode%.(.+)") or tostring(kc)
        end
        return #names > 0 and table.concat(names, " / ") or "(nenhuma)"
    end
    local abrir_row_lbl
    do
        local row = mi("Frame", {
            Size=UDim2.new(1,0,0,30),
            BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0,
        }, p)
        mi("UICorner", {CornerRadius=UDim.new(0,6)}, row)
        mi("TextLabel", {
            Size=UDim2.new(0.5,0,1,0), Position=UDim2.new(0,10,0,0),
            BackgroundTransparency=1, Text="Abrir/Fechar", TextColor3=cfg.ui_sub,
            TextSize=11, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left,
        }, row)
        abrir_row_lbl = mi("TextLabel", {
            Size=UDim2.new(0.5,-10,1,0), Position=UDim2.new(0.5,0,0,0),
            BackgroundTransparency=1, Text=tgl_keys_str(), TextColor3=cfg.ui_text,
            TextSize=11, Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Right,
        }, row)
    end
    -- função global para atualizar o label quando as teclas mudarem
    getgenv().TC_UPDATE_TOGGLE_LABEL = function()
        if abrir_row_lbl and abrir_row_lbl.Parent then
            abrir_row_lbl.Text = tgl_keys_str()
        end
    end
    sec(p, "QUICK TOGGLES")
    -- v8.7: cada toggle abaixo divide `key` com o equivalente da outra aba
    make_toggle(p, "ESP",    false, function(v) cfg.esp_enabled=v end, "esp")
    make_toggle(p, "Aimbot", false, function(v) cfg.aim_enabled=v update_fov_circle() end, "aim")
    -- "Team Check (ESP + Aimbot)" liga/desliga os dois de uma vez e reflete os dois
    make_toggle(p, "Team Check (ESP + Aimbot)", false, function(v)
        cfg.teamcheck = v; cfg.aim_teamcheck = v
        toggle_set("esp_team", v)
        toggle_set("aim_team", v)
    end, "team_all")
end

-- ── PAGE: VISUAL ──────────────────────────────────────────────
do
    local p = pages["Visual"]
    sec(p, "ESP")
    make_toggle(p, "Ativar ESP",       false, function(v) cfg.esp_enabled=v end, "esp")
    make_toggle(p, "Boxes",            false, function(v) cfg.esp_boxes=v end)
    make_toggle(p, "Nomes",            false, function(v) cfg.esp_names=v end)
    make_toggle(p, "Distância",        false, function(v) cfg.esp_dist=v end)
    make_toggle(p, "Barra de HP",      false, function(v) cfg.esp_health=v end)
    make_toggle(p, "Team Check (ESP)", false, function(v)
        cfg.teamcheck = v
        toggle_set("team_all", cfg.teamcheck and cfg.aim_teamcheck)
    end, "esp_team")
    make_slider(p, "Distância Máxima", 50, 1000, 500, "%d", function(v) cfg.esp_max_dist=v end)
    sec(p, "CÂMERA")
    make_slider(p, "Campo de Visão", 30, 120, 70, "%d°", function(v)
        cfg.cam_fov=v; cam.FieldOfView=v
    end)
    sec(p, "ILUMINAÇÃO")
    make_btn(p, "Fullbright ON",  Color3.fromRGB(25,25,25), function()
        local L = game:GetService("Lighting")
        L.Brightness=2; L.ClockTime=14; L.FogEnd=1e5; L.GlobalShadows=false
    end)
    make_btn(p, "Fullbright OFF", Color3.fromRGB(25,25,25), function()
        local L = game:GetService("Lighting")
        L.Brightness=1; L.ClockTime=14; L.FogEnd=1e5; L.GlobalShadows=true
    end)
end

-- ── PAGE: CHAMS ───────────────────────────────────────────────
do
    local p = pages["Chams"]
    sec(p, "CHAMS")
    make_toggle(p, "Ativar Chams", false, function(v) chams_set_enabled(v) end)

    sec(p, "EQUIPES")
    make_toggle(p, "Team Check (cor p/ aliados)", false, function(v)
        cfg.chams_team_check = v; chams_refresh_all()
    end)
    make_toggle(p, "Destacar apenas inimigos", false, function(v)
        cfg.chams_enemies_only = v; chams_refresh_all()
    end)
    make_rgb_picker(p, "Cor dos aliados", cfg.chams_ally, function(c)
        cfg.chams_ally = c; chams_restyle_all()
    end)

    sec(p, "PREENCHIMENTO")
    make_rgb_picker(p, "Preenchimento", cfg.chams_fill, function(c)
        cfg.chams_fill = c; chams_restyle_all()
    end)
    make_slider(p, "Transparência do preench.", 0, 100, 50, "%d%%", function(v)
        cfg.chams_fill_t = v/100; chams_restyle_all()
    end)

    sec(p, "CONTORNO")
    make_rgb_picker(p, "Contorno", cfg.chams_outline, function(c)
        cfg.chams_outline = c; chams_restyle_all()
    end)
    make_slider(p, "Transparência do contorno", 0, 100, 0, "%d%%", function(v)
        cfg.chams_outline_t = v/100; chams_restyle_all()
    end)

    sec(p, "ARCO-ÍRIS")
    make_toggle(p, "Rainbow", false, function(v)
        cfg.chams_rainbow = v; chams_sync_rainbow()
    end)
    make_slider(p, "Velocidade", 5, 100, 25, "%d%%", function(v)
        cfg.chams_rb_speed = v/100
    end)
end

-- ── PAGE: AIMBOT ──────────────────────────────────────────────
do
    local p = pages["Aimbot"]
    sec(p, "AIMBOT")
    make_toggle(p, "Ativar Aimbot", false, function(v) cfg.aim_enabled=v update_fov_circle() end, "aim")
    make_toggle(p, "Team Check",    false, function(v)
        cfg.aim_teamcheck = v
        toggle_set("team_all", cfg.teamcheck and cfg.aim_teamcheck)
    end, "aim_team")
    make_toggle(p, "Prediction",    true,  function(v) cfg.aim_predict=v end)
    make_slider(p, "FOV (px)",    20, 500, 120, "%d",   function(v) cfg.aim_fov=v update_fov_circle() end)
    -- suavidade: 100 = instantâneo, 1 = muito suave. default 85
    make_slider(p, "Suavidade %", 1, 100,  85, "%d%%",  function(v) cfg.aim_smooth=v/100 end)
    -- curva de aceleração: 10=snap puro, 90=quase linear. default 60
    make_slider(p, "Aceleração",  10, 90,  60, "%d",    function(v) cfg.aim_accel=v/100 end)
    sec(p, "ALVO")
    for _, part in ipairs({"Head","HumanoidRootPart","Torso"}) do
        make_btn(p, "Alvo: "..part, Color3.fromRGB(25,25,25), function() cfg.aim_part=part end)
    end

    sec(p, "BOTÃO DE ATIVAR")
    -- label que mostra o botão atual
    local key_lbl_row = mi("Frame", {
        Size=UDim2.new(1,0,0,30),
        BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0,
    }, p)
    mi("UICorner", {CornerRadius=UDim.new(0,6)}, key_lbl_row)
    mi("TextLabel", {
        Size=UDim2.new(0.5,0,1,0), Position=UDim2.new(0,10,0,0),
        BackgroundTransparency=1, Text="Botão atual", TextColor3=cfg.ui_sub,
        TextSize=11, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left,
    }, key_lbl_row)
    local key_cur_lbl = mi("TextLabel", {
        Size=UDim2.new(0.5,-10,1,0), Position=UDim2.new(0.5,0,0,0),
        BackgroundTransparency=1, Text="MB2 (direito)", TextColor3=cfg.ui_text,
        TextSize=11, Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Right,
    }, key_lbl_row)

    local KEY_OPTIONS = {
        { label="MB2 (direito)",   val=Enum.UserInputType.MouseButton2 },
        { label="MB1 (esquerdo)",  val=Enum.UserInputType.MouseButton1 },
        { label="MB3 (meio)",      val=Enum.UserInputType.MouseButton3 },
        { label="E",               val=Enum.KeyCode.E,     is_key=true },
        { label="Q",               val=Enum.KeyCode.Q,     is_key=true },
        { label="Z",               val=Enum.KeyCode.Z,     is_key=true },
        { label="X",               val=Enum.KeyCode.X,     is_key=true },
        { label="CapsLock",        val=Enum.KeyCode.CapsLock, is_key=true },
        { label="Alt esquerdo",    val=Enum.KeyCode.LeftAlt,  is_key=true },
    }
    local key_btns = {}
    local function select_key(opt)
        cfg.aim_key    = opt.val
        cfg.aim_is_key = opt.is_key or false
        key_cur_lbl.Text = opt.label
        for _, kb in ipairs(key_btns) do
            local active = kb.opt == opt
            tw(kb.btn, {
                BackgroundColor3 = active and cfg.ui_accent or Color3.fromRGB(25,25,25),
                BackgroundTransparency = active and 0.1 or 0,
            }, 0.12)
        end
    end
    theme_fns[#theme_fns+1] = function()
        for _, kb in ipairs(key_btns) do
            if kb.opt.val == cfg.aim_key then
                kb.btn.BackgroundColor3 = cfg.ui_accent
            end
        end
    end

    local grid = mi("Frame", {
        Size=UDim2.new(1,0,0,0), BackgroundTransparency=1,
        AutomaticSize=Enum.AutomaticSize.Y,
    }, p)
    mi("UIGridLayout", {
        CellSize=UDim2.new(0.5,-4,0,30),
        CellPadding=UDim2.new(0,4,0,4),
        SortOrder=Enum.SortOrder.LayoutOrder,
        HorizontalAlignment=Enum.HorizontalAlignment.Left,
    }, grid)

    for i, opt in ipairs(KEY_OPTIONS) do
        local btn = mi("TextButton", {
            LayoutOrder=i,
            BackgroundColor3=Color3.fromRGB(25,25,25), BorderSizePixel=0,
            Text=opt.label, TextColor3=cfg.ui_text,
            TextSize=11, Font=Enum.Font.Gotham, AutoButtonColor=false,
        }, grid)
        mi("UICorner", {CornerRadius=UDim.new(0,6)}, btn)
        local entry = {btn=btn, opt=opt}
        key_btns[#key_btns+1] = entry
        btn.MouseButton1Click:Connect(function() select_key(opt) end)
        btn.MouseEnter:Connect(function()
            if cfg.aim_key ~= opt.val then tw(btn,{BackgroundTransparency=0.4},0.1) end
        end)
        btn.MouseLeave:Connect(function()
            if cfg.aim_key ~= opt.val then tw(btn,{BackgroundTransparency=0},0.1) end
        end)
    end
    -- destaca o default (MB2)
    select_key(KEY_OPTIONS[1])

    -- ── v8.8: TECLA DE TOGGLE DO AIMBOT (liga/desliga sem abrir o painel) ──
    sec(p, "TECLA DE LIGA/DESLIGA (SEM ABRIR O PAINEL)")

    local aimtgl_lbl_row = mi("Frame", {
        Size=UDim2.new(1,0,0,30),
        BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0,
    }, p)
    mi("UICorner", {CornerRadius=UDim.new(0,6)}, aimtgl_lbl_row)
    mi("TextLabel", {
        Size=UDim2.new(0.5,0,1,0), Position=UDim2.new(0,10,0,0),
        BackgroundTransparency=1, Text="Teclas ativas", TextColor3=cfg.ui_sub,
        TextSize=11, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left,
    }, aimtgl_lbl_row)
    local aimtgl_cur_lbl = mi("TextLabel", {
        Size=UDim2.new(0.5,-10,1,0), Position=UDim2.new(0.5,0,0,0),
        BackgroundTransparency=1, Text="F", TextColor3=cfg.ui_text,
        TextSize=11, Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Right,
    }, aimtgl_lbl_row)

    -- lista de teclas disponíveis pro toggle do aimbot (multi-select: pode combinar)
    local AIM_TOGGLE_KEY_OPTIONS = {
        { label="F",            val=Enum.KeyCode.F },
        { label="G",            val=Enum.KeyCode.G },
        { label="C",            val=Enum.KeyCode.C },
        { label="V",            val=Enum.KeyCode.V },
        { label="T",            val=Enum.KeyCode.T },
        { label="B",            val=Enum.KeyCode.B },
        { label="Tab",          val=Enum.KeyCode.Tab },
        { label="LeftControl",  val=Enum.KeyCode.LeftControl },
        { label="LeftShift",    val=Enum.KeyCode.LeftShift },
        { label="CapsLock",     val=Enum.KeyCode.CapsLock },
        { label="MouseButton4", val=Enum.KeyCode.ButtonX },  -- fallback visual; mouse btn tratado à parte
        { label="F5",           val=Enum.KeyCode.F5 },
        { label="F6",           val=Enum.KeyCode.F6 },
        { label="Insert",       val=Enum.KeyCode.Insert },
        { label="Delete",       val=Enum.KeyCode.Delete },
    }

    local function refresh_aimtgl_label()
        local names = {}
        for _, kc in ipairs(cfg.aim_toggle_keys) do
            for _, opt in ipairs(AIM_TOGGLE_KEY_OPTIONS) do
                if opt.val == kc then names[#names+1] = opt.label; break end
            end
        end
        aimtgl_cur_lbl.Text = #names > 0 and table.concat(names, " + ") or "(nenhuma)"
    end

    local aimtgl_key_btns = {}
    local function is_aimtgl_active(kc)
        for _, k in ipairs(cfg.aim_toggle_keys) do
            if k == kc then return true end
        end
        return false
    end
    local function set_aimtgl_key_visual(entry)
        local active = is_aimtgl_active(entry.opt.val)
        tw(entry.btn, {
            BackgroundColor3 = active and cfg.ui_accent or Color3.fromRGB(25,25,25),
            BackgroundTransparency = active and 0.1 or 0,
        }, 0.12)
    end
    theme_fns[#theme_fns+1] = function()
        for _, entry in ipairs(aimtgl_key_btns) do
            if is_aimtgl_active(entry.opt.val) then
                entry.btn.BackgroundColor3 = cfg.ui_accent
            end
        end
    end
    local function toggle_aimtgl_key(opt)
        for i, kc in ipairs(cfg.aim_toggle_keys) do
            if kc == opt.val then
                table.remove(cfg.aim_toggle_keys, i)
                for _, entry in ipairs(aimtgl_key_btns) do set_aimtgl_key_visual(entry) end
                refresh_aimtgl_label()
                return
            end
        end
        cfg.aim_toggle_keys[#cfg.aim_toggle_keys+1] = opt.val
        for _, entry in ipairs(aimtgl_key_btns) do set_aimtgl_key_visual(entry) end
        refresh_aimtgl_label()
    end

    local aimtgl_grid = mi("Frame", {
        Size=UDim2.new(1,0,0,0), BackgroundTransparency=1,
        AutomaticSize=Enum.AutomaticSize.Y,
    }, p)
    mi("UIGridLayout", {
        CellSize=UDim2.new(0.5,-4,0,30),
        CellPadding=UDim2.new(0,4,0,4),
        SortOrder=Enum.SortOrder.LayoutOrder,
        HorizontalAlignment=Enum.HorizontalAlignment.Left,
    }, aimtgl_grid)

    for i, opt in ipairs(AIM_TOGGLE_KEY_OPTIONS) do
        local btn = mi("TextButton", {
            LayoutOrder=i,
            BackgroundColor3=Color3.fromRGB(25,25,25), BorderSizePixel=0,
            Text=opt.label, TextColor3=cfg.ui_text,
            TextSize=11, Font=Enum.Font.Gotham, AutoButtonColor=false,
        }, aimtgl_grid)
        mi("UICorner", {CornerRadius=UDim.new(0,6)}, btn)
        local entry = {btn=btn, opt=opt}
        aimtgl_key_btns[#aimtgl_key_btns+1] = entry
        btn.MouseButton1Click:Connect(function() toggle_aimtgl_key(opt) end)
        btn.MouseEnter:Connect(function()
            if not is_aimtgl_active(opt.val) then tw(btn,{BackgroundTransparency=0.4},0.1) end
        end)
        btn.MouseLeave:Connect(function()
            if not is_aimtgl_active(opt.val) then tw(btn,{BackgroundTransparency=0},0.1) end
        end)
    end
    for _, entry in ipairs(aimtgl_key_btns) do set_aimtgl_key_visual(entry) end
    refresh_aimtgl_label()

    mi("TextLabel", {
        Size=UDim2.new(1,0,0,28), BackgroundTransparency=1,
        Text="Aperte a tecla (ou combinação) a qualquer momento, painel aberto ou fechado, pra ligar/desligar o aimbot.",
        TextColor3=cfg.ui_sub, TextSize=10, Font=Enum.Font.Gotham,
        TextWrapped=true, TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Top,
    }, p)
end

-- ── PAGE: FERRAMENTAS ─────────────────────────────────────────
do
    local p = pages["Ferramentas"]
    sec(p, "PERFORMANCE")

    local function perf_card(par, title_)
        local card = mi("Frame", {
            Size=UDim2.new(1,0,0,52),
            BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0,
        }, par)
        mi("UICorner", {CornerRadius=UDim.new(0,6)}, card)
        mi("TextLabel", {
            Size=UDim2.new(1,0,0,22), Position=UDim2.new(0,10,0,4),
            BackgroundTransparency=1, Text=title_, TextColor3=cfg.ui_sub,
            TextSize=11, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left,
        }, card)
        return mi("TextLabel", {
            Size=UDim2.new(1,-10,0,26), Position=UDim2.new(0,10,0,22),
            BackgroundTransparency=1, Text="--", TextColor3=cfg.ui_text,
            TextSize=20, Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Left,
        }, card)
    end

    local fps_big  = perf_card(p, "FPS em tempo real")
    local ping_big = perf_card(p, "Ping (ms)")

    local cnt, last_t = 0, tick()
    conn("fps_hb", RunService.Heartbeat:Connect(function()
        cnt += 1
        local now = tick()
        if now - last_t >= 1 then
            local fps_v  = math.floor(cnt / (now - last_t) + 0.5)
            local ping_v = 0
            pcall(function()
                ping_v = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
            end)
            fps_big.Text   = fps_v.." FPS"
            ping_big.Text  = ping_v.." ms"
            fps_lbl.Text   = "FPS: "..fps_v
            ping_lbl.Text  = "PING: "..ping_v.."ms"
            fps_big.TextColor3  = fps_v<30  and Color3.fromRGB(220,60,60)
                                or fps_v<60  and Color3.fromRGB(220,180,50)
                                or Color3.fromRGB(50,220,80)
            ping_big.TextColor3 = ping_v>150 and Color3.fromRGB(220,60,60)
                                or ping_v>80  and Color3.fromRGB(220,180,50)
                                or Color3.fromRGB(50,220,80)
            cnt=0; last_t=now
        end
    end))

    -- ── TECLA DE TOGGLE ──────────────────────────────────────
    sec(p, "TECLA DE TOGGLE")

    local tgl_lbl_row = mi("Frame", {
        Size=UDim2.new(1,0,0,30),
        BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0,
    }, p)
    mi("UICorner", {CornerRadius=UDim.new(0,6)}, tgl_lbl_row)
    mi("TextLabel", {
        Size=UDim2.new(0.5,0,1,0), Position=UDim2.new(0,10,0,0),
        BackgroundTransparency=1, Text="Teclas ativas", TextColor3=cfg.ui_sub,
        TextSize=11, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left,
    }, tgl_lbl_row)
    local tgl_cur_lbl = mi("TextLabel", {
        Size=UDim2.new(0.5,-10,1,0), Position=UDim2.new(0.5,0,0,0),
        BackgroundTransparency=1, Text="RightShift", TextColor3=cfg.ui_text,
        TextSize=11, Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Right,
    }, tgl_lbl_row)

    -- opções de tecla disponíveis (multi-select: pode combinar várias)
    local TOGGLE_KEY_OPTIONS = {
        { label="RightShift",   val=Enum.KeyCode.RightShift },
        { label="LeftAlt",      val=Enum.KeyCode.LeftAlt },
        { label="RightAlt",     val=Enum.KeyCode.RightAlt },
        { label="CapsLock",     val=Enum.KeyCode.CapsLock },
        { label="Insert",       val=Enum.KeyCode.Insert },
        { label="Home",         val=Enum.KeyCode.Home },
        { label="Delete",       val=Enum.KeyCode.Delete },
        { label="End",          val=Enum.KeyCode.End },
        { label="F1",           val=Enum.KeyCode.F1 },
        { label="F2",           val=Enum.KeyCode.F2 },
        { label="F3",           val=Enum.KeyCode.F3 },
        { label="F4",           val=Enum.KeyCode.F4 },
        { label="Z",            val=Enum.KeyCode.Z },
        { label="X",            val=Enum.KeyCode.X },
        { label="P",            val=Enum.KeyCode.P },
    }

    local function refresh_tgl_label()
        local names = {}
        for _, kc in ipairs(cfg.toggle_keys) do
            for _, opt in ipairs(TOGGLE_KEY_OPTIONS) do
                if opt.val == kc then names[#names+1] = opt.label; break end
            end
        end
        tgl_cur_lbl.Text = #names > 0 and table.concat(names, " + ") or "(nenhuma)"
    end

    local tgl_key_btns = {}
    local function is_tgl_active(kc)
        for _, k in ipairs(cfg.toggle_keys) do
            if k == kc then return true end
        end
        return false
    end
    local function set_tgl_key_visual(entry)
        local active = is_tgl_active(entry.opt.val)
        tw(entry.btn, {
            BackgroundColor3 = active and cfg.ui_accent or Color3.fromRGB(25,25,25),
            BackgroundTransparency = active and 0.1 or 0,
        }, 0.12)
    end
    theme_fns[#theme_fns+1] = function()
        for _, entry in ipairs(tgl_key_btns) do
            if is_tgl_active(entry.opt.val) then
                entry.btn.BackgroundColor3 = cfg.ui_accent
            end
        end
    end
    local function toggle_tgl_key(opt)
        for i, kc in ipairs(cfg.toggle_keys) do
            if kc == opt.val then
                table.remove(cfg.toggle_keys, i)
                for _, entry in ipairs(tgl_key_btns) do set_tgl_key_visual(entry) end
                refresh_tgl_label()
                if getgenv().TC_UPDATE_TOGGLE_LABEL then getgenv().TC_UPDATE_TOGGLE_LABEL() end
                return
            end
        end
        cfg.toggle_keys[#cfg.toggle_keys+1] = opt.val
        for _, entry in ipairs(tgl_key_btns) do set_tgl_key_visual(entry) end
        refresh_tgl_label()
        if getgenv().TC_UPDATE_TOGGLE_LABEL then getgenv().TC_UPDATE_TOGGLE_LABEL() end
    end

    local tgl_grid = mi("Frame", {
        Size=UDim2.new(1,0,0,0), BackgroundTransparency=1,
        AutomaticSize=Enum.AutomaticSize.Y,
    }, p)
    mi("UIGridLayout", {
        CellSize=UDim2.new(0.5,-4,0,30),
        CellPadding=UDim2.new(0,4,0,4),
        SortOrder=Enum.SortOrder.LayoutOrder,
        HorizontalAlignment=Enum.HorizontalAlignment.Left,
    }, tgl_grid)

    for i, opt in ipairs(TOGGLE_KEY_OPTIONS) do
        local btn = mi("TextButton", {
            LayoutOrder=i,
            BackgroundColor3=Color3.fromRGB(25,25,25), BorderSizePixel=0,
            Text=opt.label, TextColor3=cfg.ui_text,
            TextSize=11, Font=Enum.Font.Gotham, AutoButtonColor=false,
        }, tgl_grid)
        mi("UICorner", {CornerRadius=UDim.new(0,6)}, btn)
        local entry = {btn=btn, opt=opt}
        tgl_key_btns[#tgl_key_btns+1] = entry
        btn.MouseButton1Click:Connect(function() toggle_tgl_key(opt) end)
        btn.MouseEnter:Connect(function()
            if not is_tgl_active(opt.val) then tw(btn,{BackgroundTransparency=0.4},0.1) end
        end)
        btn.MouseLeave:Connect(function()
            if not is_tgl_active(opt.val) then tw(btn,{BackgroundTransparency=0},0.1) end
        end)
    end
    -- destaca o default (RightShift)
    for _, entry in ipairs(tgl_key_btns) do set_tgl_key_visual(entry) end

    sec(p, "MISC")
    make_toggle(p, "No Clip", false, function(v)
        if v then
            conn("noclip", RunService.Stepped:Connect(function()
                local char = lp.Character
                if not char then return end
                for _, pt in ipairs(char:GetDescendants()) do
                    if pt:IsA("BasePart") then pt.CanCollide=false end
                end
            end))
        else
            if connections["noclip"..CONN_TAG] then
                connections["noclip"..CONN_TAG]:Disconnect()
                connections["noclip"..CONN_TAG]=nil
            end
        end
    end)

    sec(p, "PERSONALIZAÇÃO")

    local default_accent = Color3.fromRGB(180,20,20)
    local V_MIN = 0.25
    local hh, ss, vv = Color3.toHSV(cfg.ui_accent)
    vv = math.max(vv, V_MIN)

    local function hexstr(c)
        return string.format("#%02X%02X%02X",
            math.floor(c.R*255+0.5), math.floor(c.G*255+0.5), math.floor(c.B*255+0.5))
    end

    local prev = mi("Frame", {
        Size=UDim2.new(1,0,0,34),
        BackgroundColor3=Color3.fromRGB(20,20,20), BorderSizePixel=0,
    }, p)
    mi("UICorner", {CornerRadius=UDim.new(0,6)}, prev)
    mi("TextLabel", {
        Size=UDim2.new(0.5,0,1,0), Position=UDim2.new(0,10,0,0),
        BackgroundTransparency=1, Text="Cor do painel", TextColor3=cfg.ui_text,
        TextSize=12, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Left,
    }, prev)
    local hex_lbl = mi("TextLabel", {
        Size=UDim2.new(0,70,1,0), Position=UDim2.new(1,-120,0,0),
        BackgroundTransparency=1, Text=hexstr(cfg.ui_accent), TextColor3=cfg.ui_sub,
        TextSize=11, Font=Enum.Font.Gotham, TextXAlignment=Enum.TextXAlignment.Right,
    }, prev)
    local swatch = mi("Frame", {
        Size=UDim2.new(0,30,0,18), Position=UDim2.new(1,-40,0.5,-9),
        BackgroundColor3=cfg.ui_accent, BorderSizePixel=0,
    }, prev)
    mi("UICorner", {CornerRadius=UDim.new(0,4)}, swatch)
    reg(swatch, "BackgroundColor3")
    theme_fns[#theme_fns+1] = function() hex_lbl.Text = hexstr(cfg.ui_accent) end

    local bar_h, bar_s, bar_v
    local function seq2(c0, c1) return ColorSequence.new(c0, c1) end
    local function refresh_bars()
        bar_s.set_seq(seq2(Color3.fromHSV(hh,0,vv), Color3.fromHSV(hh,1,vv)))
        bar_v.set_seq(seq2(Color3.fromHSV(hh,ss,V_MIN), Color3.fromHSV(hh,ss,1)))
    end
    local function push()
        apply_accent(Color3.fromHSV(hh, ss, vv))
        refresh_bars()
        save_theme()
    end

    local hue_pts = {}
    for k = 0, 6 do
        hue_pts[#hue_pts+1] = ColorSequenceKeypoint.new(k/6, Color3.fromHSV(k/6, 1, 1))
    end
    bar_h = make_gradient_bar(p, "Matiz", hh, ColorSequence.new(hue_pts),
        function(t_) hh = t_; push() end)
    bar_s = make_gradient_bar(p, "Saturação", ss,
        seq2(Color3.fromHSV(hh,0,vv), Color3.fromHSV(hh,1,vv)),
        function(t_) ss = t_; push() end)
    bar_v = make_gradient_bar(p, "Brilho", (vv-V_MIN)/(1-V_MIN),
        seq2(Color3.fromHSV(hh,ss,V_MIN), Color3.fromHSV(hh,ss,1)),
        function(t_) vv = V_MIN + (1-V_MIN)*t_; push() end)

    local presets = {
        Color3.fromRGB(180,20,20),   Color3.fromRGB(235,120,30), Color3.fromRGB(60,190,90),
        Color3.fromRGB(40,190,210),  Color3.fromRGB(60,110,230), Color3.fromRGB(140,70,220),
        Color3.fromRGB(230,70,160),
    }
    local prow = mi("Frame", {Size=UDim2.new(1,0,0,36), BackgroundTransparency=1}, p)
    mi("UIListLayout", {
        FillDirection=Enum.FillDirection.Horizontal,
        HorizontalAlignment=Enum.HorizontalAlignment.Left,
        VerticalAlignment=Enum.VerticalAlignment.Center,
        Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder,
    }, prow)
    local function set_color(c)
        hh, ss, vv = Color3.toHSV(c)
        vv = math.max(vv, V_MIN)
        bar_h.set_t(hh); bar_s.set_t(ss); bar_v.set_t((vv-V_MIN)/(1-V_MIN))
        push()
    end
    for i, c in ipairs(presets) do
        local b = mi("TextButton", {
            LayoutOrder=i, Size=UDim2.new(0,30,0,30), BackgroundColor3=c,
            BorderSizePixel=0, Text="", AutoButtonColor=false,
        }, prow)
        mi("UICorner", {CornerRadius=UDim.new(0,6)}, b)
        mi("UIStroke", {Color=Color3.fromRGB(45,45,45), Thickness=1}, b)
        b.MouseButton1Click:Connect(function() set_color(c) end)
    end

    make_btn(p, "Restaurar cor padrão", Color3.fromRGB(25,25,25), function()
        set_color(default_accent)
    end)

    refresh_bars()
end

-- ── PAGE: DESTRUCT ────────────────────────────────────────────
do
    local p = pages["Destruct"]
    mi("Frame", {Size=UDim2.new(1,0,0,60), BackgroundTransparency=1}, p)
    mi("TextLabel", {
        Size=UDim2.new(1,0,0,36), BackgroundTransparency=1,
        Text="Fecha a interface e limpa\ntodos os eventos e drawings.",
        TextColor3=cfg.ui_sub, TextSize=11, Font=Enum.Font.Gotham,
        TextXAlignment=Enum.TextXAlignment.Center,
    }, p)
    mi("Frame", {Size=UDim2.new(1,0,0,12), BackgroundTransparency=1}, p)

    local dbtn = mi("TextButton", {
        Size=UDim2.new(1,0,0,48), BackgroundColor3=cfg.ui_accent,
        BackgroundTransparency=0.15, BorderSizePixel=0,
        Text="⬛  DESTRUCT", TextColor3=Color3.new(1,1,1),
        TextSize=15, Font=Enum.Font.GothamBold, AutoButtonColor=false,
    }, p)
    mi("UICorner", {CornerRadius=UDim.new(0,8)}, dbtn)
    reg(dbtn, "BackgroundColor3")
    reg(mi("UIStroke", {Color=cfg.ui_accent, Thickness=1}, dbtn), "Color")

    local pu = true
    conn("pulse", RunService.Heartbeat:Connect(function(dt)
        local cur = dbtn.BackgroundTransparency
        if pu then
            dbtn.BackgroundTransparency = math.min(cur+dt*0.5, 0.5)
            if dbtn.BackgroundTransparency >= 0.5 then pu=false end
        else
            dbtn.BackgroundTransparency = math.max(cur-dt*0.5, 0.1)
            if dbtn.BackgroundTransparency <= 0.1 then pu=true end
        end
    end))
    dbtn.MouseEnter:Connect(function()
        tw(dbtn,{BackgroundColor3=cfg.ui_accent:Lerp(Color3.new(1,1,1), 0.25), BackgroundTransparency=0},0.15)
    end)
    dbtn.MouseLeave:Connect(function()
        tw(dbtn,{BackgroundColor3=cfg.ui_accent, BackgroundTransparency=0.15},0.15)
    end)
    dbtn.MouseButton1Click:Connect(function()
        local bye_gui = Instance.new("ScreenGui")
        bye_gui.Name = GUI_NAME.."_bye"
        bye_gui.ResetOnSpawn = false
        bye_gui.IgnoreGuiInset = true
        bye_gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        bye_gui.DisplayOrder = 9999
        bye_gui.Parent = lp:WaitForChild("PlayerGui")

        local bg = Instance.new("Frame")
        bg.Size = UDim2.new(1,0,1,0)
        bg.BackgroundColor3 = Color3.new(0,0,0)
        bg.BackgroundTransparency = 1
        bg.BorderSizePixel = 0
        bg.Parent = bye_gui

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1,0,0,80)
        lbl.Position = UDim2.new(0,0,0.5,-80)
        lbl.BackgroundTransparency = 1
        lbl.Text = "BYE BYE"
        lbl.TextColor3 = cfg.ui_accent
        lbl.TextTransparency = 1
        lbl.TextSize = 72
        lbl.Font = Enum.Font.GothamBold
        lbl.TextXAlignment = Enum.TextXAlignment.Center
        lbl.Parent = bg

        local lbl2 = Instance.new("TextLabel")
        lbl2.Size = UDim2.new(1,0,0,40)
        lbl2.Position = UDim2.new(0,0,0.5,10)
        lbl2.BackgroundTransparency = 1
        lbl2.Text = lp.DisplayName
        lbl2.TextColor3 = Color3.new(1,1,1)
        lbl2.TextTransparency = 1
        lbl2.TextSize = 28
        lbl2.Font = Enum.Font.Gotham
        lbl2.TextXAlignment = Enum.TextXAlignment.Center
        lbl2.Parent = bg

        local ts = game:GetService("TweenService")
        local ease = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

        ts:Create(bg,  TweenInfo.new(0.3), {BackgroundTransparency=0.4}):Play()
        ts:Create(lbl, ease, {TextTransparency=0}):Play()
        task.delay(0.15, function()
            ts:Create(lbl2, ease, {TextTransparency=0.2}):Play()
        end)

        lbl.TextSize = 90
        ts:Create(lbl, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            {TextSize=72}):Play()

        task.delay(1.1, function()
            ts:Create(bg,  TweenInfo.new(0.35), {BackgroundTransparency=1}):Play()
            ts:Create(lbl, TweenInfo.new(0.35), {TextTransparency=1}):Play()
            ts:Create(lbl2,TweenInfo.new(0.35), {TextTransparency=1}):Play()
            task.delay(0.4, function()
                pcall(function() bye_gui:Destroy() end)
                getgenv().TC_DESTRUCT()
            end)
        end)
    end)
end

-- ── TAB SWITCHING ─────────────────────────────────────────────
local current_tab = nil
local tab_btns    = {}

local function switch_tab(name)
    if current_tab == name then return end
    if pages[current_tab] then pages[current_tab].Visible=false end
    pages[name].Visible = true
    current_tab = name
    for tab, btn in pairs(tab_btns) do
        local active = tab == name
        tw(btn, {
            BackgroundColor3=active and Color3.fromRGB(28,28,28) or Color3.fromRGB(14,14,14),
            BackgroundTransparency=active and 0 or 1,
        }, 0.15)
        btn.TextColor3 = active and Color3.new(1,1,1)
            or (tab=="Destruct" and cfg.ui_accent or cfg.ui_sub)
    end
end

for i, name in ipairs(TABS) do
    local is_d = name=="Destruct"
    local btn  = mi("TextButton", {
        LayoutOrder=i, Size=UDim2.new(1,-16,0,34),
        BackgroundColor3=Color3.fromRGB(14,14,14), BackgroundTransparency=1,
        BorderSizePixel=0, Text=name,
        TextColor3=is_d and cfg.ui_accent or cfg.ui_sub,
        TextSize=12, Font=Enum.Font.GothamBold, AutoButtonColor=false,
    }, sidebar)
    mi("UICorner", {CornerRadius=UDim.new(0,6)}, btn)
    btn.MouseEnter:Connect(function()
        if current_tab~=name then tw(btn,{TextColor3=cfg.ui_text},0.1) end
    end)
    btn.MouseLeave:Connect(function()
        if current_tab~=name then
            tw(btn,{TextColor3=is_d and cfg.ui_accent or cfg.ui_sub},0.1)
        end
    end)
    btn.MouseButton1Click:Connect(function() switch_tab(name) end)
    tab_btns[name] = btn
    if is_d then
        theme_fns[#theme_fns+1] = function()
            if current_tab ~= name then btn.TextColor3 = cfg.ui_accent end
        end
    end
end

switch_tab("Início")

-- ── TOGGLE DA GUI + CURSOR ────────────────────────────────────
local OPEN_SIZE   = UDim2.new(0, 560, 0, 420)
local gui_open    = true
local gui_busy    = false
local saved_pos   = main.Position
local last_toggle = 0

local modal = mi("TextButton", {
    Size=UDim2.new(1,0,1,0), BackgroundTransparency=1, Text="",
    AutoButtonColor=false, Modal=false, Visible=false, ZIndex=1,
}, sg)

local cur_gui = mi("ScreenGui", {
    Name=GUI_NAME.."c",
    ResetOnSpawn=false,
    IgnoreGuiInset=true,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    DisplayOrder=1000,
}, lp:WaitForChild("PlayerGui"))
local cur_root = mi("Frame", {
    Size=UDim2.new(0,0,0,0), BackgroundTransparency=1,
    BorderSizePixel=0, Visible=false,
}, cur_gui)

do
    local poly = {{0,0},{0,16},{3.5,12.5},{6.5,19},{9,18},{6,11.5},{11,11.5}}
    local GW, GH = 13, 20

    local function inside(x, y)
        local c = false
        local n = #poly
        for i = 1, n do
            local a, b = poly[i], poly[i % n + 1]
            if (a[2] > y) ~= (b[2] > y) then
                if x < (b[1]-a[1]) * (y-a[2]) / (b[2]-a[2]) + a[1] then c = not c end
            end
        end
        return c
    end

    local mask = {}
    for y = 0, GH-1 do
        mask[y] = {}
        for x = 0, GW-1 do
            local n = 0
            for _, sx in ipairs({0.25, 0.75}) do
                for _, sy in ipairs({0.25, 0.75}) do
                    if inside(x + sx, y + sy) then n += 1 end
                end
            end
            mask[y][x] = n >= 2
        end
    end
    mask[0][0] = true

    local function m(x, y) return mask[y] ~= nil and mask[y][x] == true end
    local function cell(x, y)
        if m(x, y) then return 2 end
        for dx = -1, 1 do
            for dy = -1, 1 do
                if m(x+dx, y+dy) then return 1 end
            end
        end
        return 0
    end

    local FILL = Color3.new(0,0,0)
    for y = -1, GH do
        local x = -1
        while x <= GW do
            local kind = cell(x, y)
            local x2 = x
            while x2 + 1 <= GW and cell(x2 + 1, y) == kind do x2 += 1 end
            if kind ~= 0 then
                local f = mi("Frame", {
                    Position=UDim2.fromOffset(x, y),
                    Size=UDim2.fromOffset(x2 - x + 1, 1),
                    BackgroundColor3 = (kind == 2) and FILL or cfg.ui_accent,
                    BorderSizePixel=0, ZIndex=kind,
                }, cur_root)
                if kind == 1 then reg(f, "BackgroundColor3") end
            end
            x = x2 + 1
        end
    end
end

local function draw_cursor(show)
    cur_root.Visible = show
    if show then
        local m = UserInputService:GetMouseLocation()
        cur_root.Position = UDim2.fromOffset(m.X, m.Y)
    end
end

local CAS       = game:GetService("ContextActionService")
local SINK_NAME = "tc_sink_"..CONN_TAG
local function sink_fn() return Enum.ContextActionResult.Sink end

local cursor_held = false
local prev_icon   = true

local function cursor_release()
    draw_cursor(false)
    if not cursor_held then return end
    cursor_held   = false
    modal.Modal   = false
    modal.Visible = false
    pcall(function() CAS:UnbindAction(SINK_NAME) end)
    UserInputService.MouseIconEnabled = prev_icon
end

local function cursor_hold()
    if not cursor_held then
        cursor_held = true
        prev_icon   = UserInputService.MouseIconEnabled
        pcall(function()
            CAS:BindActionAtPriority(SINK_NAME, sink_fn, false, 9999,
                Enum.UserInputType.MouseButton1,
                Enum.UserInputType.MouseButton2,
                Enum.UserInputType.MouseButton3)
        end)
    end
    modal.Visible = true
    modal.Modal   = true
    UserInputService.MouseIconEnabled = false
    UserInputService.MouseBehavior    = Enum.MouseBehavior.Default
    draw_cursor(true)
end

cleanups[#cleanups+1] = function() cursor_release() end

local function set_gui(state)
    if gui_busy or state == gui_open then return end
    gui_busy = true
    gui_open = state
    task.delay(0.32, function() gui_busy = false end)

    if state then
        main.Visible = true
        tw(main, {Size = OPEN_SIZE, Position = saved_pos},
            0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    else
        cursor_release()
        saved_pos = main.Position
        local center = UDim2.new(
            saved_pos.X.Scale, saved_pos.X.Offset + OPEN_SIZE.X.Offset / 2,
            saved_pos.Y.Scale, saved_pos.Y.Offset + OPEN_SIZE.Y.Offset / 2
        )
        tw(main, {Size = UDim2.new(0, 0, 0, 0), Position = center},
            0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        task.delay(0.26, function()
            if not gui_open then main.Visible = false end
        end)
    end
end

local function try_toggle()
    if UserInputService:GetFocusedTextBox() then return end
    local now = os.clock()
    if now - last_toggle < 0.35 then return end
    last_toggle = now
    set_gui(not gui_open)
end

conn("toggle_key", UserInputService.InputBegan:Connect(function(inp)
    for _, kc in ipairs(cfg.toggle_keys) do
        if inp.KeyCode == kc then try_toggle(); break end
    end
end))

-- ── v8.8: TOGGLE DO AIMBOT POR TECLA DEDICADA ──────────────────
-- liga/desliga cfg.aim_enabled direto, sem abrir o painel e sem mexer nas toggles.
-- sincroniza com os toggles "Aimbot" (Início + aba Aimbot) via toggle_set("aim", v)
-- pra manter o visual do painel coerente se o usuário abrir depois.
local last_aim_toggle = 0
local function try_aim_toggle()
    if UserInputService:GetFocusedTextBox() then return end
    local now = os.clock()
    if now - last_aim_toggle < 0.25 then return end
    last_aim_toggle = now
    cfg.aim_enabled = not cfg.aim_enabled
    update_fov_circle()
    toggle_set("aim", cfg.aim_enabled)
end

conn("aim_toggle_key", UserInputService.InputBegan:Connect(function(inp)
    for _, kc in ipairs(cfg.aim_toggle_keys) do
        if inp.KeyCode == kc then try_aim_toggle(); break end
    end
end))

local STEP_NAME = "tc_"..CONN_TAG
local prev_toggle_down = false
RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Last.Value + 1, function()
    local down = false
    for _, kc in ipairs(cfg.toggle_keys) do
        if UserInputService:IsKeyDown(kc) then down = true; break end
    end
    if down and not prev_toggle_down then try_toggle() end
    prev_toggle_down = down

    if gui_open and main.Visible then cursor_hold() else cursor_release() end
end)
conn("cursor_step", {Disconnect = function() RunService:UnbindFromRenderStep(STEP_NAME) end})

-- ── RADAR PLAYER ──────────────────────────────────────────────
-- ScreenGui próprio (DisplayOrder 10, acima do painel), pontos em Frames reaproveitados
-- por jogador. Desligado = Visible=false e update_radar() retorna na primeira linha.
-- Projeção: rel = pos_alvo - minha_pos; x = rel·right, y = rel·forward (frente = topo).
-- Com "Girar com a câmera" desligado, o norte (-Z) fica no topo.
-- Arraste o radar com o painel aberto para mover.
local radar_update = function() end   -- substituído abaixo; o loop principal chama por aqui

do
    local RADAR_DIR_LEN = 9
    local pool = {}

    local vp0 = cam.ViewportSize
    local rg = mi("ScreenGui", {
        Name=GUI_NAME.."_r", ResetOnSpawn=false, IgnoreGuiInset=true,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling, DisplayOrder=10,
    }, lp:WaitForChild("PlayerGui"))

    local S0 = cfg.radar_size
    local rf = mi("Frame", {
        Name="Radar",
        Size=UDim2.fromOffset(S0, S0),
        Position=UDim2.fromOffset(math.max(vp0.X - S0 - 20, 0), 60),
        BackgroundColor3=cfg.radar_bg,
        BackgroundTransparency=1 - cfg.radar_bg_op,
        BorderSizePixel=0, Visible=false,
    }, rg)
    local corner = mi("UICorner", {CornerRadius=UDim.new(1,0)}, rf)
    reg(mi("UIStroke", {Color=cfg.ui_accent, Thickness=1.5, Transparency=0.2}, rf), "Color")

    -- guias: anel intermediário + cruz
    local ring = mi("Frame", {
        AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.new(0.5,0,0.5,0),
        Size=UDim2.new(0.5,0,0.5,0), BackgroundTransparency=1, BorderSizePixel=0,
    }, rf)
    local ring_corner = mi("UICorner", {CornerRadius=UDim.new(1,0)}, ring)
    mi("UIStroke", {Color=Color3.fromRGB(90,90,90), Thickness=1, Transparency=0.6}, ring)
    mi("Frame", {
        AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.new(0.5,0,0.5,0),
        Size=UDim2.new(0,1,1,-6), BackgroundColor3=Color3.fromRGB(90,90,90),
        BackgroundTransparency=0.7, BorderSizePixel=0,
    }, rf)
    mi("Frame", {
        AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.new(0.5,0,0.5,0),
        Size=UDim2.new(1,-6,0,1), BackgroundColor3=Color3.fromRGB(90,90,90),
        BackgroundTransparency=0.7, BorderSizePixel=0,
    }, rf)

    -- ícone central (você) + direção da câmera
    local self_dot = mi("Frame", {
        AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.new(0.5,0,0.5,0),
        Size=UDim2.fromOffset(8,8), BackgroundColor3=cfg.radar_self,
        BorderSizePixel=0, ZIndex=3,
    }, rf)
    mi("UICorner", {CornerRadius=UDim.new(1,0)}, self_dot)
    local self_line = mi("Frame", {
        AnchorPoint=Vector2.new(0.5,0.5), Size=UDim2.fromOffset(2, RADAR_DIR_LEN+2),
        BackgroundColor3=cfg.radar_self, BorderSizePixel=0, ZIndex=3,
    }, rf)

    local function apply_style()
        local S = cfg.radar_size
        rf.Size = UDim2.fromOffset(S, S)
        rf.BackgroundColor3 = cfg.radar_bg
        rf.BackgroundTransparency = cfg.radar_bg_clear and 1 or (1 - cfg.radar_bg_op)
        corner.CornerRadius      = cfg.radar_circular and UDim.new(1,0) or UDim.new(0,6)
        ring_corner.CornerRadius = cfg.radar_circular and UDim.new(1,0) or UDim.new(0,4)
        self_dot.BackgroundColor3  = cfg.radar_self
        self_line.BackgroundColor3 = cfg.radar_self
        -- mantém o radar dentro da tela depois de redimensionar
        local vp = cam.ViewportSize
        local pos = rf.Position
        rf.Position = UDim2.fromOffset(
            math.clamp(pos.X.Offset, 0, math.max(vp.X - S, 0)),
            math.clamp(pos.Y.Offset, 0, math.max(vp.Y - S, 0)))
    end

    -- ── pool de pontos ───────────────────────────────────────
    local function alloc(pl)
        local e = {}
        e.dot = mi("Frame", {
            AnchorPoint=Vector2.new(0.5,0.5), Size=UDim2.fromOffset(6,6),
            BorderSizePixel=0, Visible=false, ZIndex=2,
        }, rf)
        mi("UICorner", {CornerRadius=UDim.new(1,0)}, e.dot)
        e.line = mi("Frame", {
            AnchorPoint=Vector2.new(0.5,0.5), Size=UDim2.fromOffset(2, RADAR_DIR_LEN),
            BorderSizePixel=0, Visible=false, ZIndex=2,
        }, rf)
        e.name = mi("TextLabel", {
            AnchorPoint=Vector2.new(0.5,0), Size=UDim2.fromOffset(110,11),
            BackgroundTransparency=1, TextSize=9, Font=Enum.Font.Gotham,
            TextColor3=cfg.ui_text, TextStrokeTransparency=0.5,
            Visible=false, ZIndex=4,
        }, rf)
        e.hgt = mi("TextLabel", {
            AnchorPoint=Vector2.new(0.5,0.5), Size=UDim2.fromOffset(10,10),
            BackgroundTransparency=1, TextSize=8, Font=Enum.Font.GothamBold,
            TextStrokeTransparency=0.5, Visible=false, ZIndex=4,
        }, rf)
        pool[pl] = e
        return e
    end
    local function hide(e)
        e.dot.Visible=false; e.line.Visible=false
        e.name.Visible=false; e.hgt.Visible=false
    end
    local function free(pl)
        local e = pool[pl]; if not e then return end
        for _, k in ipairs({"dot","line","name","hgt"}) do pcall(function() e[k]:Destroy() end) end
        pool[pl] = nil
    end
    conn("radar_leave", Players.PlayerRemoving:Connect(free))

    local function set_enabled(v)
        cfg.radar_enabled = v
        rf.Visible = v
        if not v then for _, e in pairs(pool) do hide(e) end end
    end

    -- ── update (chamado todo frame pelo loop principal) ──────
    radar_update = function()
        if not cfg.radar_enabled then return end

        local S      = cfg.radar_size
        local half   = S / 2
        local lim    = half - 7
        local lr     = get_root(lp.Character)
        local origin = lr and lr.Position or cam.CFrame.Position

        local fwd
        if cfg.radar_rotate then
            local l = cam.CFrame.LookVector
            fwd = Vector3.new(l.X, 0, l.Z)
            if fwd.Magnitude < 0.05 then          -- olhando pra cima/baixo: usa o UpVector
                local u = cam.CFrame.UpVector
                fwd = Vector3.new(u.X, 0, u.Z)
            end
            fwd = fwd.Magnitude > 0.001 and fwd.Unit or Vector3.new(0, 0, -1)
        else
            fwd = Vector3.new(0, 0, -1)
        end
        local right = Vector3.new(-fwd.Z, 0, fwd.X)

        local eff    = cfg.radar_range / math.max(cfg.radar_zoom, 0.05)
        local scale  = lim / eff
        local dot_t  = 1 - cfg.radar_dot_op

        -- ícone central: aponta para onde a câmera olha
        do
            local cl = cam.CFrame.LookVector
            local a  = math.atan2(cl:Dot(right), cl:Dot(fwd))
            local L  = RADAR_DIR_LEN + 2
            self_line.Rotation = math.deg(a)
            self_line.Position = UDim2.fromOffset(half + math.sin(a) * L / 2, half - math.cos(a) * L / 2)
            self_dot.BackgroundTransparency  = dot_t
            self_line.BackgroundTransparency = dot_t
        end

        for _, pl in ipairs(Players:GetPlayers()) do
            if pl == lp then continue end
            local e    = pool[pl]
            local char = pl.Character
            local root = char and (get_root(char) or char.PrimaryPart)
            local hum  = char and get_hum(char)
            local ally = lp.Team ~= nil and pl.Team == lp.Team

            if not root or not char_is_alive(char, hum) or (ally and not cfg.radar_show_allies) then
                if e then hide(e) end
                continue
            end
            e = e or alloc(pl)

            local rel = root.Position - origin
            local px  =  rel:Dot(right) * scale
            local py  = -rel:Dot(fwd)   * scale

            local out = false
            if cfg.radar_circular then
                local m = math.sqrt(px*px + py*py)
                if m > lim then
                    out = true
                    if cfg.radar_clamp then px, py = px / m * lim, py / m * lim end
                end
            else
                local m = math.max(math.abs(px), math.abs(py))
                if m > lim then
                    out = true
                    if cfg.radar_clamp then px, py = px / m * lim, py / m * lim end
                end
            end
            if out and not cfg.radar_clamp then hide(e); continue end

            local col  = ally and cfg.radar_ally or cfg.radar_enemy
            local tr   = out and math.min(dot_t + 0.45, 1) or dot_t
            local cx, cy = half + px, half + py

            e.dot.Position = UDim2.fromOffset(cx, cy)
            e.dot.BackgroundColor3 = col
            e.dot.BackgroundTransparency = tr
            e.dot.Visible = true

            -- direção para onde o jogador está olhando
            if cfg.radar_dir and not out then
                local lv = root.CFrame.LookVector
                local a  = math.atan2(lv:Dot(right), lv:Dot(fwd))
                local L  = RADAR_DIR_LEN
                e.line.Rotation = math.deg(a)
                e.line.Position = UDim2.fromOffset(cx + math.sin(a) * L / 2, cy - math.cos(a) * L / 2)
                e.line.BackgroundColor3 = col
                e.line.BackgroundTransparency = tr
                e.line.Visible = true
            else
                e.line.Visible = false
            end

            -- nome e/ou distância (distância 3D real, atualizada todo frame)
            local txt = ""
            if cfg.radar_names then txt = pl.DisplayName end
            if cfg.radar_dist then
                txt = (txt ~= "" and (txt.." ") or "")..string.format("%dm", math.floor(rel.Magnitude + 0.5))
            end
            if txt ~= "" then
                e.name.Text = txt
                e.name.Position = UDim2.fromOffset(cx, cy + 5)
                e.name.TextTransparency = tr
                e.name.Visible = true
            else
                e.name.Visible = false
            end

            -- indicador de altura: ▲ acima de você, ▼ abaixo
            if cfg.radar_height and math.abs(rel.Y) > cfg.radar_height_thr then
                e.hgt.Text = rel.Y > 0 and "▲" or "▼"
                e.hgt.Position = UDim2.fromOffset(cx + 8, cy - 5)
                e.hgt.TextColor3 = col
                e.hgt.TextTransparency = tr
                e.hgt.Visible = true
            else
                e.hgt.Visible = false
            end
        end
    end

    -- ── arrastar (só com o painel aberto) ────────────────────
    do
        local drag, ds, fs = false, nil, nil
        conn("rad_db", rf.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 and gui_open then
                drag = true; ds = inp.Position; fs = rf.Position
            end
        end))
        conn("rad_dc", UserInputService.InputChanged:Connect(function(inp)
            if drag and inp.UserInputType == Enum.UserInputType.MouseMovement then
                local d  = inp.Position - ds
                local vp = cam.ViewportSize
                local S  = cfg.radar_size
                rf.Position = UDim2.fromOffset(
                    math.clamp(fs.X.Offset + d.X, 0, math.max(vp.X - S, 0)),
                    math.clamp(fs.Y.Offset + d.Y, 0, math.max(vp.Y - S, 0)))
            end
        end))
        conn("rad_de", UserInputService.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 then drag = false end
        end))
    end

    cleanups[#cleanups+1] = function() set_enabled(false) end

    -- ── PAGE: RADAR ──────────────────────────────────────────
    local p = pages["Radar"]
    sec(p, "RADAR")
    make_toggle(p, "Ativar Radar", false, function(v) set_enabled(v) end)
    mi("TextLabel", {
        Size=UDim2.new(1,0,0,30), BackgroundTransparency=1,
        Text="Com o painel aberto, arraste o radar para qualquer lugar da tela.",
        TextColor3=cfg.ui_sub, TextSize=10, Font=Enum.Font.Gotham,
        TextWrapped=true, TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Top,
    }, p)
    make_btn(p, "Resetar posição", Color3.fromRGB(25,25,25), function()
        local vp = cam.ViewportSize
        rf.Position = UDim2.fromOffset(math.max(vp.X - cfg.radar_size - 20, 0), 60)
    end)

    sec(p, "FORMA E TAMANHO")
    make_toggle(p, "Formato circular (desligado = quadrado)", true, function(v)
        cfg.radar_circular = v; apply_style()
    end)
    make_slider(p, "Tamanho (px)", 100, 400, cfg.radar_size, "%d", function(v)
        cfg.radar_size = v; apply_style()
    end)
    make_slider(p, "Zoom", 25, 400, 100, "%d%%", function(v)
        cfg.radar_zoom = v / 100
    end)
    make_slider(p, "Alcance base (studs)", 50, 1000, cfg.radar_range, "%d", function(v)
        cfg.radar_range = v
    end)

    sec(p, "FUNDO E OPACIDADE")
    make_toggle(p, "Fundo transparente", false, function(v)
        cfg.radar_bg_clear = v; apply_style()
    end)
    make_slider(p, "Opacidade do fundo", 0, 100, math.floor(cfg.radar_bg_op * 100 + 0.5), "%d%%", function(v)
        cfg.radar_bg_op = v / 100; apply_style()
    end)
    make_slider(p, "Opacidade dos pontos", 20, 100, 100, "%d%%", function(v)
        cfg.radar_dot_op = v / 100
    end)

    sec(p, "INFORMAÇÕES")
    make_toggle(p, "Mostrar nomes",            true, function(v) cfg.radar_names  = v end)
    make_toggle(p, "Mostrar distância",        true, function(v) cfg.radar_dist   = v end)
    make_toggle(p, "Indicador de altura",      true, function(v) cfg.radar_height = v end)
    make_toggle(p, "Direção dos jogadores",    true, function(v) cfg.radar_dir    = v end)
    make_toggle(p, "Girar com a câmera",       true, function(v) cfg.radar_rotate = v end)
    make_toggle(p, "Mostrar aliados",          true, function(v) cfg.radar_show_allies = v end)
    make_toggle(p, "Fixar fora do alcance na borda", true, function(v) cfg.radar_clamp = v end)
    make_slider(p, "Limite de altura (studs)", 2, 40, cfg.radar_height_thr, "%d", function(v)
        cfg.radar_height_thr = v
    end)

    sec(p, "CORES")
    make_rgb_picker(p, "Fundo",         cfg.radar_bg,    function(c) cfg.radar_bg    = c; apply_style() end)
    make_rgb_picker(p, "Inimigos",      cfg.radar_enemy, function(c) cfg.radar_enemy = c end)
    make_rgb_picker(p, "Aliados",       cfg.radar_ally,  function(c) cfg.radar_ally  = c end)
    make_rgb_picker(p, "Ícone central", cfg.radar_self,  function(c) cfg.radar_self  = c; apply_style() end)

    apply_style()
end

-- ── MAIN LOOP ─────────────────────────────────────────────────
local LOOP_NAME = "tc_loop_"..CONN_TAG
RunService:BindToRenderStep(LOOP_NAME, Enum.RenderPriority.Last.Value + 2, function()
    -- ── AIMBOT ──────────────────────────────────────────────
    -- verifica botão configurável: mouse button ou tecla
    local aim_held = false
    if cfg.aim_enabled and not gui_open then
        if cfg.aim_is_key then
            aim_held = UserInputService:IsKeyDown(cfg.aim_key)
        else
            aim_held = UserInputService:IsMouseButtonPressed(cfg.aim_key)
        end
    end

    if aim_held then

        local _, sp = get_aim_target()
        if sp then
            local vp     = cam.ViewportSize
            local center = Vector2.new(vp.X/2, vp.Y/2)
            local now    = tick()
            local dt     = math.clamp(now - aim_last_t, 0.001, 0.05)
            aim_last_t   = now

            -- prediction: estima posição do alvo meio frame à frente
            local predicted = sp
            if cfg.aim_predict and aim_last_sp then
                local vel   = (sp - aim_last_sp) / dt   -- px/s na tela
                predicted   = sp + vel * dt * 0.5
            end
            aim_last_sp = sp

            local delta = predicted - center
            local dist  = delta.Magnitude

            if dist > 0.5 then
                -- curva de aceleração: longe do centro = pulo maior; perto = suave
                -- expoente cfg.aim_accel: 0.3=snap puro, 0.9=quase linear
                local t_norm = math.clamp(dist / cfg.aim_fov, 0, 1)
                local accel  = t_norm ^ cfg.aim_accel

                local step = delta.Unit * (dist * cfg.aim_smooth * accel)

                -- clamp anti-overshooting: nunca passa do alvo
                if step.Magnitude > dist then
                    step = delta   -- teletransporta direto se já está na última px
                end

                if mousemoverel then
                    mousemoverel(step.X, step.Y)
                end
            end
        else
            aim_last_sp = nil
            aim_last_t  = tick()
        end
    else
        -- reseta prediction quando solta o botão ou aim desligado
        aim_last_sp = nil
        aim_last_t  = tick()
    end

    update_esp()
    update_fov_circle()
    pcall(radar_update)
end)
conn("main_loop", {Disconnect = function() RunService:UnbindFromRenderStep(LOOP_NAME) end})

-- ── WELCOME SCREEN ───────────────────────────────────────────
do
    local wg = Instance.new("ScreenGui")
    wg.Name            = GUI_NAME.."_wc"
    wg.ResetOnSpawn    = false
    wg.IgnoreGuiInset  = true
    wg.ZIndexBehavior  = Enum.ZIndexBehavior.Sibling
    wg.DisplayOrder    = 9999
    wg.Parent          = lp:WaitForChild("PlayerGui")
    guis[#guis+1]      = wg

    local bg = Instance.new("Frame")
    bg.Size                 = UDim2.new(1,0,1,0)
    bg.BackgroundColor3     = Color3.new(0,0,0)
    bg.BackgroundTransparency = 1
    bg.BorderSizePixel      = 0
    bg.Parent               = wg

    -- "WELCOME"
    local wl = Instance.new("TextLabel")
    wl.Size               = UDim2.new(1,0,0,70)
    wl.Position           = UDim2.new(0,0,0.5,-85)
    wl.BackgroundTransparency = 1
    wl.Text               = "WELCOME"
    wl.TextColor3         = cfg.ui_accent
    wl.TextTransparency   = 1
    wl.TextSize           = 64
    wl.Font               = Enum.Font.GothamBold
    wl.TextXAlignment     = Enum.TextXAlignment.Center
    wl.Parent             = bg

    -- nome do jogador
    local nl = Instance.new("TextLabel")
    nl.Size               = UDim2.new(1,0,0,40)
    nl.Position           = UDim2.new(0,0,0.5,0)
    nl.BackgroundTransparency = 1
    nl.Text               = lp.DisplayName
    nl.TextColor3         = Color3.new(1,1,1)
    nl.TextTransparency   = 1
    nl.TextSize           = 32
    nl.Font               = Enum.Font.Gotham
    nl.TextXAlignment     = Enum.TextXAlignment.Center
    nl.Parent             = bg

    -- linha decorativa sob o nome
    local line = Instance.new("Frame")
    line.Size                 = UDim2.new(0,0,0,2)
    line.Position             = UDim2.new(0.5,0,0.5,46)
    line.AnchorPoint          = Vector2.new(0.5,0)
    line.BackgroundColor3     = cfg.ui_accent
    line.BorderSizePixel      = 0
    line.BackgroundTransparency = 0
    line.Parent               = bg

    local ts   = TweenService
    local ease = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    -- fade in fundo
    ts:Create(bg, TweenInfo.new(0.3), {BackgroundTransparency=0.45}):Play()

    -- bounce no título
    wl.TextSize = 80
    ts:Create(wl, ease, {TextTransparency=0, TextSize=64}):Play()

    -- nome aparece um pouco depois
    task.delay(0.18, function()
        ts:Create(nl, ease, {TextTransparency=0.1}):Play()
    end)

    -- linha expande
    task.delay(0.3, function()
        ts:Create(line, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {Size=UDim2.new(0,220,0,2)}):Play()
    end)

    -- hold 1.2s, então fade out e abre o painel
    task.delay(1.5, function()
        ts:Create(bg,   TweenInfo.new(0.35), {BackgroundTransparency=1}):Play()
        ts:Create(wl,   TweenInfo.new(0.35), {TextTransparency=1}):Play()
        ts:Create(nl,   TweenInfo.new(0.35), {TextTransparency=1}):Play()
        ts:Create(line, TweenInfo.new(0.25), {BackgroundTransparency=1}):Play()
        task.delay(0.38, function()
            pcall(function() wg:Destroy() end)
        end)
    end)
end

-- ── ABERTURA ANIMADA ──────────────────────────────────────────
main.Size     = UDim2.new(0,0,0,0)
main.Position = UDim2.new(0.5,0,0.5,0)
-- abre logo depois do welcome
task.delay(1.5, function()
    tw(main,
        {Size=UDim2.new(0,560,0,420), Position=UDim2.new(0.5,-280,0.5,-210)},
        0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end)
