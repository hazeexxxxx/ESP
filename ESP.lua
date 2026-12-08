local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local CoreGui          = game:GetService("CoreGui")

local LP   = Players.LocalPlayer
local genv = (getgenv and getgenv()) or _G

if genv.ESP_UNLOAD then pcall(genv.ESP_UNLOAD) end

local guiParent = CoreGui
do
    local ok, p = pcall(function() return gethui and gethui() or CoreGui end)
    if ok and p then guiParent = p end
end

local cfg = {
    enabled      = false,
    box3d        = true,
    chams        = true,
    name         = true,
    health       = true,
    distance     = true,
    lookDir      = false,
    tracer       = false,
    tracerOrigin = "Bottom",
    teamCheck    = false,
    maxDist      = 500,
    transparency = 0.5,
    colorEnemy   = Color3.fromRGB(255, 65, 65),
    colorTeam    = Color3.fromRGB(65, 180, 255),
    colorTracer  = Color3.fromRGB(255, 255, 255),
}

local T = {
    bg      = Color3.fromRGB(17, 17, 19),
    surface = Color3.fromRGB(26, 26, 29),
    stroke  = Color3.fromRGB(48, 48, 54),
    text    = Color3.fromRGB(228, 228, 232),
    muted   = Color3.fromRGB(125, 125, 135),
    accent  = Color3.fromRGB(64, 128, 255),
    off     = Color3.fromRGB(58, 58, 64),
    danger  = Color3.fromRGB(235, 90, 90),
}

local PRESETS = {
    Color3.fromRGB(255, 65, 65),   Color3.fromRGB(255, 150, 40),
    Color3.fromRGB(255, 215, 60),  Color3.fromRGB(80, 220, 110),
    Color3.fromRGB(60, 210, 230),  Color3.fromRGB(65, 180, 255),
    Color3.fromRGB(170, 100, 255), Color3.fromRGB(255, 255, 255),
}

local conns = {}
local function track(c) conns[#conns + 1] = c; return c end

local function make(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props) do inst[k] = v end
    inst.Parent = parent
    return inst
end
local function corner(p, r) return make("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local function stroke(p, color, th)
    return make("UIStroke", {
        Color = color, Thickness = th or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, p)
end
local function isPtr(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch
end
local function isMv(i)
    return i.UserInputType == Enum.UserInputType.MouseMovement
        or i.UserInputType == Enum.UserInputType.Touch
end
local function round(n) return math.floor(n + 0.5) end

local gui = make("ScreenGui", {
    Name = "ESPUI", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
}, guiParent)

local overlay = make("Frame", {
    Name = "Overlay", BackgroundTransparency = 1, BorderSizePixel = 0,
    Size = UDim2.fromScale(1, 1), Active = false, ZIndex = 1,
}, gui)

local world = make("Folder", { Name = "ESPWorld" }, guiParent)

local function dragify(handle, target, onTap)
    local dragging, moved = false, false
    local startPt, startPos
    track(handle.InputBegan:Connect(function(i)
        if isPtr(i) then
            dragging, moved = true, false
            startPt, startPos = i.Position, target.Position
            local c; c = i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    c:Disconnect()
                    if not moved and onTap then onTap() end
                end
            end)
        end
    end))
    track(UserInputService.InputChanged:Connect(function(i)
        if dragging and isMv(i) then
            local d = i.Position - startPt
            if d.Magnitude > 8 then moved = true end
            if moved then
                local vp = workspace.CurrentCamera.ViewportSize
                local sz = target.AbsoluteSize
                target.Position = UDim2.fromOffset(
                    math.clamp(startPos.X.Offset + d.X, 0, math.max(vp.X - sz.X, 0)),
                    math.clamp(startPos.Y.Offset + d.Y, 0, math.max(vp.Y - sz.Y, 0))
                )
            end
        end
    end))
end

local PW      = 280
local HEADER  = 44
local vpY     = workspace.CurrentCamera.ViewportSize.Y
local bodyH   = math.clamp(vpY - 150, 150, 330)

local panel = make("Frame", {
    Name = "Panel", Size = UDim2.fromOffset(PW, HEADER + bodyH),
    Position = UDim2.fromOffset(12, 48), BackgroundColor3 = T.bg,
    BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 10,
}, gui)
corner(panel, 12)
stroke(panel, T.stroke, 1)

local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, HEADER), BackgroundColor3 = T.surface,
    BorderSizePixel = 0, Active = true,
}, panel)
corner(header, 11)

