-- ╔════════════════════════════════════════════════╗
-- ║          ESP v3  —  Rayfield UI               ║
-- ║  Tracer fix · Full feature set               ║
-- ╚════════════════════════════════════════════════╝

local Players      = game:GetService("Players")
local CoreGui      = game:GetService("CoreGui")
local RunService   = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Camera       = workspace.CurrentCamera
local LP           = Players.LocalPlayer

-- ─── Load Rayfield ───────────────────────────────────────────────────────────
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

-- ─── Config ──────────────────────────────────────────────────────────────────
local cfg = {
    enabled       = false,
    box           = true,
    name          = true,
    health        = true,
    distance      = true,
    tracer        = false,
    skeleton      = false,
    headDot       = false,
    lookDir       = false,
    offscreen     = false,  -- arrow indicator for off-screen players
    teamCheck     = false,
    maxDist       = 500,
    transparency  = 0.5,
    tracerOrigin  = "Bottom", -- "Bottom" | "Center" | "Mouse"
    colorEnemy    = Color3.fromRGB(255, 65,  65),
    colorTeam     = Color3.fromRGB(65,  180, 255),
    colorTracer   = Color3.fromRGB(255, 255, 255),
    colorSkeleton = Color3.fromRGB(255, 255, 255),
    colorDot      = Color3.fromRGB(255, 255, 255),
    colorArrow    = Color3.fromRGB(255, 200, 0),
}

-- ─── Skeleton joint pairs (Roblox R6 + R15 combined) ────────────────────────
local SKELETON_JOINTS = {
    -- torso
    {"Head",       "UpperTorso"}, {"Head",       "Torso"},
    {"UpperTorso", "LowerTorso"}, {"Torso",      "HumanoidRootPart"},
    {"UpperTorso", "HumanoidRootPart"},
    -- arms
    {"LeftUpperArm",  "LeftLowerArm"}, {"LeftLowerArm",  "LeftHand"},
    {"UpperTorso",    "LeftUpperArm"}, {"Torso",         "Left Arm"},
    {"RightUpperArm", "RightLowerArm"},{"RightLowerArm", "RightHand"},
    {"UpperTorso",    "RightUpperArm"},{"Torso",         "Right Arm"},
    -- legs
    {"LeftUpperLeg",  "LeftLowerLeg"}, {"LeftLowerLeg",  "LeftFoot"},
    {"LowerTorso",    "LeftUpperLeg"}, {"HumanoidRootPart","Left Leg"},
    {"RightUpperLeg", "RightLowerLeg"},{"RightLowerLeg", "RightFoot"},
    {"LowerTorso",    "RightUpperLeg"},{"HumanoidRootPart","Right Leg"},
}

-- ─── Drawing helpers ─────────────────────────────────────────────────────────
local function newLine(color, thickness, transparency)
    local l = Drawing.new("Line")
    l.Visible     = false
    l.Color       = color or Color3.new(1,1,1)
    l.Thickness   = thickness or 1
    l.Transparency = transparency or 1
    l.ZIndex      = 5
    return l
end

local function newTriangle(color, filled, transparency)
    local t = Drawing.new("Triangle")
    t.Visible     = false
    t.Color       = color or Color3.new(1,1,1)
    t.Filled      = filled ~= false
    t.Transparency = transparency or 1
    t.ZIndex      = 6
    return t
end

local function newCircle(color, filled, thickness, transparency)
    local c = Drawing.new("Circle")
    c.Visible     = false
    c.Color       = color or Color3.new(1,1,1)
    c.Filled      = filled ~= false
    c.Thickness   = thickness or 1
    c.Transparency = transparency or 1
    c.ZIndex      = 6
    return c
end

-- ─── Rayfield Window ─────────────────────────────────────────────────────────
local Window = Rayfield:CreateWindow({
    Name              = "ESP",
    LoadingTitle      = "ESP v3",
    LoadingSubtitle   = "by hazeexxxxx",
    ConfigurationSaving = { Enabled = false },
    KeySystem         = false,
})

-- ════════════════ TAB 1 — Main ════════════════════════════════════════════════
local TabMain = Window:CreateTab("Main", "eye")

TabMain:CreateSection("Master")
TabMain:CreateToggle({
    Name = "ESP Enable", CurrentValue = false, Flag = "ESPEnabled",
    Callback = function(v)
        cfg.enabled = v
        if not v then clearAll() end
    end,
})

