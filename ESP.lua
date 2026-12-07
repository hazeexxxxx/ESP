local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- Config
local ESPEnabled = false
local ESPTransparency = 0.5
local ESPUpdateDelay = 0.1

-- State flags per toggle
local showBox = true
local showName = true
local showHealth = true
local showDistance = true

-- ─── UI ───────────────────────────────────────────────────────────────────────

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ESPGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = CoreGui

-- ── Panel ──────────────────────────────────────────────────────────────────────
local Panel = Instance.new("Frame")
Panel.Name = "Panel"
Panel.Size = UDim2.new(0, 240, 0, 0) -- height auto via layout
Panel.Position = UDim2.new(0, 20, 0, 20)
Panel.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
Panel.BorderSizePixel = 0
Panel.ClipsDescendants = true
Panel.Parent = ScreenGui

local PanelCorner = Instance.new("UICorner")
PanelCorner.CornerRadius = UDim.new(0, 10)
PanelCorner.Parent = Panel

local PanelStroke = Instance.new("UIStroke")
PanelStroke.Color = Color3.fromRGB(55, 55, 55)
PanelStroke.Thickness = 0.5
PanelStroke.Parent = Panel

local PanelLayout = Instance.new("UIListLayout")
PanelLayout.SortOrder = Enum.SortOrder.LayoutOrder
PanelLayout.Padding = UDim.new(0, 0)
PanelLayout.Parent = Panel

-- Auto-resize panel height
local function resizePanel()
    Panel.Size = UDim2.new(0, 240, 0, PanelLayout.AbsoluteContentSize.Y)
end
PanelLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resizePanel)

-- ── Header ─────────────────────────────────────────────────────────────────────
local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 38)
Header.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
Header.BorderSizePixel = 0
Header.LayoutOrder = 0
Header.Parent = Panel

local HeaderStroke = Instance.new("UIStroke")
HeaderStroke.Color = Color3.fromRGB(50, 50, 50)
HeaderStroke.Thickness = 0.5
HeaderStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
HeaderStroke.Parent = Header

local Title = Instance.new("TextLabel")
Title.Text = "ESP"
Title.Font = Enum.Font.GothamMedium
Title.TextSize = 12
Title.TextColor3 = Color3.fromRGB(220, 220, 220)
Title.BackgroundTransparency = 1
Title.Position = UDim2.new(0, 14, 0, 0)
Title.Size = UDim2.new(0.5, 0, 1, 0)
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

-- Enable toggle in header
local EnableLabel = Instance.new("TextLabel")
EnableLabel.Text = "Enable"
EnableLabel.Font = Enum.Font.Gotham
EnableLabel.TextSize = 11
EnableLabel.TextColor3 = Color3.fromRGB(130, 130, 130)
EnableLabel.BackgroundTransparency = 1
EnableLabel.Position = UDim2.new(1, -88, 0, 0)
EnableLabel.Size = UDim2.new(0, 44, 1, 0)
EnableLabel.TextXAlignment = Enum.TextXAlignment.Right
EnableLabel.Parent = Header

local function makeToggle(parent, x, default)
    local track = Instance.new("Frame")
    track.Size = UDim2.new(0, 28, 0, 15)
    track.Position = UDim2.new(0, x, 0.5, -7)
    track.BackgroundColor3 = default and Color3.fromRGB(50, 120, 230) or Color3.fromRGB(55, 55, 55)
    track.BorderSizePixel = 0
    track.Parent = parent
    Instance.new("UICorner").CornerRadius = UDim.new(1, 0); Instance.new("UICorner").Parent = track

    local thumb = Instance.new("Frame")
    thumb.Size = UDim2.new(0, 11, 0, 11)
    thumb.Position = default and UDim2.new(0, 14, 0.5, -5) or UDim2.new(0, 2, 0.5, -5)
    thumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    thumb.BorderSizePixel = 0
    thumb.Parent = track
    local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = thumb

    local enabled = default or false

    local function set(val)
        enabled = val
        local tw = TweenService:Create(track, TweenInfo.new(0.15), {
            BackgroundColor3 = val and Color3.fromRGB(50, 120, 230) or Color3.fromRGB(55, 55, 55)
        })
        local tw2 = TweenService:Create(thumb, TweenInfo.new(0.15), {
            Position = val and UDim2.new(0, 14, 0.5, -5) or UDim2.new(0, 2, 0.5, -5)
        })
        tw:Play(); tw2:Play()
    end

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Parent = track
    btn.MouseButton1Click:Connect(function()
        set(not enabled)
    end)

    return btn, function() return enabled end, set
