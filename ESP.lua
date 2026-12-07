-- ╔══════════════════════════════════════════╗
-- ║          ESP — Rayfield UI               ║
-- ║  loadstring via sirius.menu/rayfield     ║
-- ╚══════════════════════════════════════════╝

local Players      = game:GetService("Players")
local CoreGui      = game:GetService("CoreGui")
local RunService   = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Camera       = workspace.CurrentCamera

-- ─── Load Rayfield ───────────────────────────────────────────────────────────
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

-- ─── Config (live-editable by sliders/toggles) ───────────────────────────────
local cfg = {
    enabled      = false,
    box          = true,
    name         = true,
    health       = true,
    distance     = true,
    tracer       = false,
    skeleton     = false,
    teamCheck    = false,   -- skip teammates when true
    maxDist      = 500,     -- studs
    transparency = 0.5,
    -- colors (Color3)
    colorEnemy   = Color3.fromRGB(255, 70,  70),
    colorTeam    = Color3.fromRGB(70,  180, 255),
    colorTracer  = Color3.fromRGB(255, 255, 255),
}

-- ─── Rayfield Window ─────────────────────────────────────────────────────────
local Window = Rayfield:CreateWindow({
    Name              = "ESP",
    LoadingTitle      = "ESP",
    LoadingSubtitle   = "by hazeexxxxx",
    ConfigurationSaving = { Enabled = false },
    KeySystem         = false,
})

-- ════════════════════════════════════════════
--  TAB 1 — Main
-- ════════════════════════════════════════════
local TabMain = Window:CreateTab("Main", "eye")

TabMain:CreateSection("Toggle")

TabMain:CreateToggle({
    Name         = "ESP Enable",
    CurrentValue = false,
    Flag         = "ESPEnabled",
    Callback     = function(v)
        cfg.enabled = v
        if not v then clearAll() end
    end,
})

TabMain:CreateSection("Features")

TabMain:CreateToggle({
    Name         = "Box ESP",
    CurrentValue = true,
    Flag         = "ESPBox",
    Callback     = function(v) cfg.box = v end,
})

TabMain:CreateToggle({
    Name         = "Name tag",
    CurrentValue = true,
    Flag         = "ESPName",
    Callback     = function(v) cfg.name = v end,
})

TabMain:CreateToggle({
    Name         = "Health bar",
    CurrentValue = true,
    Flag         = "ESPHealth",
    Callback     = function(v) cfg.health = v end,
})

TabMain:CreateToggle({
    Name         = "Distance",
    CurrentValue = true,
    Flag         = "ESPDist",
    Callback     = function(v) cfg.distance = v end,
})

TabMain:CreateToggle({
    Name         = "Tracer",
    CurrentValue = false,
    Flag         = "ESPTracer",
    Callback     = function(v) cfg.tracer = v end,
})

TabMain:CreateToggle({
    Name         = "Team check  (skip teammates)",
    CurrentValue = false,
    Flag         = "ESPTeam",
    Callback     = function(v) cfg.teamCheck = v end,
})

-- ════════════════════════════════════════════
--  TAB 2 — Settings
-- ════════════════════════════════════════════
local TabSettings = Window:CreateTab("Settings", "settings")

TabSettings:CreateSection("Render")

TabSettings:CreateSlider({
    Name         = "Box transparency",
    Range        = {0, 100},
    Increment    = 5,
    Suffix       = "%",
    CurrentValue = 50,
    Flag         = "ESPTransparency",
    Callback     = function(v) cfg.transparency = v / 100 end,
})

TabSettings:CreateSlider({
    Name         = "Max distance",
    Range        = {50, 1000},
    Increment    = 25,
    Suffix       = " st",
    CurrentValue = 500,
    Flag         = "ESPMaxDist",
    Callback     = function(v) cfg.maxDist = v end,
})

TabSettings:CreateSection("Color")

TabSettings:CreateColorPicker({
    Name         = "Enemy color",
    Color        = Color3.fromRGB(255, 70, 70),
    Flag         = "ESPColorEnemy",
    Callback     = function(v) cfg.colorEnemy = v end,
})

TabSettings:CreateColorPicker({
    Name         = "Team color",
    Color        = Color3.fromRGB(70, 180, 255),
    Flag         = "ESPColorTeam",
    Callback     = function(v) cfg.colorTeam = v end,
})

TabSettings:CreateColorPicker({
    Name         = "Tracer color",
    Color        = Color3.fromRGB(255, 255, 255),
    Flag         = "ESPColorTracer",
    Callback     = function(v) cfg.colorTracer = v end,
})

-- ════════════════════════════════════════════
--  TAB 3 — Info
-- ════════════════════════════════════════════
local TabInfo = Window:CreateTab("Info", "info")
TabInfo:CreateSection("Hotkeys")
TabInfo:CreateLabel("RightControl — Show / Hide UI")
TabInfo:CreateSection("Credits")
TabInfo:CreateLabel("ESP logic by hazeexxxxx")
TabInfo:CreateLabel("UI  — Rayfield by Sirius")