make("Frame", {
    AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
    Size = UDim2.new(1, 0, 0, 11), BackgroundColor3 = T.surface,
    BorderSizePixel = 0,
}, header)

make("TextLabel", {
    Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0, 60, 1, 0),
    BackgroundTransparency = 1, Text = "ESP", Font = Enum.Font.GothamBold,
    TextSize = 15, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local body = make("ScrollingFrame", {
    Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(1, 0, 1, -HEADER),
    BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 3, ScrollBarImageColor3 = T.stroke,
    CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
}, panel)
make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, body)
make("UIPadding", { PaddingBottom = UDim.new(0, 8) }, body)

local order = 0
local function nxt() order = order + 1; return order end

local function mkSwitch(parent, initial, onToggle)
    local trk = make("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(42, 24),
        Text = "", AutoButtonColor = false, BackgroundColor3 = T.off, BorderSizePixel = 0,
    }, parent)
    corner(trk, 12)
    local thumb = make("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(18, 18),
        Position = UDim2.new(0, 3, 0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, trk)
    corner(thumb, 9)
    local state = initial
    local function render(animate)
        local ti = TweenInfo.new(animate and 0.15 or 0, Enum.EasingStyle.Quad)
        TweenService:Create(trk, ti, { BackgroundColor3 = state and T.accent or T.off }):Play()
        TweenService:Create(thumb, ti, {
            Position = state and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        }):Play()
    end
    track(trk.Activated:Connect(function()
        state = not state
        render(true)
        onToggle(state)
    end))
    render(false)
    return trk
end

local function secHead(text)
    local l = make("TextLabel", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1,
        Text = string.upper(text), Font = Enum.Font.GothamBold, TextSize = 10,
        TextColor3 = T.muted, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Bottom, LayoutOrder = nxt(),
    }, body)
    make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingBottom = UDim.new(0, 4) }, l)
end

local function ctlToggle(label, key)
    local row = make("Frame", {
        Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, LayoutOrder = nxt(),
    }, body)
    make("TextLabel", {
        Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -80, 1, 0),
        BackgroundTransparency = 1, Text = label, Font = Enum.Font.Gotham,
        TextSize = 13, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local sw = mkSwitch(row, cfg[key], function(v) cfg[key] = v end)
    sw.Position = UDim2.new(1, -14, 0.5, 0)
end

local function ctlSlider(label, key, min, max, step, fmt)
    local row = make("Frame", {
        Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1, LayoutOrder = nxt(),
    }, body)
    make("TextLabel", {
        Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -90, 0, 18),
        BackgroundTransparency = 1, Text = label, Font = Enum.Font.Gotham,
        TextSize = 13, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local valLbl = make("TextLabel", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 6),
        Size = UDim2.fromOffset(72, 18), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = T.accent,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, row)
    local hit = make("TextButton", {
        Position = UDim2.fromOffset(14, 28), Size = UDim2.new(1, -28, 0, 28),
        BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
    }, row)
    local trk = make("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = T.off, BorderSizePixel = 0,
    }, hit)
    corner(trk, 2)
    local fill = make("Frame", {
        Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.accent, BorderSizePixel = 0,
    }, trk)
    corner(fill, 2)
    local knob = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(20, 20),
        Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0, ZIndex = 2,
    }, trk)
    corner(knob, 10)

    local function render()
        local pct = math.clamp((cfg[key] - min) / (max - min), 0, 1)
        fill.Size = UDim2.fromScale(pct, 1)
        knob.Position = UDim2.fromScale(pct, 0.5)
        valLbl.Text = string.format(fmt, cfg[key])
    end
    local function update(x)
        local w = math.max(hit.AbsoluteSize.X, 1)
        local t = math.clamp((x - hit.AbsolutePosition.X) / w, 0, 1)
        local v = math.floor((min + t * (max - min)) / step + 0.5) * step
        cfg[key] = math.clamp(v, min, max)
        render()
    end

    local dragging = false
    track(hit.InputBegan:Connect(function(i)
        if isPtr(i) then
            dragging = true
            body.ScrollingEnabled = false
            update(i.Position.X)
            local c; c = i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    body.ScrollingEnabled = true
                    c:Disconnect()
                end
            end)
        end
    end))
    track(UserInputService.InputChanged:Connect(function(i)
        if dragging and isMv(i) then update(i.Position.X) end
    end))
    render()