end

local masterBtn, getMaster, setMaster = makeToggle(Header, 240 - 44, false)

-- ── Divider ───────────────────────────────────────────────────────────────────
local function makeDivider(order)
    local d = Instance.new("Frame")
    d.Size = UDim2.new(1, -28, 0, 0.5)
    d.Position = UDim2.new(0, 14, 0, 0)
    d.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    d.BorderSizePixel = 0
    d.LayoutOrder = order
    local wrap = Instance.new("Frame")
    wrap.Size = UDim2.new(1, 0, 0, 1)
    wrap.BackgroundTransparency = 1
    wrap.BorderSizePixel = 0
    wrap.LayoutOrder = order
    wrap.Parent = Panel
    d.Parent = wrap
    return wrap
end

-- ── Row ───────────────────────────────────────────────────────────────────────
local function makeRow(labelText, subText, order, default)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 44)
    row.BackgroundTransparency = 1
    row.BorderSizePixel = 0
    row.LayoutOrder = order
    row.Parent = Panel

    local name = Instance.new("TextLabel")
    name.Text = labelText
    name.Font = Enum.Font.Gotham
    name.TextSize = 12
    name.TextColor3 = Color3.fromRGB(210, 210, 210)
    name.BackgroundTransparency = 1
    name.Position = UDim2.new(0, 14, 0, 8)
    name.Size = UDim2.new(0.7, 0, 0, 16)
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.Parent = row

    local sub = Instance.new("TextLabel")
    sub.Text = subText
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 10
    sub.TextColor3 = Color3.fromRGB(100, 100, 100)
    sub.BackgroundTransparency = 1
    sub.Position = UDim2.new(0, 14, 0, 26)
    sub.Size = UDim2.new(0.7, 0, 0, 12)
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.Parent = row

    local btn, getVal, setVal = makeToggle(row, 240 - 44, default)
    return row, getVal
end

local rowBox,  getBox  = makeRow("Box",      "BoxHandleAdornment", 2, true)
local rowName, getName = makeRow("Name",     "BillboardGui label",  3, true)
local rowHP,   getHP   = makeRow("Health",   "HP in label",         4, true)
local rowDist, getDist = makeRow("Distance", "Studs in label",      5, true)

makeDivider(6)