TabMain:CreateSection("Render")
TabMain:CreateToggle({
    Name = "Box ESP", CurrentValue = true, Flag = "ESPBox",
    Callback = function(v) cfg.box = v end,
})
TabMain:CreateToggle({
    Name = "Skeleton", CurrentValue = false, Flag = "ESPSkeleton",
    Callback = function(v) cfg.skeleton = v end,
})
TabMain:CreateToggle({
    Name = "Head dot", CurrentValue = false, Flag = "ESPHeadDot",
    Callback = function(v) cfg.headDot = v end,
})
TabMain:CreateToggle({
    Name = "Look direction", CurrentValue = false, Flag = "ESPLookDir",
    Callback = function(v) cfg.lookDir = v end,
})

TabMain:CreateSection("Labels")
TabMain:CreateToggle({
    Name = "Name", CurrentValue = true, Flag = "ESPName",
    Callback = function(v) cfg.name = v end,
})
TabMain:CreateToggle({
    Name = "Health bar", CurrentValue = true, Flag = "ESPHealth",
    Callback = function(v) cfg.health = v end,
})
TabMain:CreateToggle({
    Name = "Distance", CurrentValue = true, Flag = "ESPDist",
    Callback = function(v) cfg.distance = v end,
})

TabMain:CreateSection("Tracer")
TabMain:CreateToggle({
    Name = "Tracer", CurrentValue = false, Flag = "ESPTracer",
    Callback = function(v) cfg.tracer = v end,
})
TabMain:CreateDropdown({
    Name    = "Tracer origin",
    Options = {"Bottom", "Center", "Mouse"},
    CurrentOption = {"Bottom"},
    Flag    = "ESPTracerOrigin",
    Callback = function(v) cfg.tracerOrigin = v[1] end,
})

TabMain:CreateSection("Utility")
TabMain:CreateToggle({
    Name = "Off-screen arrow", CurrentValue = false, Flag = "ESPOffscreen",
    Callback = function(v) cfg.offscreen = v end,
})
TabMain:CreateToggle({
    Name = "Team check (skip teammates)", CurrentValue = false, Flag = "ESPTeam",
    Callback = function(v) cfg.teamCheck = v end,
})

-- ════════════════ TAB 2 — Settings ═══════════════════════════════════════════
local TabSettings = Window:CreateTab("Settings", "settings")

TabSettings:CreateSection("Render")
TabSettings:CreateSlider({
    Name = "Box transparency", Range = {0,100}, Increment = 5,
    Suffix = "%", CurrentValue = 50, Flag = "ESPTrans",
    Callback = function(v) cfg.transparency = v / 100 end,
})
TabSettings:CreateSlider({
    Name = "Max distance", Range = {50,2000}, Increment = 25,
    Suffix = " st", CurrentValue = 500, Flag = "ESPMaxDist",
    Callback = function(v) cfg.maxDist = v end,
})

TabSettings:CreateSection("Color")
TabSettings:CreateColorPicker({
    Name = "Enemy", Color = cfg.colorEnemy, Flag = "CEnemy",
    Callback = function(v) cfg.colorEnemy = v end,
})
TabSettings:CreateColorPicker({
    Name = "Team", Color = cfg.colorTeam, Flag = "CTeam",
    Callback = function(v) cfg.colorTeam = v end,
})
TabSettings:CreateColorPicker({
    Name = "Tracer", Color = cfg.colorTracer, Flag = "CTracer",
    Callback = function(v) cfg.colorTracer = v end,
})
TabSettings:CreateColorPicker({
    Name = "Skeleton", Color = cfg.colorSkeleton, Flag = "CSkeleton",
    Callback = function(v) cfg.colorSkeleton = v end,
})
TabSettings:CreateColorPicker({
    Name = "Head dot", Color = cfg.colorDot, Flag = "CDot",
    Callback = function(v) cfg.colorDot = v end,
})
TabSettings:CreateColorPicker({
    Name = "Off-screen arrow", Color = cfg.colorArrow, Flag = "CArrow",
    Callback = function(v) cfg.colorArrow = v end,
})

