
local UserInputService = game:GetService("UserInputService")

-- ===== 前置检查 =====
if type(gethwid) ~= "function" then
	warn("[HWID Tool] 当前执行器不支持 gethwid()")
	return
end

local hwid = gethwid()
if type(hwid) ~= "string" or hwid == "" then
	warn("[HWID Tool] 获取 HWID 失败")
	return
end

-- ===== 选择 GUI 容器（优先 gethui，回退 CoreGui）=====
local container = nil
if type(gethui) == "function" then
	local ok, ui = pcall(gethui)
	if ok and typeof(ui) == "Instance" then
		container = ui
	end
end
container = container or game:GetService("CoreGui")

-- 防重复创建
local old = container:FindFirstChild("HWIDToolGui")
if old then old:Destroy() end

-- ===== 构建 UI =====
local gui = Instance.new("ScreenGui")
gui.Name = "HWIDToolGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = container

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

-- 标题栏（可拖动）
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
title.Text = "设备 HWID"
title.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Position = UDim2.new(1, -40, 0, 6)
closeBtn.Size = UDim2.fromOffset(32, 32)
closeBtn.BackgroundColor3 = Color3.fromRGB(50, 53, 62)
closeBtn.Text = "✕"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 16
closeBtn.TextColor3 = Color3.fromRGB(220, 220, 230)
closeBtn.Parent = titleBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)

closeBtn.MouseButton1Click:Connect(function()
	gui:Destroy()
end)

-- HWID 显示（只读 TextLabel，自动换行，避免超长被截断）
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
hwidLabel.Text = hwid
hwidLabel.Parent = frame
Instance.new("UICorner", hwidLabel).CornerRadius = UDim.new(0, 8)

local pad = Instance.new("UIPadding", hwidLabel)
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
pad.PaddingTop = UDim.new(0, 8)

-- 复制按钮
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

-- ===== 复制逻辑（兼容 toclipboard）=====
local copyFn = nil
if type(setclipboard) == "function" then
	copyFn = setclipboard
elseif type(toclipboard) == "function" then
	copyFn = toclipboard
end

if not copyFn then
	copyBtn.Text = "当前环境不支持复制"
	copyBtn.BackgroundColor3 = Color3.fromRGB(120, 60, 60)
	copyBtn.Active = false
else
	copyBtn.MouseButton1Click:Connect(function()
		local ok = pcall(copyFn, hwid)
		if ok then
			copyBtn.Text = "已复制 ✓"
			copyBtn.BackgroundColor3 = Color3.fromRGB(60, 170, 110)
			task.delay(1.2, function()
				if copyBtn.Parent then
					copyBtn.Text = "复制到剪贴板"
					copyBtn.BackgroundColor3 = Color3.fromRGB(64, 128, 255)
				end
			end)
		else
			copyBtn.Text = "复制失败"
		end
	end)
end

-- ===== 窗口拖动（拖标题栏）=====
local dragging, dragStart, startPos

titleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = frame.Position
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not dragging then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then
		local delta = input.Position - dragStart
		frame.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y
		)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)
