local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local CONFIG = {
    Desync = false,
    DesyncOffset = Vector3.new(0, -200000, 0),
    CompensateCamera = true,
    HitboxGrow = false,
    GrowPixels = 2,
    ReapplyInterval = 0.2,
    HitboxNames = {
        "ReceiveHitbox", "ReceiverHitbox", "ReceivingHitbox",
        "BumpHitbox", "Hitbox"
    },
}

local desyncRenderConn, desyncHeartbeatConn = nil
local pendingRestore = nil

local function stopDesync()
    if desyncRenderConn then desyncRenderConn:Disconnect() desyncRenderConn = nil end
    if desyncHeartbeatConn then desyncHeartbeatConn:Disconnect() desyncHeartbeatConn = nil end
    if pendingRestore then
        local r, h, cf, cam = pendingRestore.root, pendingRestore.hum, pendingRestore.cf, pendingRestore.camOff
        if r and r.Parent then r.CFrame = cf end
        if h and h.Parent then h.CameraOffset = cam end
        pendingRestore = nil
    end
end

local function startDesync()
    if desyncRenderConn then return end
    desyncRenderConn = RunService.RenderStepped:Connect(function()
        if not CONFIG.Desync then return end
        local char = LocalPlayer.Character
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not root or not hum then return end
        local originalCF = root.CFrame
        local originalCamOff = hum.CameraOffset
        root.CFrame = originalCF * CFrame.new(CONFIG.DesyncOffset)
        if CONFIG.CompensateCamera then
            hum.CameraOffset = -CONFIG.DesyncOffset
        end
        pendingRestore = { root = root, hum = hum, cf = originalCF, camOff = originalCamOff }
    end)
    desyncHeartbeatConn = RunService.Heartbeat:Connect(function()
        if not pendingRestore then return end
        local r, h, cf, cam = pendingRestore.root, pendingRestore.hum, pendingRestore.cf, pendingRestore.camOff
        if r and r.Parent then r.CFrame = cf end
        if h and h.Parent then h.CameraOffset = cam end
        pendingRestore = nil
    end)
end

local function pixelsToStuds(part, pixels)
    local cam = workspace.CurrentCamera
    if not cam then return 0 end
    local dist = (part.Position - cam.CFrame.Position).Magnitude
    if dist < 1 then dist = 1 end
    local visibleHeight = 2 * dist * math.tan(math.rad(cam.FieldOfView) / 2)
    local studsPerPixel = visibleHeight / cam.ViewportSize.Y
    return pixels * studsPerPixel
end

local originalSizes = setmetatable({}, { __mode = "k" })

local function isTargetPart(part)
    local name = part.Name
    local parentName = part.Parent and part.Parent.Name or ""
    for _, target in ipairs(CONFIG.HitboxNames) do
        if name == target or string.find(parentName, target, 1, true) then
            return true
        end
    end
    return false
end

local function growHitboxes()
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and isTargetPart(part) then
            local base = originalSizes[part] or part.Size
            originalSizes[part] = base
            local grow = pixelsToStuds(part, CONFIG.GrowPixels)
            part.Size = base + Vector3.new(grow, grow, grow)
        end
    end
end

local function restoreHitboxes()
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            local base = originalSizes[part]
            if base then
                part.Size = base
                originalSizes[part] = nil
            end
        end
    end
end

task.spawn(function()
    while true do
        task.wait(CONFIG.ReapplyInterval)
        if CONFIG.HitboxGrow then growHitboxes() end
    end
end)

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)
    if CONFIG.HitboxGrow then growHitboxes() end
end)

local parentGui
do
    local ok, hui = pcall(function()
        return (gethui and gethui()) or nil
    end)
    if ok and hui then
        parentGui = hui
    else
        local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
        if ok2 and cg then
            parentGui = cg
        else
            parentGui = LocalPlayer:WaitForChild("PlayerGui")
        end
    end
end

pcall(function()
    local old = parentGui:FindFirstChild("PotatoVBL")
    if old then old:Destroy() end
end)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PotatoVBL"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local okParent = pcall(function() screenGui.Parent = parentGui end)
if not okParent then screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local ON_COLOR = Color3.fromRGB(46, 125, 50)
local OFF_COLOR = Color3.fromRGB(68, 68, 78)

local frame = Instance.new("Frame")
frame.Name = "Main"
frame.Size = UDim2.new(0, 260, 0, 180)
frame.Position = UDim2.new(0, 20, 0, 80)
frame.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = screenGui

local frameCorner = Instance.new("UICorner")
frameCorner.CornerRadius = UDim.new(0, 8)
frameCorner.Parent = frame

local title = Instance.new("Frame")
title.Name = "TitleBar"
title.Size = UDim2.new(1, 0, 0, 32)
title.BackgroundColor3 = Color3.fromRGB(36, 36, 44)
title.BorderSizePixel = 0
title.Parent = frame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 8)
titleCorner.Parent = title

