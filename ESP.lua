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

    -- ── Billboard (name + dist, anchored above head) ─────────────────────────
    local bb = Instance.new("BillboardGui")
    bb.Adornee     = head
    bb.AlwaysOnTop = true
    bb.Size        = UDim2.new(0, 180, 0, 44)
    bb.StudsOffset = Vector3.new(0, 3.2, 0)
    bb.Parent      = holder

    -- name label
    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Size     = UDim2.new(1, 0, 0, 16)
    nameLbl.Position = UDim2.new(0, 0, 0, 0)
    nameLbl.Font     = Enum.Font.GothamBold
    nameLbl.TextSize = 12
    nameLbl.TextColor3 = Color3.new(1, 1, 1)
    nameLbl.TextStrokeTransparency = 0.25
    nameLbl.TextStrokeColor3 = Color3.new(0, 0, 0)
    nameLbl.Text = plr.Name
    nameLbl.Parent = bb

    -- distance label (below name)
    local distLbl = Instance.new("TextLabel")
    distLbl.BackgroundTransparency = 1
    distLbl.Size     = UDim2.new(1, 0, 0, 12)
    distLbl.Position = UDim2.new(0, 0, 0, 18)
    distLbl.Font     = Enum.Font.Gotham
    distLbl.TextSize = 10
    distLbl.TextColor3 = Color3.fromRGB(180, 180, 180)
    distLbl.TextStrokeTransparency = 0.4
    distLbl.Text = ""
    distLbl.Parent = bb

    -- ── HP BillboardGui — vertical bar on LEFT side of body ──────────────────
    --    Adornee = HumanoidRootPart so it tracks the torso, not the head.
    local hpBb = Instance.new("BillboardGui")
    hpBb.Adornee      = root
    hpBb.AlwaysOnTop  = true
    hpBb.Size         = UDim2.new(0, 46, 0, 60)   -- wide enough for bar + text
    hpBb.StudsOffset  = Vector3.new(-1.4, 0, 0)    -- offset left of body
    hpBb.Parent       = holder

    -- outer track (dark bg)
    local hpTrack = Instance.new("Frame")
    hpTrack.AnchorPoint = Vector2.new(0, 0.5)
    hpTrack.Position    = UDim2.new(0, 0, 0.5, 0)
    hpTrack.Size        = UDim2.new(0, 4, 0, 50)
    hpTrack.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    hpTrack.BorderSizePixel  = 0
    hpTrack.Parent = hpBb
    local htc = Instance.new("UICorner"); htc.CornerRadius = UDim.new(1,0); htc.Parent = hpTrack

    -- inner fill (bottom-anchored — grows upward as HP increases)
    local hpFill = Instance.new("Frame")
    hpFill.AnchorPoint = Vector2.new(0, 1)
    hpFill.Position    = UDim2.new(0, 0, 1, 0)
    hpFill.Size        = UDim2.new(1, 0, 1, 0)   -- starts full
    hpFill.BackgroundColor3 = Color3.fromRGB(80, 220, 100)
    hpFill.BorderSizePixel  = 0
    hpFill.ClipsDescendants = false
    hpFill.Parent = hpTrack
    local hfc = Instance.new("UICorner"); hfc.CornerRadius = UDim.new(1,0); hfc.Parent = hpFill

    -- subtle glow behind fill
    local hpGlow = Instance.new("Frame")
    hpGlow.AnchorPoint = Vector2.new(0.5, 1)
    hpGlow.Position    = UDim2.new(0.5, 0, 1, 0)
    hpGlow.Size        = UDim2.new(3, 0, 1, 0)
    hpGlow.BackgroundColor3 = Color3.fromRGB(80, 220, 100)
    hpGlow.BackgroundTransparency = 0.82
    hpGlow.BorderSizePixel  = 0
    hpGlow.ZIndex = 0
    hpGlow.Parent = hpTrack
    local hgc = Instance.new("UICorner"); hgc.CornerRadius = UDim.new(1,0); hgc.Parent = hpGlow

    -- HP number label (to the right of bar)
    local hpNumLbl = Instance.new("TextLabel")
    hpNumLbl.AnchorPoint = Vector2.new(0, 0.5)
    hpNumLbl.Position    = UDim2.new(0, 8, 0.5, 0)
    hpNumLbl.Size        = UDim2.new(0, 36, 0, 14)
    hpNumLbl.BackgroundTransparency = 1
    hpNumLbl.Font     = Enum.Font.GothamBold
    hpNumLbl.TextSize = 10
    hpNumLbl.TextColor3 = Color3.new(1, 1, 1)
    hpNumLbl.TextStrokeTransparency = 0.3
    hpNumLbl.TextXAlignment = Enum.TextXAlignment.Left
    hpNumLbl.Text = "100"
    hpNumLbl.Parent = hpBb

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
        holder    = holder,
        boxes     = boxes,
        bb        = bb,
        nameLbl   = nameLbl,
        distLbl   = distLbl,
        hpBb      = hpBb,
        hpFill    = hpFill,
        hpGlow    = hpGlow,
        hpNumLbl  = hpNumLbl,
        tracer    = tracerLine,
        lastHpPct = 1,   -- for smooth tween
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

            -- HP color: green (100%) → yellow (50%) → red (0%)
            local hpColor
            if hpPct > 0.5 then
                local t = (hpPct - 0.5) * 2
                hpColor = Color3.fromRGB(round(255*(1-t)), 220, 60)
            else
                local t = hpPct * 2
                hpColor = Color3.fromRGB(220, round(200*t), 40)
            end

            -- ── Box ──────────────────────────────────────────────────────────
            for part, box in pairs(d.boxes) do
                if box and box.Parent then
                    box.Visible      = cfg.box
                    box.Color3       = color
                    box.Transparency = cfg.transparency
                    if part.Parent ~= char then
                        box:Destroy()
                        d.boxes[part] = nil
                    end
                end
            end

            -- ── Name / distance billboard ─────────────────────────────────────
            d.bb.Enabled = cfg.name or cfg.distance

            if d.bb.Enabled then
                d.nameLbl.Visible = cfg.name
                d.nameLbl.Text    = plr.DisplayName ~= plr.Name
                    and (plr.DisplayName .. "  (" .. plr.Name .. ")")
                    or  plr.Name

                d.distLbl.Visible = cfg.distance
                d.distLbl.Text    = dist .. " st"
            end

            -- ── HP vertical bar ───────────────────────────────────────────────
            d.hpBb.Enabled = cfg.health

            if cfg.health then
                -- smooth tween on big HP changes, instant on small ones
                local prev = d.lastHpPct
                local delta = math.abs(hpPct - prev)

                if delta > 0.001 then
                    d.lastHpPct = hpPct
                    local tweenTime = delta > 0.1 and 0.25 or 0.08

                    TweenService:Create(d.hpFill, TweenInfo.new(tweenTime, Enum.EasingStyle.Quad), {
                        Size = UDim2.new(1, 0, hpPct, 0),
                        BackgroundColor3 = hpColor,
                    }):Play()
                    TweenService:Create(d.hpGlow, TweenInfo.new(tweenTime, Enum.EasingStyle.Quad), {
                        Size = UDim2.new(3, 0, hpPct, 0),
                        BackgroundColor3 = hpColor,
                    }):Play()
                end

                -- HP number: show as integer, colour matches bar
                local hpInt = round(hp)
                d.hpNumLbl.Text       = tostring(hpInt)
                d.hpNumLbl.TextColor3 = hpColor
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
            -- out of range, dead, or teammate — hide
            if espStore[plr] then
                local d = espStore[plr]
                for _, box in pairs(d.boxes) do
                    if box and box.Parent then box.Visible = false end
                end
                d.bb.Enabled     = false
                d.hpBb.Enabled   = false
                d.tracer.Visible = false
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