-- ── Sliders ───────────────────────────────────────────────────────────────────
local function makeSlider(labelText, unit, order, min, max, default, step, onChange)
    local wrap = Instance.new("Frame")
    wrap.Size = UDim2.new(1, 0, 0, 52)
    wrap.BackgroundTransparency = 1
    wrap.BorderSizePixel = 0
    wrap.LayoutOrder = order
    wrap.Parent = Panel

    local lbl = Instance.new("TextLabel")
    lbl.Text = labelText
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.TextColor3 = Color3.fromRGB(210, 210, 210)
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.new(0, 14, 0, 10)
    lbl.Size = UDim2.new(0.6, 0, 0, 14)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = wrap

    local valLbl = Instance.new("TextLabel")
    valLbl.Text = tostring(default) .. unit
    valLbl.Font = Enum.Font.GothamMedium
    valLbl.TextSize = 11
    valLbl.TextColor3 = Color3.fromRGB(80, 140, 230)
    valLbl.BackgroundTransparency = 1
    valLbl.Position = UDim2.new(0, 14, 0, 10)
    valLbl.Size = UDim2.new(1, -28, 0, 14)
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.Parent = wrap

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -28, 0, 2)
    track.Position = UDim2.new(0, 14, 0, 34)
    track.BackgroundColor3 = Color3.fromRGB(55, 55, 55)
    track.BorderSizePixel = 0
    track.Parent = wrap
    local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1,0); tc.Parent = track

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((default - min)/(max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(50, 120, 230)
    fill.BorderSizePixel = 0
    fill.Parent = track
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1,0); fc.Parent = fill

    local thumb = Instance.new("TextButton")
    thumb.Size = UDim2.new(0, 13, 0, 13)
    thumb.AnchorPoint = Vector2.new(0.5, 0.5)
    thumb.Position = UDim2.new((default - min)/(max - min), 0, 0.5, 0)
    thumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    thumb.BorderSizePixel = 0
    thumb.Text = ""
    thumb.ZIndex = 5
    thumb.Parent = track
    local thc = Instance.new("UICorner"); thc.CornerRadius = UDim.new(1,0); thc.Parent = thumb

    local value = default
    local dragging = false

    local function update(x)
        local abs = track.AbsolutePosition.X
        local w   = track.AbsoluteSize.X
        local t   = math.clamp((x - abs) / w, 0, 1)
        local raw = min + t * (max - min)
        value = math.floor(raw / step + 0.5) * step
        value = math.clamp(value, min, max)
        local pct = (value - min) / (max - min)
        fill.Size  = UDim2.new(pct, 0, 1, 0)
        thumb.Position = UDim2.new(pct, 0, 0.5, 0)
        local display = step < 1 and string.format("%.1f", value) or tostring(value)
        valLbl.Text = display .. unit
        if onChange then onChange(value) end
    end

    thumb.MouseButton1Down:Connect(function() dragging = true end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            update(i.Position.X)
        end
    end)
    track.MouseButton1Down:Connect(function(_, y, x)
        update(UserInputService:GetMouseLocation().X)
        dragging = true
    end)

    return wrap
end

makeSlider("Transparency", "", 7, 0, 1, 0.5, 0.1, function(v) ESPTransparency = v end)
makeSlider("Update delay", "s", 8, 0.05, 1, 0.1, 0.05, function(v) ESPUpdateDelay = v end)

-- ── Footer ─────────────────────────────────────────────────────────────────────
local Footer = Instance.new("Frame")
Footer.Size = UDim2.new(1, 0, 0, 32)
Footer.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
Footer.BorderSizePixel = 0
Footer.LayoutOrder = 9
Footer.Parent = Panel

local FooterStroke = Instance.new("UIStroke")
FooterStroke.Color = Color3.fromRGB(50, 50, 50)
FooterStroke.Thickness = 0.5
FooterStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
FooterStroke.Parent = Footer

local StatusDot = Instance.new("Frame")
StatusDot.Size = UDim2.new(0, 6, 0, 6)
StatusDot.Position = UDim2.new(0, 14, 0.5, -3)
StatusDot.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
StatusDot.BorderSizePixel = 0
StatusDot.Parent = Footer
local sdc = Instance.new("UICorner"); sdc.CornerRadius = UDim.new(1,0); sdc.Parent = StatusDot

local StatusText = Instance.new("TextLabel")
StatusText.Text = "Off"
StatusText.Font = Enum.Font.Gotham
StatusText.TextSize = 11
StatusText.TextColor3 = Color3.fromRGB(100, 100, 100)
StatusText.BackgroundTransparency = 1
StatusText.Position = UDim2.new(0, 26, 0, 0)
StatusText.Size = UDim2.new(0.5, 0, 1, 0)
StatusText.TextXAlignment = Enum.TextXAlignment.Left
StatusText.Parent = Footer

local PlayerCount = Instance.new("TextLabel")
PlayerCount.Text = ""
PlayerCount.Font = Enum.Font.Gotham
PlayerCount.TextSize = 11
PlayerCount.TextColor3 = Color3.fromRGB(130, 130, 130)
PlayerCount.BackgroundTransparency = 1
PlayerCount.Position = UDim2.new(0, 14, 0, 0)
PlayerCount.Size = UDim2.new(1, -28, 1, 0)
PlayerCount.TextXAlignment = Enum.TextXAlignment.Right
PlayerCount.Parent = Footer

-- ── Minimize button (X) ────────────────────────────────────────────────────────
local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 20, 0, 20)
MinBtn.Position = UDim2.new(1, -34, 0, 0)
MinBtn.AnchorPoint = Vector2.new(0, 0)
-- vertically center in header
MinBtn.Position = UDim2.new(1, -34, 0.5, -10)
MinBtn.BackgroundTransparency = 1
MinBtn.Text = "—"
MinBtn.Font = Enum.Font.GothamMedium
MinBtn.TextSize = 12
MinBtn.TextColor3 = Color3.fromRGB(100, 100, 100)
MinBtn.Parent = Header