local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.new(1, -44, 1, 0)
titleText.Position = UDim2.new(0, 10, 0, 0)
titleText.BackgroundTransparency = 1
titleText.Text = "Potato VBL"
titleText.TextColor3 = Color3.fromRGB(220, 220, 230)
titleText.TextXAlignment = Enum.TextXAlignment.Left
titleText.Font = Enum.Font.GothamBold
titleText.TextSize = 14
titleText.Parent = title

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -32, 0, 2)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(200, 200, 210)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.Parent = title

local function makeToggle(y, text)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 34)
    btn.Position = UDim2.new(0, 10, 0, y)
    btn.BackgroundColor3 = OFF_COLOR
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(240, 240, 240)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 13
    btn.AutoButtonColor = true
    btn.Parent = frame
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = btn
    return btn
end

local desyncBtn = makeToggle(42, "Desync: OFF")
local hitboxBtn = makeToggle(84, "Hitbox Grow: OFF")

local minusBtn = Instance.new("TextButton")
minusBtn.Size = UDim2.new(0, 40, 0, 30)
minusBtn.Position = UDim2.new(0, 10, 0, 128)
minusBtn.BackgroundColor3 = Color3.fromRGB(52, 52, 62)
minusBtn.BorderSizePixel = 0
minusBtn.Text = "-"
minusBtn.TextColor3 = Color3.fromRGB(240, 240, 240)
minusBtn.Font = Enum.Font.GothamBold
minusBtn.TextSize = 16
minusBtn.Parent = frame
local mc = Instance.new("UICorner")
mc.CornerRadius = UDim.new(0, 6)
mc.Parent = minusBtn

local pxLabel = Instance.new("TextLabel")
pxLabel.Size = UDim2.new(1, -110, 0, 30)
pxLabel.Position = UDim2.new(0, 55, 0, 128)
pxLabel.BackgroundTransparency = 1
pxLabel.Text = tostring(CONFIG.GrowPixels)
pxLabel.TextColor3 = Color3.fromRGB(220, 220, 230)
pxLabel.Font = Enum.Font.Gotham
pxLabel.TextSize = 13
pxLabel.Parent = frame

local plusBtn = Instance.new("TextButton")
plusBtn.Size = UDim2.new(0, 40, 0, 30)
plusBtn.Position = UDim2.new(1, -50, 0, 128)
plusBtn.BackgroundColor3 = Color3.fromRGB(52, 52, 62)
plusBtn.BorderSizePixel = 0
plusBtn.Text = "+"
plusBtn.TextColor3 = Color3.fromRGB(240, 240, 240)
plusBtn.Font = Enum.Font.GothamBold
plusBtn.TextSize = 16
plusBtn.Parent = frame
local pc = Instance.new("UICorner")
pc.CornerRadius = UDim.new(0, 6)
pc.Parent = plusBtn

local function refreshDesync()
    desyncBtn.Text = "Desync: " .. (CONFIG.Desync and "ON" or "OFF")
    desyncBtn.BackgroundColor3 = CONFIG.Desync and ON_COLOR or OFF_COLOR
end

local function refreshHitbox()
    hitboxBtn.Text = "Hitbox Grow: " .. (CONFIG.HitboxGrow and "ON" or "OFF")
    hitboxBtn.BackgroundColor3 = CONFIG.HitboxGrow and ON_COLOR or OFF_COLOR
end

desyncBtn.MouseButton1Click:Connect(function()
    CONFIG.Desync = not CONFIG.Desync
    if CONFIG.Desync then startDesync() else stopDesync() end
    refreshDesync()
end)

hitboxBtn.MouseButton1Click:Connect(function()
    CONFIG.HitboxGrow = not CONFIG.HitboxGrow
    if CONFIG.HitboxGrow then growHitboxes() else restoreHitboxes() end
    refreshHitbox()
end)

minusBtn.MouseButton1Click:Connect(function()
    CONFIG.GrowPixels = math.max(0, CONFIG.GrowPixels - 1)
    pxLabel.Text = tostring(CONFIG.GrowPixels)
    if CONFIG.HitboxGrow then
        restoreHitboxes()
        growHitboxes()
    end
end)

plusBtn.MouseButton1Click:Connect(function()
    CONFIG.GrowPixels = CONFIG.GrowPixels + 1
    pxLabel.Text = tostring(CONFIG.GrowPixels)
    if CONFIG.HitboxGrow then
        restoreHitboxes()
        growHitboxes()
    end
end)

closeBtn.MouseButton1Click:Connect(function()
    CONFIG.Desync = false
    stopDesync()
    CONFIG.HitboxGrow = false
    restoreHitboxes()
    screenGui:Destroy()
end)

local dragging, dragStart, startPos, dragInput = false, nil, nil, nil

title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

title.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta.X,
            startPos.Y.Scale,
            startPos.Y.Offset + delta.Y
        )
    end
end)

refreshDesync()
refreshHitbox()