-- ─── Notify on load ──────────────────────────────────────────────────────────
Rayfield:Notify({
    Title    = "ESP Loaded",
    Content  = "Toggle ESP from the Main tab.",
    Duration = 4,
    Image    = "check",
})

-- ════════════════════════════════════════════
--  ESP CORE
-- ════════════════════════════════════════════

local espStore = {}   -- [player] = { holder, boxes, billboard, label, hpBar, tracer }

local function round(n)
    return math.floor(n + 0.5)
end

local function getRoot(char)
    if not char then return nil end
    return char.PrimaryPart or char:FindFirstChildWhichIsA("BasePart")
end

local function isTeammate(plr)
    local lp = Players.LocalPlayer
    return cfg.teamCheck
        and plr.Team ~= nil
        and lp.Team ~= nil
        and plr.Team == lp.Team
end

-- world-to-viewport for tracer
local function getScreenBottom(root)
    local _, onScreen = Camera:WorldToViewportPoint(root.Position)
    if not onScreen then return nil end
    local vp = Camera.ViewportSize
    return Vector2.new(vp.X / 2, vp.Y)   -- bottom-centre of screen
end

-- ── Build / destroy per-player ESP ───────────────────────────────────────────
local function buildESP(plr)
    if espStore[plr] then
        espStore[plr].holder:Destroy()
        espStore[plr] = nil
    end

    local char = plr.Character
    if not char then return end
    local root = getRoot(char)
    local hum  = char:FindFirstChildOfClass("Humanoid")
    local head = char:FindFirstChild("Head")
    if not root or not hum or not head then return end

    -- folder in CoreGui (survives FilteringEnabled)
    local holder = Instance.new("Folder")
    holder.Name   = plr.Name .. "_ESP"
    holder.Parent = CoreGui

    -- ── Box adorns ───────────────────────────────────────────────────────────
    local boxes = {}
    for _, part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") then
            local a = Instance.new("BoxHandleAdornment")
            a.Name        = "ESPBox"
            a.Adornee     = part
            a.AlwaysOnTop = true
            a.ZIndex      = 10
            a.Size        = part.Size
            a.Color3      = cfg.colorEnemy
            a.Transparency = cfg.transparency
            a.Parent      = holder
            boxes[part]   = a
        end
    end

    -- ── Billboard (name + HP + dist) ─────────────────────────────────────────
    local bb = Instance.new("BillboardGui")
    bb.Adornee    = head
    bb.AlwaysOnTop = true
    bb.Size       = UDim2.new(0, 160, 0, 54)
    bb.StudsOffset = Vector3.new(0, 2.6, 0)
    bb.Parent     = holder

    -- name label
    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Size = UDim2.new(1, 0, 0, 18)
    nameLbl.Position = UDim2.new(0, 0, 0, 0)
    nameLbl.Font  = Enum.Font.GothamBold
    nameLbl.TextSize = 12
    nameLbl.TextColor3 = Color3.new(1, 1, 1)
    nameLbl.TextStrokeTransparency = 0.3
    nameLbl.TextStrokeColor3 = Color3.new(0, 0, 0)
    nameLbl.Text  = plr.Name
    nameLbl.Parent = bb

    -- info label (HP · dist)
    local infoLbl = Instance.new("TextLabel")
    infoLbl.BackgroundTransparency = 1
    infoLbl.Size = UDim2.new(1, 0, 0, 14)
    infoLbl.Position = UDim2.new(0, 0, 0, 20)
    infoLbl.Font  = Enum.Font.Gotham
    infoLbl.TextSize = 10
    infoLbl.TextColor3 = Color3.fromRGB(210, 210, 210)
    infoLbl.TextStrokeTransparency = 0.4
    infoLbl.Text  = ""
    infoLbl.Parent = bb

    -- HP bar background
    local hpBg = Instance.new("Frame")
    hpBg.Size = UDim2.new(1, 0, 0, 4)
    hpBg.Position = UDim2.new(0, 0, 0, 36)
    hpBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    hpBg.BorderSizePixel = 0
    hpBg.Parent = bb
    local hpBgC = Instance.new("UICorner"); hpBgC.CornerRadius = UDim.new(1,0); hpBgC.Parent = hpBg

    -- HP bar fill
    local hpFill = Instance.new("Frame")
    hpFill.Size = UDim2.new(1, 0, 1, 0)
    hpFill.BackgroundColor3 = Color3.fromRGB(80, 220, 100)
    hpFill.BorderSizePixel = 0
    hpFill.Parent = hpBg
    local hpFillC = Instance.new("UICorner"); hpFillC.CornerRadius = UDim.new(1,0); hpFillC.Parent = hpFill

    -- ── Tracer line (ScreenGui drawing) ─────────────────────────────────────
    local tracerLine = Instance.new("LineHandleAdornment")
    tracerLine.Name        = "Tracer"
    tracerLine.Adornee     = workspace.Terrain
    tracerLine.AlwaysOnTop = true
    tracerLine.ZIndex      = 5
    tracerLine.Color3      = cfg.colorTracer
    tracerLine.Thickness   = 1
    tracerLine.Parent      = holder

    espStore[plr] = {
        holder   = holder,
        boxes    = boxes,
        bb       = bb,
        nameLbl  = nameLbl,
        infoLbl  = infoLbl,
        hpFill   = hpFill,
        hpBg     = hpBg,
        tracer   = tracerLine,
    }