end

local function ctlSeg(label, key, options)
    local row = make("Frame", {
        Size = UDim2.new(1, 0, 0, 66), BackgroundTransparency = 1, LayoutOrder = nxt(),
    }, body)
    make("TextLabel", {
        Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 18),
        BackgroundTransparency = 1, Text = label, Font = Enum.Font.Gotham,
        TextSize = 13, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local seg = make("Frame", {
        Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 32),
        BackgroundColor3 = T.surface, BorderSizePixel = 0,
    }, row)
    corner(seg, 8)
    local n, buttons = #options, {}
    local function render()
        for opt, b in pairs(buttons) do
            local on = (cfg[key] == opt)
            b.BackgroundTransparency = on and 0 or 1
            b.TextColor3 = on and Color3.new(1, 1, 1) or T.muted
        end
    end
    for i, opt in ipairs(options) do
        local b = make("TextButton", {
            Position = UDim2.new((i - 1) / n, 3, 0, 3), Size = UDim2.new(1 / n, -6, 1, -6),
            BackgroundColor3 = T.accent, AutoButtonColor = false, Text = opt,
            Font = Enum.Font.GothamMedium, TextSize = 12, BorderSizePixel = 0,
        }, seg)
        corner(b, 6)
        buttons[opt] = b
        track(b.Activated:Connect(function() cfg[key] = opt; render() end))
    end
    render()
end

local function ctlColor(label, key)
    local row = make("Frame", {
        Size = UDim2.new(1, 0, 0, 68), BackgroundTransparency = 1, LayoutOrder = nxt(),
    }, body)
    make("TextLabel", {
        Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 18),
        BackgroundTransparency = 1, Text = label, Font = Enum.Font.Gotham,
        TextSize = 13, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local rings = {}
    local function render()
        for c, s in pairs(rings) do s.Enabled = (cfg[key] == c) end
    end
    for i, c in ipairs(PRESETS) do
        local b = make("TextButton", {
            Position = UDim2.fromOffset(14 + (i - 1) * 31, 34), Size = UDim2.fromOffset(26, 26),
            BackgroundColor3 = c, Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        }, row)
        corner(b, 13)
        local s = stroke(b, Color3.new(1, 1, 1), 2)
        s.Enabled = false
        rings[c] = s
        track(b.Activated:Connect(function() cfg[key] = c; render() end))
    end
    render()
end

secHead("Visuals")
ctlToggle("Box 3D", "box3d")
ctlToggle("Chams", "chams")
ctlToggle("Name", "name")
ctlToggle("Health", "health")
ctlToggle("Distance", "distance")
ctlToggle("Look direction", "lookDir")

secHead("Tracer")
ctlToggle("Tracer", "tracer")
ctlSeg("Origin", "tracerOrigin", { "Bottom", "Center", "Top" })

secHead("Filter")
ctlToggle("Team check (hide teammates)", "teamCheck")
ctlSlider("Max distance", "maxDist", 50, 2000, 25, "%d st")
ctlSlider("Chams transparency", "transparency", 0, 1, 0.05, "%.2f")

secHead("Colors")
ctlColor("Enemy", "colorEnemy")
ctlColor("Team", "colorTeam")
ctlColor("Tracer", "colorTracer")

do
    local wrap = make("Frame", {
        Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, LayoutOrder = nxt(),
    }, body)
    local ub = make("TextButton", {
        Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 38),
        BackgroundColor3 = T.surface, Text = "Unload ESP", Font = Enum.Font.GothamMedium,
        TextSize = 13, TextColor3 = T.danger, AutoButtonColor = false, BorderSizePixel = 0,
    }, wrap)
    corner(ub, 8)
    stroke(ub, T.stroke, 1)
    track(ub.Activated:Connect(function() if genv.ESP_UNLOAD then genv.ESP_UNLOAD() end end))
end