-- ════════════════ TAB 3 — Info ════════════════════════════════════════════════
local TabInfo = Window:CreateTab("Info", "info")
TabInfo:CreateSection("Features")
TabInfo:CreateLabel("Box  ·  Skeleton  ·  Head dot")
TabInfo:CreateLabel("Name  ·  Health bar  ·  Distance")
TabInfo:CreateLabel("Tracer (Drawing API)  ·  Look direction")
TabInfo:CreateLabel("Off-screen arrow  ·  Team check")
TabInfo:CreateSection("Credits")
TabInfo:CreateLabel("ESP by hazeexxxxx  |  UI: Rayfield / Sirius")

Rayfield:Notify({
    Title = "ESP v3 Loaded",
    Content = "Enable ESP from the Main tab.",
    Duration = 4, Image = "check",
})

-- ═══════════════════════════════════════════════════════════════════
--  HELPERS
-- ═══════════════════════════════════════════════════════════════════

local function round(n) return math.floor(n + 0.5) end

local function getRoot(char)
    if not char then return nil end
    return char.PrimaryPart or char:FindFirstChildWhichIsA("BasePart")
end

local function isTeammate(plr)
    if not cfg.teamCheck then return false end
    return plr.Team ~= nil and LP.Team ~= nil and plr.Team == LP.Team
end

-- HP colour: green → yellow → red
local function hpColor(pct)
    if pct > 0.5 then
        local t = (pct - 0.5) * 2
        return Color3.fromRGB(round(255*(1-t)), 220, 60)
    else
        local t = pct * 2
        return Color3.fromRGB(220, round(200*t), 40)
    end
end

-- World → screen. Returns screenPos, onScreen
local function w2s(pos)
    local vp, onScreen = Camera:WorldToViewportPoint(pos)
    return Vector2.new(vp.X, vp.Y), onScreen
end

-- Off-screen arrow direction (returns angle in radians)
local function offscreenAngle(worldPos)
    local vp = Camera.ViewportSize
    local center = vp / 2
    local sp = w2s(worldPos)
    local dir = (sp - center)
    return math.atan2(dir.Y, dir.X)
end

-- ═══════════════════════════════════════════════════════════════════
--  ESP STORE & BUILD
-- ═══════════════════════════════════════════════════════════════════

local espStore = {}  -- [plr] = data table