end

function clearAll()
    for plr, data in pairs(espStore) do
        pcall(function() data.holder:Destroy() end)
        espStore[plr] = nil
    end
end

local function removeESP(plr)
    if espStore[plr] then
        pcall(function() espStore[plr].holder:Destroy() end)
        espStore[plr] = nil
    end
end

-- ── RenderStepped loop ───────────────────────────────────────────────────────
RunService.RenderStepped:Connect(function()
    if not cfg.enabled then return end

    local lp  = Players.LocalPlayer
    local lc  = lp and lp.Character
    local lr  = lc and getRoot(lc)

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == lp then continue end

        local char = plr.Character
        local root = char and getRoot(char)
        local hum  = char and char:FindFirstChildOfClass("Humanoid")

        -- distance gate
        local dist = 0
        if lr and root then
            dist = round((lr.Position - root.Position).Magnitude)
        end

        local inRange   = dist <= cfg.maxDist
        local teammate  = isTeammate(plr)
        local shouldShow = char and root and hum and inRange and not teammate

        if shouldShow then
            -- build if missing or character changed
            if not espStore[plr] then
                task.spawn(buildESP, plr)
                continue
            end

            local d = espStore[plr]
            local color = teammate and cfg.colorTeam or cfg.colorEnemy
            local hp    = hum.Health
            local maxHp = hum.MaxHealth
            local hpPct = maxHp > 0 and math.clamp(hp / maxHp, 0, 1) or 0

            -- HP bar color gradient: green → yellow → red
            local hpColor = Color3.fromRGB(
                round(255 * (1 - hpPct)),
                round(255 * hpPct),
                40
            )

            -- ── Box ──────────────────────────────────────────────────────────
            for part, box in pairs(d.boxes) do
                if box and box.Parent then
                    box.Visible      = cfg.box
                    box.Color3       = color
                    box.Transparency = cfg.transparency
                    if part.Parent ~= char then   -- part removed (accessories etc)
                        box:Destroy()
                        d.boxes[part] = nil
                    end
                end
            end

            -- ── Billboard ────────────────────────────────────────────────────
            d.bb.Enabled = cfg.name or cfg.health or cfg.distance

            if d.bb.Enabled then
                -- name
                d.nameLbl.Visible = cfg.name
                d.nameLbl.Text    = plr.DisplayName ~= plr.Name
                    and (plr.DisplayName .. " (" .. plr.Name .. ")")
                    or  plr.Name

                -- info (HP · distance)
                local infoParts = {}
                if cfg.health   then table.insert(infoParts, round(hp) .. " HP") end
                if cfg.distance then table.insert(infoParts, dist .. " st") end
                d.infoLbl.Visible = #infoParts > 0
                d.infoLbl.Text    = table.concat(infoParts, "  ·  ")

                -- HP bar
                d.hpBg.Visible  = cfg.health
                d.hpFill.Size   = UDim2.new(hpPct, 0, 1, 0)
                d.hpFill.BackgroundColor3 = hpColor
            end

            -- ── Tracer ───────────────────────────────────────────────────────
            if cfg.tracer and lr then
                d.tracer.Visible = true
                d.tracer.Color3  = cfg.colorTracer
                -- draw from local root to target root using world-space adornment
                -- We repurpose LineHandleAdornment: Adornee = Terrain,
                -- Length & CFrame to span two world points
                local from = lr.Position
                local to   = root.Position
                local mid  = (from + to) / 2
                local len  = (to - from).Magnitude
                local cf   = CFrame.new(mid, to)
                d.tracer.CFrame = workspace.Terrain.CFrame:ToObjectSpace(cf)
                d.tracer.Length = len
            else
                d.tracer.Visible = false
            end

        else
            -- out of range, dead, or teammate — hide or remove
            if espStore[plr] then
                local d = espStore[plr]
                for _, box in pairs(d.boxes) do
                    if box and box.Parent then box.Visible = false end
                end
                d.bb.Enabled      = false
                d.tracer.Visible  = false
            end
        end
    end
end)

-- ── Character respawn ────────────────────────────────────────────────────────
Players.PlayerAdded:Connect(function(plr)
    plr.CharacterAdded:Connect(function()
        removeESP(plr)
        if cfg.enabled then
            task.wait(0.5)   -- give character time to load
            buildESP(plr)
        end
    end)
end)

for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= Players.LocalPlayer then
        plr.CharacterAdded:Connect(function()
            removeESP(plr)
            if cfg.enabled then task.wait(0.5); buildESP(plr) end
        end)
        plr.CharacterRemoving:Connect(function() removeESP(plr) end)
    end
end

Players.PlayerRemoving:Connect(removeESP)