local bubble = make("TextButton", {
    Name = "Bubble", Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(12, 48),
    BackgroundColor3 = T.bg, Text = "ESP", Font = Enum.Font.GothamBold, TextSize = 12,
    TextColor3 = T.accent, AutoButtonColor = false, BorderSizePixel = 0,
    Visible = false, ZIndex = 10,
}, gui)
corner(bubble, 24)
stroke(bubble, T.stroke, 1)

local function minimize()
    bubble.Position = panel.Position
    panel.Visible, bubble.Visible = false, true
end
local function restore()
    local vp = workspace.CurrentCamera.ViewportSize
    panel.Position = UDim2.fromOffset(
        math.clamp(bubble.Position.X.Offset, 0, math.max(vp.X - PW, 0)),
        math.clamp(bubble.Position.Y.Offset, 0, math.max(vp.Y - panel.AbsoluteSize.Y, 0))
    )
    bubble.Visible, panel.Visible = false, true
end

local minBtn = make("TextButton", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
    Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1, Text = "–",
    Font = Enum.Font.GothamBold, TextSize = 20, TextColor3 = T.muted, AutoButtonColor = false,
}, header)
track(minBtn.Activated:Connect(minimize))

make("TextLabel", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -100, 0.5, 0),
    Size = UDim2.fromOffset(50, 20), BackgroundTransparency = 1, Text = "Enable",
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = T.muted,
    TextXAlignment = Enum.TextXAlignment.Right,
}, header)

local clearAll
local masterSw = mkSwitch(header, false, function(v)
    cfg.enabled = v
    if not v and clearAll then clearAll() end
end)
masterSw.Position = UDim2.new(1, -46, 0.5, 0)

dragify(header, panel)
dragify(bubble, bubble, restore)

local store = {}

local function rootOf(char)
    return char:FindFirstChild("HumanoidRootPart")
        or char.PrimaryPart
        or char:FindFirstChildWhichIsA("BasePart")
end

local function hpCol(pct)
    if pct > 0.5 then
        local t = (pct - 0.5) * 2
        return Color3.fromRGB(round(255 * (1 - t)), 220, 60)
    end
    return Color3.fromRGB(220, round(200 * pct * 2), 40)
end

local function w2s(pos)
    local v = workspace.CurrentCamera:WorldToViewportPoint(pos)
    return Vector2.new(v.X, v.Y), v.Z > 0
end

local function mkLine()
    return make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0,
        BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 1,
    }, overlay)
end
local function putLine(f, a, b, color, thickness)
    local d = b - a
    f.Visible = true
    f.BackgroundColor3 = color
    f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
    f.Size = UDim2.fromOffset(d.Magnitude, thickness)
    f.Rotation = math.deg(math.atan2(d.Y, d.X))
end

local BOX_SIZE   = Vector3.new(4, 5.7, 2.5)
local BOX_OFFSET = Vector3.new(0, -0.15, 0)
local NEAR       = 0.1

local CORNERS = {}
for ix = -1, 1, 2 do
    for iy = -1, 1, 2 do
        for iz = -1, 1, 2 do
            table.insert(CORNERS, Vector3.new(ix, iy, iz) * 0.5)
        end
    end
end

local EDGES = {}
for i = 1, #CORNERS do
    for j = i + 1, #CORNERS do
        local d = CORNERS[i] - CORNERS[j]
        local diff = (d.X ~= 0 and 1 or 0) + (d.Y ~= 0 and 1 or 0) + (d.Z ~= 0 and 1 or 0)
        if diff == 1 then table.insert(EDGES, { i, j }) end
    end
end

local function clipNear(camCF, a, b)
    local ca, cb = camCF:PointToObjectSpace(a), camCF:PointToObjectSpace(b)
    local nz = -NEAR
    if ca.Z > nz and cb.Z > nz then return nil end
    if ca.Z > nz then a = a:Lerp(b, (nz - ca.Z) / (cb.Z - ca.Z))
    elseif cb.Z > nz then b = b:Lerp(a, (nz - cb.Z) / (ca.Z - cb.Z)) end
    return a, b
end