local function buildESP(plr)
    if espStore[plr] then
        pcall(function() espStore[plr].holder:Destroy() end)
        -- remove all Drawing objects
        for _, obj in pairs(espStore[plr].drawings or {}) do
            pcall(function() obj:Remove() end)
        end
        espStore[plr] = nil
    end

    local char = plr.Character
    if not char then return end
    local root = getRoot(char)
    local hum  = char:FindFirstChildOfClass("Humanoid")
    local head = char:FindFirstChild("Head")
    if not root or not hum or not head then return end

    -- CoreGui folder for BillboardGuis / adornments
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

    -- ── Billboard: name + distance ────────────────────────────────────────────
    local bb = Instance.new("BillboardGui")
    bb.Adornee     = head
    bb.AlwaysOnTop = true
    bb.Size        = UDim2.new(0, 200, 0, 48)
    bb.StudsOffset = Vector3.new(0, 3.4, 0)
    bb.Parent      = holder

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Size     = UDim2.new(1, 0, 0, 16)
    nameLbl.Position = UDim2.new(0, 0, 0, 0)
    nameLbl.Font     = Enum.Font.GothamBold
    nameLbl.TextSize = 12
    nameLbl.TextColor3 = Color3.new(1,1,1)
    nameLbl.TextStrokeTransparency = 0.2
    nameLbl.TextStrokeColor3 = Color3.new(0,0,0)
    nameLbl.Text = plr.Name
    nameLbl.Parent = bb

    local distLbl = Instance.new("TextLabel")
    distLbl.BackgroundTransparency = 1
    distLbl.Size     = UDim2.new(1, 0, 0, 12)
    distLbl.Position = UDim2.new(0, 0, 0, 18)
    distLbl.Font     = Enum.Font.Gotham
    distLbl.TextSize = 10
    distLbl.TextColor3 = Color3.fromRGB(180,180,180)
    distLbl.TextStrokeTransparency = 0.3
    distLbl.Text = ""
    distLbl.Parent = bb

    -- ── HP BillboardGui (vertical bar, left of body) ──────────────────────────
    local hpBb = Instance.new("BillboardGui")
    hpBb.Adornee      = root
    hpBb.AlwaysOnTop  = true
    hpBb.Size         = UDim2.new(0, 50, 0, 60)
    hpBb.StudsOffset  = Vector3.new(-1.5, 0, 0)
    hpBb.Parent       = holder

    -- track bg
    local hpTrack = Instance.new("Frame")
    hpTrack.AnchorPoint = Vector2.new(0, 0.5)
    hpTrack.Position    = UDim2.new(0, 0, 0.5, 0)
    hpTrack.Size        = UDim2.new(0, 4, 0, 52)
    hpTrack.BackgroundColor3 = Color3.fromRGB(18,18,18)
    hpTrack.BorderSizePixel  = 0
    hpTrack.Parent = hpBb
    local _c = Instance.new("UICorner"); _c.CornerRadius = UDim.new(1,0); _c.Parent = hpTrack

    -- fill (bottom-anchored, grows upward)
    local hpFill = Instance.new("Frame")
    hpFill.AnchorPoint = Vector2.new(0, 1)
    hpFill.Position    = UDim2.new(0, 0, 1, 0)
    hpFill.Size        = UDim2.new(1, 0, 1, 0)
    hpFill.BackgroundColor3 = Color3.fromRGB(80,220,100)
    hpFill.BorderSizePixel  = 0
    hpFill.Parent = hpTrack
    local _c2 = Instance.new("UICorner"); _c2.CornerRadius = UDim.new(1,0); _c2.Parent = hpFill

    -- soft glow
    local hpGlow = Instance.new("Frame")
    hpGlow.AnchorPoint = Vector2.new(0.5, 1)
    hpGlow.Position    = UDim2.new(0.5, 0, 1, 0)
    hpGlow.Size        = UDim2.new(4, 0, 1, 0)
    hpGlow.BackgroundColor3 = Color3.fromRGB(80,220,100)
    hpGlow.BackgroundTransparency = 0.80
    hpGlow.BorderSizePixel  = 0
    hpGlow.ZIndex = 0
    hpGlow.Parent = hpTrack
    local _c3 = Instance.new("UICorner"); _c3.CornerRadius = UDim.new(1,0); _c3.Parent = hpGlow

    -- HP number
    local hpNum = Instance.new("TextLabel")
    hpNum.AnchorPoint = Vector2.new(0, 0.5)
    hpNum.Position    = UDim2.new(0, 8, 0.5, 0)
    hpNum.Size        = UDim2.new(0, 38, 0, 14)
    hpNum.BackgroundTransparency = 1
    hpNum.Font     = Enum.Font.GothamBold
    hpNum.TextSize = 10
    hpNum.TextColor3 = Color3.new(1,1,1)
    hpNum.TextStrokeTransparency = 0.25
    hpNum.TextXAlignment = Enum.TextXAlignment.Left
    hpNum.Text = "100"
    hpNum.Parent = hpBb

    -- ── Drawing objects (persist outside CoreGui) ─────────────────────────────
    local drawings = {}

    -- Tracer — single Drawing.Line from screen origin → player root
    local tracer = newLine(cfg.colorTracer, 1, 1)
    drawings.tracer = tracer

    -- Skeleton lines
    local skelLines = {}
    for i = 1, #SKELETON_JOINTS do
        local l = newLine(cfg.colorSkeleton, 1, 1)
        skelLines[i] = l
        drawings["skel_"..i] = l
    end

    -- Head dot
    local headDot = newCircle(cfg.colorDot, true, 1, 1)
    drawings.headDot = headDot

    -- Look direction arrow (line from head + small tip)
    local lookLine = newLine(Color3.fromRGB(255,200,0), 1.5, 1)
    drawings.lookLine = lookLine

    -- Off-screen arrow (triangle)
    local arrow = newTriangle(cfg.colorArrow, true, 1)
    local arrowOutline = newTriangle(Color3.new(0,0,0), false, 0.6)
    drawings.arrow = arrow
    drawings.arrowOutline = arrowOutline

    espStore[plr] = {
        holder    = holder,
        boxes     = boxes,
        bb        = bb,
        nameLbl   = nameLbl,
        distLbl   = distLbl,
        hpBb      = hpBb,
        hpFill    = hpFill,
        hpGlow    = hpGlow,
        hpNum     = hpNum,
        drawings  = drawings,
        tracer    = tracer,
        skelLines = skelLines,
        headDot   = headDot,
        lookLine  = lookLine,
        arrow     = arrow,
        arrowOutline = arrowOutline,
        lastHp    = 1,
    }
end