-- ── Icon bubble ───────────────────────────────────────────────────────────────
local Icon = Instance.new("TextButton")
Icon.Name = "IconBubble"
Icon.Size = UDim2.new(0, 40, 0, 40)
Icon.Position = UDim2.new(0, 20, 0, 20)
Icon.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
Icon.BorderSizePixel = 0
Icon.Text = "ESP"
Icon.Font = Enum.Font.GothamBold
Icon.TextSize = 10
Icon.TextColor3 = Color3.fromRGB(80, 140, 230)
Icon.Visible = false
Icon.Parent = ScreenGui

local ic = Instance.new("UICorner"); ic.CornerRadius = UDim.new(1,0); ic.Parent = Icon
local is = Instance.new("UIStroke"); is.Color = Color3.fromRGB(55,55,55); is.Thickness = 0.5; is.Parent = Icon

-- ── Drag (Panel) ──────────────────────────────────────────────────────────────
do
    local dragging, dragStart, startPos
    Header.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = i.Position
            startPos = Panel.Position
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = i.Position - dragStart
            Panel.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- ── Drag (Icon) ───────────────────────────────────────────────────────────────
do
    local dragging, dragStart, startPos, moved
    Icon.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true; moved = false
            dragStart = i.Position
            startPos = Icon.Position
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
            if not moved then
                -- restore panel at icon position
                Panel.Position = UDim2.new(0, Icon.Position.X.Offset, 0, Icon.Position.Y.Offset)
                Panel.Visible = true
                Icon.Visible = false
            end
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = i.Position - dragStart
            if math.abs(delta.X) > 3 or math.abs(delta.Y) > 3 then moved = true end
            Icon.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- ── Minimize / Restore ────────────────────────────────────────────────────────
MinBtn.MouseButton1Click:Connect(function()
    Icon.Position = UDim2.new(0, Panel.Position.X.Offset, 0, Panel.Position.Y.Offset)
    Panel.Visible = false
    Icon.Visible = true
end)

-- ─── ESP Logic ────────────────────────────────────────────────────────────────

local function round(n, d)
    local m = 10^(d or 0)
    return math.floor(n * m + 0.5) / m
end

local function getRoot(char)
    return char.PrimaryPart or char:FindFirstChildWhichIsA("BasePart")
end