local function dropESP(plr)
    local d = store[plr]
    if not d then return end
    pcall(function() d.holder:Destroy() end)
    pcall(function() d.tracer:Destroy() end)
    pcall(function() d.look:Destroy() end)
    pcall(function() d.hpWrap:Destroy() end)
    if d.edges then
        for _, e in ipairs(d.edges) do pcall(function() e:Destroy() end) end
    end
    store[plr] = nil
end

clearAll = function()
    for plr in pairs(store) do dropESP(plr) end
end

local function label(parent, y, h, font, size, color)
    return make("TextLabel", {
        Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h),
        BackgroundTransparency = 1, Font = font, TextSize = size, TextColor3 = color,
        TextStrokeTransparency = 0.3, TextStrokeColor3 = Color3.new(0, 0, 0), Text = "",
    }, parent)
end

local function mkESP(plr)
    dropESP(plr)
    local char = plr.Character
    if not char then return end
    local root = rootOf(char)
    local hum  = char:FindFirstChildOfClass("Humanoid")
    local head = char:FindFirstChild("Head")
    if not (root and hum and head) then return end

    local holder = make("Folder", { Name = plr.Name }, world)

    local boxes = {}
    for _, part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") then
            boxes[part] = make("BoxHandleAdornment", {
                Name = "Box", Adornee = part, AlwaysOnTop = true, ZIndex = 10,
                Size = part.Size, Color3 = cfg.colorEnemy, Transparency = cfg.transparency,
                Visible = false,
            }, holder)
        end
    end

    local bb = make("BillboardGui", {
        Adornee = head, AlwaysOnTop = true, Size = UDim2.fromOffset(200, 32),
        StudsOffset = Vector3.new(0, 2.5, 0), Enabled = false,
    }, holder)

    local hpWrap = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(60, 22),
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 2,
    }, overlay)
    local barBg = make("Frame", {
        Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Color3.fromRGB(14, 14, 17),
        BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 2,
    }, hpWrap)
    corner(barBg, 3)
    stroke(barBg, Color3.new(0, 0, 0), 1)
    local barFill = make("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(80, 220, 110),
        BorderSizePixel = 0, ZIndex = 3,
    }, barBg)
    corner(barFill, 3)
    local hpTxt = make("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8),
        Size = UDim2.fromOffset(100, 13), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 11, Text = "",
        TextColor3 = Color3.fromRGB(80, 220, 110),
        TextStrokeTransparency = 0.3, TextStrokeColor3 = Color3.new(0, 0, 0), ZIndex = 2,
    }, hpWrap)

    local edges = {}
    for i = 1, #EDGES do edges[i] = mkLine() end

    store[plr] = {
        edges   = edges,
        char    = char,
        holder  = holder,
        boxes   = boxes,
        bb      = bb,
        hpWrap  = hpWrap,
        hpFill  = barFill,
        hpLbl   = hpTxt,
        nameLbl = label(bb, 0, 16, Enum.Font.GothamBold, 13, Color3.new(1, 1, 1)),
        distLbl = label(bb, 17, 14, Enum.Font.Gotham, 11, Color3.fromRGB(190, 190, 195)),
        tracer  = mkLine(),
        look    = mkLine(),
    }
end

local function hideP(plr)
    local d = store[plr]
    if not d then return end
    d.bb.Enabled = false
    d.hpWrap.Visible = false
    for _, b in pairs(d.boxes) do b.Visible = false end
    d.tracer.Visible = false
    d.look.Visible = false
    for _, e in ipairs(d.edges) do e.Visible = false end
end