function clearAll()
    for plr, d in pairs(espStore) do
        pcall(function() d.holder:Destroy() end)
        for _, obj in pairs(d.drawings or {}) do
            pcall(function() obj:Remove() end)
        end
        espStore[plr] = nil
    end
end

local function removeESP(plr)
    if espStore[plr] then
        local d = espStore[plr]
        pcall(function() d.holder:Destroy() end)
        for _, obj in pairs(d.drawings or {}) do
            pcall(function() obj:Remove() end)
        end
        espStore[plr] = nil
    end
end

-- ═══════════════════════════════════════════════════════════════════
--  RENDER LOOP
-- ═══════════════════════════════════════════════════════════════════

local vp = Camera.ViewportSize

RunService.RenderStepped:Connect(function()
    if not cfg.enabled then return end
    vp = Camera.ViewportSize

    local lc = LP.Character
    local lr = lc and getRoot(lc)

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LP then continue end

        local char = plr.Character
        local root = char and getRoot(char)
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        local head = char and char:FindFirstChild("Head")

        local dist = 0
        if lr and root then
            dist = round((lr.Position - root.Position).Magnitude)
        end

        local inRange    = dist <= cfg.maxDist
        local teammate   = isTeammate(plr)
        local shouldShow = char and root and hum and head and inRange

        -- ── hide all when out of range / dead ────────────────────────────────
        if not shouldShow then
            if espStore[plr] then
                local d = espStore[plr]
                for _, box in pairs(d.boxes) do
                    if box and box.Parent then box.Visible = false end
                end
                d.bb.Enabled      = false
                d.hpBb.Enabled    = false
                d.tracer.Visible  = false
                for _, l in ipairs(d.skelLines) do l.Visible = false end
                d.headDot.Visible  = false
                d.lookLine.Visible = false
                d.arrow.Visible        = false
                d.arrowOutline.Visible = false
            end
            continue
        end

        -- ── build if first time ───────────────────────────────────────────────
        if not espStore[plr] then
            task.spawn(buildESP, plr)
            continue
        end

        local d     = espStore[plr]
        local color = (not teammate) and cfg.colorEnemy or cfg.colorTeam
        local hp    = hum.Health
        local maxHp = math.max(hum.MaxHealth, 1)
        local hpPct = math.clamp(hp / maxHp, 0, 1)
        local hc    = hpColor(hpPct)

        -- root screen position & visibility
        local rootSP, rootOnScreen = w2s(root.Position)
        local headSP, headOnScreen = w2s(head.Position + Vector3.new(0, head.Size.Y/2 + 0.1, 0))

        -- ── Box ──────────────────────────────────────────────────────────────
        for part, box in pairs(d.boxes) do
            if not box or not box.Parent then d.boxes[part] = nil; continue end
            if part.Parent ~= char then box:Destroy(); d.boxes[part] = nil; continue end
            box.Visible      = cfg.box and not teammate
            box.Color3       = color
            box.Transparency = cfg.transparency
        end

        -- ── Name / distance billboard ────────────────────────────────────────
        d.bb.Enabled = rootOnScreen and (cfg.name or cfg.distance)
        if d.bb.Enabled then
            d.nameLbl.Visible = cfg.name
            d.nameLbl.TextColor3 = color
            d.nameLbl.Text = plr.DisplayName ~= plr.Name
                and (plr.DisplayName .. " (" .. plr.Name .. ")")
                or  plr.Name
            d.distLbl.Visible = cfg.distance
            d.distLbl.Text    = dist .. " studs"
        end

        -- ── HP bar ───────────────────────────────────────────────────────────
        d.hpBb.Enabled = rootOnScreen and cfg.health
        if d.hpBb.Enabled then
            local prev = d.lastHp
            if math.abs(hpPct - prev) > 0.001 then
                d.lastHp = hpPct
                local t = math.abs(hpPct - prev) > 0.08 and 0.22 or 0.07
                TweenService:Create(d.hpFill, TweenInfo.new(t, Enum.EasingStyle.Quad), {
                    Size = UDim2.new(1,0,hpPct,0), BackgroundColor3 = hc
                }):Play()
                TweenService:Create(d.hpGlow, TweenInfo.new(t, Enum.EasingStyle.Quad), {
                    Size = UDim2.new(4,0,hpPct,0), BackgroundColor3 = hc
                }):Play()
            end
            d.hpNum.Text       = tostring(round(hp))
            d.hpNum.TextColor3 = hc
        end

        -- ── Tracer (Drawing API — works correctly) ────────────────────────────
        if cfg.tracer and rootOnScreen then
            local origin
            if cfg.tracerOrigin == "Bottom" then
                origin = Vector2.new(vp.X/2, vp.Y)
            elseif cfg.tracerOrigin == "Center" then
                origin = vp / 2
            else -- Mouse
                local mp = game:GetService("UserInputService"):GetMouseLocation()
                origin = Vector2.new(mp.X, mp.Y)
            end
            d.tracer.Visible = true
            d.tracer.Color   = cfg.colorTracer
            d.tracer.From    = origin
            d.tracer.To      = rootSP
        else
            d.tracer.Visible = false
        end

        -- ── Skeleton ─────────────────────────────────────────────────────────
        local skelIdx = 0
        if cfg.skeleton then
            for i, pair in ipairs(SKELETON_JOINTS) do
                local pA = char:FindFirstChild(pair[1])
                local pB = char:FindFirstChild(pair[2])
                local line = d.skelLines[i]
                if pA and pB and line then
                    local spA, onA = w2s(pA.Position)
                    local spB, onB = w2s(pB.Position)
                    if onA or onB then
                        line.Visible = true
                        line.Color   = cfg.colorSkeleton
                        line.From    = spA
                        line.To      = spB
                    else
                        line.Visible = false
                    end
                elseif line then
                    line.Visible = false
                end
            end
        else
            for _, l in ipairs(d.skelLines) do l.Visible = false end
        end

        -- ── Head dot ─────────────────────────────────────────────────────────
        if cfg.headDot and headOnScreen then
            d.headDot.Visible  = true
            d.headDot.Position = headSP
            d.headDot.Color    = cfg.colorDot
            d.headDot.Radius   = 4
        else
            d.headDot.Visible = false
        end

        -- ── Look direction (arrow from head toward camera look) ───────────────
        if cfg.lookDir and headOnScreen then
            -- project character's LookVector to screen
            local lookWorld = head.CFrame.LookVector
            local tipWorld  = head.Position + lookWorld * 3
            local tipSP, tipOn = w2s(tipWorld)
            if tipOn then
                d.lookLine.Visible = true
                d.lookLine.Color   = Color3.fromRGB(255, 200, 0)
                d.lookLine.From    = headSP
                d.lookLine.To      = tipSP
            else
                d.lookLine.Visible = false
            end
        else
            d.lookLine.Visible = false
        end

        -- ── Off-screen arrow ─────────────────────────────────────────────────
        if cfg.offscreen and not rootOnScreen then
            local angle  = offscreenAngle(root.Position)
            local center = vp / 2
            local radius = math.min(vp.X, vp.Y) * 0.42
            local arrowPos = center + Vector2.new(
                math.cos(angle) * radius,
                math.sin(angle) * radius
            )
            local sz = 10
            local fwd   = Vector2.new(math.cos(angle), math.sin(angle))
            local perp  = Vector2.new(-fwd.Y, fwd.X)
            local tipPt = arrowPos + fwd * sz
            local lPt   = arrowPos - fwd * (sz*0.5) + perp * sz
            local rPt   = arrowPos - fwd * (sz*0.5) - perp * sz

            d.arrow.Visible        = true
            d.arrow.Color          = cfg.colorArrow
            d.arrow.PointA         = tipPt
            d.arrow.PointB         = lPt
            d.arrow.PointC         = rPt

            d.arrowOutline.Visible = true
            d.arrowOutline.Color   = Color3.new(0,0,0)
            d.arrowOutline.PointA  = tipPt
            d.arrowOutline.PointB  = lPt
            d.arrowOutline.PointC  = rPt
        else
            d.arrow.Visible        = false
            d.arrowOutline.Visible = false
        end
    end
end)

-- ═══════════════════════════════════════════════════════════════════
--  LIFECYCLE
-- ═══════════════════════════════════════════════════════════════════

local function onCharAdded(plr)
    return plr.CharacterAdded:Connect(function()
        removeESP(plr)
        if cfg.enabled then
            task.wait(0.6)
            buildESP(plr)
        end
    end)
end

Players.PlayerAdded:Connect(function(plr)
    onCharAdded(plr)
end)

Players.PlayerRemoving:Connect(removeESP)

for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= LP then
        onCharAdded(plr)
        plr.CharacterRemoving:Connect(function() removeESP(plr) end)
    end
end