local function createESP(plr)
    local folder = CoreGui:FindFirstChild(plr.Name .. "_ESP")
    if folder then folder:Destroy() end

    local holder = Instance.new("Folder")
    holder.Name = plr.Name .. "_ESP"
    holder.Parent = CoreGui

    local function addBox(part)
        local a = Instance.new("BoxHandleAdornment")
        a.Name = plr.Name .. "_box"
        a.Adornee = part
        a.AlwaysOnTop = true
        a.ZIndex = 10
        a.Size = part.Size
        a.Transparency = ESPTransparency
        a.Color3 = plr.TeamColor.Color
        a.Parent = holder
        return a
    end

    -- wait for character
    local t = 0
    repeat
        t = t + ESPUpdateDelay
        task.wait(ESPUpdateDelay)
    until (plr.Character and getRoot(plr.Character) and plr.Character:FindFirstChildOfClass("Humanoid")) or t > 10

    if not (plr.Character and getRoot(plr.Character)) then return end

    local boxes = {}
    for _, part in ipairs(plr.Character:GetChildren()) do
        if part:IsA("BasePart") then
            boxes[part] = addBox(part)
        end
    end

    -- BillboardGui
    local head = plr.Character:FindFirstChild("Head")
    local bb, label
    if head then
        bb = Instance.new("BillboardGui")
        bb.Adornee = head
        bb.AlwaysOnTop = true
        bb.Size = UDim2.new(0, 120, 0, 60)
        bb.StudsOffset = Vector3.new(0, 2, 0)
        bb.Parent = holder

        label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, 0, 1, 0)
        label.Font = Enum.Font.GothamMedium
        label.TextSize = 11
        label.TextColor3 = Color3.new(1,1,1)
        label.TextStrokeTransparency = 0.4
        label.TextYAlignment = Enum.TextYAlignment.Bottom
        label.Parent = bb
    end

    local conn, teamConn, charConn

    local function cleanup()
        if conn then conn:Disconnect() end
        if teamConn then teamConn:Disconnect() end
        if charConn then charConn:Disconnect() end
        if holder and holder.Parent then holder:Destroy() end
    end

    charConn = plr.CharacterAdded:Connect(function()
        cleanup()
        if ESPEnabled then task.wait(ESPUpdateDelay); createESP(plr) end
    end)

    teamConn = plr:GetPropertyChangedSignal("TeamColor"):Connect(function()
        cleanup()
        if ESPEnabled then task.wait(ESPUpdateDelay); createESP(plr) end
    end)

    conn = RunService.RenderStepped:Connect(function()
        if not holder.Parent then cleanup(); return end
        if not (plr.Character and getRoot(plr.Character)) then return end

        local hum = plr.Character:FindFirstChildOfClass("Humanoid")
        local lp  = Players.LocalPlayer
        local lc  = lp and lp.Character
        local lr  = lc and getRoot(lc)

        -- boxes visibility
        for part, box in pairs(boxes) do
            if box and box.Parent then
                box.Visible = showBox
                box.Transparency = ESPTransparency
                box.Color3 = plr.TeamColor.Color
            end
        end

        -- label
        if label then
            if showName or showHealth or showDistance then
                label.Visible = true
                local parts = {}
                if showName     then table.insert(parts, plr.Name) end
                if showHealth and hum then table.insert(parts, "HP " .. round(hum.Health, 0)) end
                if showDistance and lr then
                    local dist = round((lr.Position - getRoot(plr.Character).Position).Magnitude, 0)
                    table.insert(parts, dist .. " st")
                end
                label.Text = table.concat(parts, "  ·  ")
            else
                label.Visible = false
            end
        end
    end)
end

local function removeESP(plr)
    local f = CoreGui:FindFirstChild(plr.Name .. "_ESP")
    if f then f:Destroy() end
end

local function toggleESP(on)
    ESPEnabled = on
    if on then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= Players.LocalPlayer then
                createESP(plr)
            end
        end
    else
        for _, plr in ipairs(Players:GetPlayers()) do
            removeESP(plr)
        end
    end
end

-- ─── Wire toggles → logic ─────────────────────────────────────────────────────

masterBtn.MouseButton1Click:Connect(function()
    local on = getMaster()
    toggleESP(on)
    StatusDot.BackgroundColor3 = on
        and Color3.fromRGB(50, 200, 100)
        or  Color3.fromRGB(80, 80, 80)
    StatusText.Text = on and "Active" or "Off"
    StatusText.TextColor3 = on
        and Color3.fromRGB(150, 150, 150)
        or  Color3.fromRGB(100, 100, 100)
    PlayerCount.Text = on and (#Players:GetPlayers() - 1) .. " players" or ""
end)

-- update flags from row toggles (polled each frame — simple & reliable)
RunService.Heartbeat:Connect(function()
    showBox      = getBox()
    showName     = getName()
    showHealth   = getHP()
    showDistance = getDist()
end)

-- player join/leave
Players.PlayerAdded:Connect(function(plr)
    if ESPEnabled then createESP(plr) end
    if getMaster() then
        PlayerCount.Text = (#Players:GetPlayers() - 1) .. " players"
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    removeESP(plr)
    if getMaster() then
        PlayerCount.Text = (#Players:GetPlayers() - 2) .. " players"
    end
end)

resizePanel()