local function updPlayer(plr, lr, vp)
    local char = plr.Character
    local root = char and rootOf(char)
    local hum  = char and char:FindFirstChildOfClass("Humanoid")
    local head = char and char:FindFirstChild("Head")

    local sameTeam = plr.Team ~= nil and LP.Team ~= nil and plr.Team == LP.Team
    local dist = (lr and root) and round((lr.Position - root.Position).Magnitude) or 0

    local show = root and hum and head and hum.Health > 0
        and dist <= cfg.maxDist and not (cfg.teamCheck and sameTeam)
    if not show then hideP(plr); return end

    local d = store[plr]
    if not d or d.char ~= char then
        mkESP(plr)
        d = store[plr]
        if not d then return end
    end

    local color = sameTeam and cfg.colorTeam or cfg.colorEnemy
    local rootSP, rootFront = w2s(root.Position)
    local headSP, headFront = w2s(head.Position + Vector3.new(0, head.Size.Y / 2, 0))

    for part, box in pairs(d.boxes) do
        if part.Parent ~= char then
            box:Destroy(); d.boxes[part] = nil
        else
            box.Visible = cfg.chams
            box.Color3 = color
            box.Transparency = cfg.transparency
        end
    end

    local camCF = workspace.CurrentCamera.CFrame
    local cf = root.CFrame * CFrame.new(BOX_OFFSET)
    local pts = {}
    local allFront, minX, maxX, maxY = true, math.huge, -math.huge, -math.huge
    for i, c in ipairs(CORNERS) do
        local wp = cf:PointToWorldSpace(c * BOX_SIZE)
        pts[i] = wp
        local sp, front = w2s(wp)
        if front then
            minX = math.min(minX, sp.X)
            maxX = math.max(maxX, sp.X)
            maxY = math.max(maxY, sp.Y)
        else
            allFront = false
        end
    end

    if cfg.box3d then
        for i, e in ipairs(EDGES) do
            local a, b = clipNear(camCF, pts[e[1]], pts[e[2]])
            if a then
                putLine(d.edges[i], (w2s(a)), (w2s(b)), color, 1.5)
            else
                d.edges[i].Visible = false
            end
        end
    else
        for _, e in ipairs(d.edges) do e.Visible = false end
    end

    d.bb.Enabled = rootFront and (cfg.name or cfg.distance)
    if d.bb.Enabled then
        d.nameLbl.Visible = cfg.name
        d.nameLbl.TextColor3 = color
        d.nameLbl.Text = (plr.DisplayName ~= plr.Name)
            and (plr.DisplayName .. " (" .. plr.Name .. ")") or plr.Name

        d.distLbl.Visible = cfg.distance
        d.distLbl.Text = dist .. " studs"
    end

    d.hpWrap.Visible = rootFront and cfg.health
    if d.hpWrap.Visible then
        local cx, bw, by
        if allFront and maxX > minX then
            cx, bw, by = (minX + maxX) / 2, math.clamp(maxX - minX, 40, 110), maxY
        else
            local fsp = w2s(root.Position + Vector3.new(0, -3.15, 0))
            cx, bw, by = fsp.X, 50, fsp.Y
        end
        local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        local hc = hpCol(pct)
        d.hpWrap.Position = UDim2.fromOffset(round(cx), round(by) + 5)
        d.hpWrap.Size = UDim2.fromOffset(round(bw), 22)
        d.hpFill.Size = UDim2.fromScale(pct, 1)
        d.hpFill.BackgroundColor3 = hc
        d.hpLbl.Text = round(hum.Health) .. " HP"
        d.hpLbl.TextColor3 = hc
    end

    if cfg.tracer and rootFront then
        local origin
        if cfg.tracerOrigin == "Center" then
            origin = Vector2.new(vp.X / 2, vp.Y / 2)
        elseif cfg.tracerOrigin == "Top" then
            origin = Vector2.new(vp.X / 2, 0)
        else
            origin = Vector2.new(vp.X / 2, vp.Y)
        end
        putLine(d.tracer, origin, rootSP, cfg.colorTracer, 1.5)
    else
        d.tracer.Visible = false
    end

    if cfg.lookDir and headFront then
        local tipSP, tipFront = w2s(head.Position + head.CFrame.LookVector * 4)
        if tipFront then
            putLine(d.look, headSP, tipSP, Color3.fromRGB(255, 200, 0), 2)
        else
            d.look.Visible = false
        end
    else
        d.look.Visible = false
    end
end

local renderConn = RunService.RenderStepped:Connect(function()
    if not cfg.enabled then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local lc = LP.Character
    local lr = lc and rootOf(lc)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local ok, err = pcall(updPlayer, plr, lr, vp)
            if not ok then warn("[ESP]", err) end
        end
    end
end)
track(renderConn)

track(Players.PlayerRemoving:Connect(dropESP))

genv.ESP_UNLOAD = function()
    cfg.enabled = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    clearAll()
    pcall(function() gui:Destroy() end)
    pcall(function() world:Destroy() end)
    genv.ESP_UNLOAD = nil
end
