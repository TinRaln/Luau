-- HWID 显示工具（兼容版）
-- 说明：gethwid / gethui / setclipboard 都是执行器扩展，不属于 Roblox 官方 API。

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local function safeCall(fn, ...)
    if type(fn) ~= "function" then
        return false, nil
    end
    return pcall(fn, ...)
end

-- 某些执行器在游戏加载早期还没有注入 API，稍等片刻再检查
local hwid
for _ = 1, 20 do
    if type(gethwid) == "function" then
        local ok, value = pcall(gethwid)
        if ok and type(value) == "string" and value ~= "" then
            hwid = value
            break
        end
    end
    task.wait(0.25)
end

if not hwid then
    warn("[HWID Tool] 当前执行器不支持 gethwid()，或获取失败")
    return
end

-- 选择 UI 容器：gethui → CoreGui → 本地玩家 PlayerGui
local function chooseContainer()
    if type(gethui) == "function" then
        local ok, ui = pcall(gethui)
        if ok and typeof(ui) == "Instance" then
            return ui
        end
    end

    local ok, coreGui = pcall(function()
        return game:GetService("CoreGui")
    end)
    if ok and coreGui then
        return coreGui
    end

    local player = Players.LocalPlayer
    if not player then
        player = Players.PlayerAdded:Wait()
    end
    return player:WaitForChild("PlayerGui", 10)
end

local container = chooseContainer()
if not container then
    warn("[HWID Tool] 找不到可用的 UI 容器")
    return
end

local old = container:FindFirstChild("HWIDToolGui")
if old then
    pcall(function() old:Destroy() end)
end

local gui = Instance.new("ScreenGui")
gui.Name = "HWIDToolGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
local parentOk = pcall(function() gui.Parent = container end)
if not parentOk or not gui.Parent then
    -- CoreGui 被执行器限制时，最后尝试 PlayerGui
    local player = Players.LocalPlayer
    local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
    if not playerGui then
        warn("[HWID Tool] 无法挂载界面；请换用支持 gethui() 的执行器")
        return
    end
    gui.Parent = playerGui
end

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.Size = UDim2.fromOffset(440, 210)
frame.BackgroundColor3 = Color3.fromRGB(30, 32, 38)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", frame)
stroke.Color = Color3.fromRGB(70, 75, 90)
stroke.Thickness = 1

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 44)
titleBar.BackgroundTransparency = 1
titleBar.Parent = frame

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(16, 0)
title.Size = UDim2.new(1, -80, 1, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextColor3 = Color3.fromRGB(235, 238, 245)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "你的设备HWID，如果复制不了截图保存"
title.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Position = UDim2.new(1, -40, 0, 6)
closeBtn.Size = UDim2.fromOffset(32, 32)
closeBtn.BackgroundColor3 = Color3.fromRGB(50, 53, 62)
closeBtn.Text = "X"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 16
closeBtn.TextColor3 = Color3.fromRGB(220, 220, 230)
closeBtn.Parent = titleBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)
closeBtn.MouseButton1Click:Connect(function() gui:Destroy() end)

local hwidLabel = Instance.new("TextLabel")
hwidLabel.Position = UDim2.fromOffset(16, 56)
hwidLabel.Size = UDim2.new(1, -32, 0, 62)
hwidLabel.BackgroundColor3 = Color3.fromRGB(22, 24, 29)
hwidLabel.BorderSizePixel = 0
hwidLabel.Font = Enum.Font.Code
hwidLabel.TextSize = 14
hwidLabel.TextWrapped = true
hwidLabel.TextXAlignment = Enum.TextXAlignment.Left
hwidLabel.TextYAlignment = Enum.TextYAlignment.Top
hwidLabel.TextColor3 = Color3.fromRGB(150, 220, 180)
hwidLabel.Text = hwidLabel.Text .. hwid
hwidLabel.Parent = frame
Instance.new("UICorner", hwidLabel).CornerRadius = UDim.new(0, 8)
local pad = Instance.new("UIPadding", hwidLabel)
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
pad.PaddingTop = UDim.new(0, 8)

local copyBtn = Instance.new("TextButton")
copyBtn.Position = UDim2.new(0, 16, 1, -56)
copyBtn.Size = UDim2.new(1, -32, 0, 40)
copyBtn.BackgroundColor3 = Color3.fromRGB(64, 128, 255)
copyBtn.BorderSizePixel = 0
copyBtn.Font = Enum.Font.GothamBold
copyBtn.TextSize = 15
copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
copyBtn.Text = "复制到剪贴板"
copyBtn.Parent = frame
Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 8)

local copyFn = type(setclipboard) == "function" and setclipboard
    or (type(toclipboard) == "function" and toclipboard or nil)
if not copyFn then
    copyBtn.Text = "当前环境不支持复制"
    copyBtn.BackgroundColor3 = Color3.fromRGB(120, 60, 60)
    copyBtn.Active = false
else
    copyBtn.MouseButton1Click:Connect(function()
        local ok = pcall(copyFn, hwid)
        copyBtn.Text = ok and "已复制 ✓" or "复制失败"
        if ok then
            copyBtn.BackgroundColor3 = Color3.fromRGB(60, 170, 110)
            task.delay(1.2, function()
                if copyBtn.Parent then
                    copyBtn.Text = "复制到剪贴板"
                    copyBtn.BackgroundColor3 = Color3.fromRGB(64, 128, 255)
                end
            end)
        end
    end)
end

-- 拖动窗口
local dragging, dragStart, startPos = false, nil, nil
titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging, dragStart, startPos = true, input.Position, frame.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if not dragging then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)
