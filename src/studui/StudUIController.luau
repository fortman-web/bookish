--!nonstrict
--[[
	StudUIController
	Owns the ScreenGuis, the HUD regions, scaling, window open / close, the
	dimmer, notices and gamepad focus.

	  Controller.start()                     -- safe to call more than once
	  local hud = Controller.hud()           -- { top, notices, left, right, bottomLeft, bottomRight }
	  Controller.register(window)            -- window from C.Window
	  Controller.open("Shop") / close / toggle / isOpen
	  Controller.notify("Not enough cash!", "red")
	  Controller.setUserScale(1.1)           -- player "bigger menus" setting

	Scale: the references were drawn at 1292 x 727, so the UI scales with
	viewport height (h / 727), limited by width on narrow screens, with a touch
	floor so tap targets stay usable on phones.
]]

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.StudUITheme)
local C = require(script.Parent.StudUIComponents)

local Controller = {}

local started = false
local mainGui: ScreenGui
local windowGui: ScreenGui
local backdropGui: ScreenGui
local dimmer: Frame
local regions = {}
local windows: { [string]: any } = {}
local openName: string? = nil
local userScale = 1
local hudScaleValue = 1
local scaleListeners = {}

local DESIGN = Theme.Size.design
local MARGIN = Theme.Size.screenMargin
local TOUCH_FLOOR = 0.62

local function isTouchFirst(): boolean
	local ok, preferred = pcall(function()
		return (UserInputService :: any).PreferredInput
	end)
	if ok and preferred ~= nil then
		return preferred == (Enum :: any).PreferredInput.Touch
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function isGamepad(): boolean
	local ok, preferred = pcall(function()
		return (UserInputService :: any).PreferredInput
	end)
	if ok and preferred ~= nil then
		return preferred == (Enum :: any).PreferredInput.Gamepad
	end
	return UserInputService.GamepadEnabled and not UserInputService.MouseEnabled
end

local function newGui(name: string, order: number, insets: Enum.ScreenInsets): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order
	gui.ScreenInsets = insets
	pcall(function()
		(gui :: any).SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
	end)
	return gui
end

local function region(name: string, anchor: Vector2, position: UDim2, size: Vector2): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.AnchorPoint = anchor
	f.Position = position
	f.Size = UDim2.fromOffset(size.X, size.Y)
	local s = Instance.new("UIScale")
	s.Name = "HudScale"
	s.Parent = f
	f.Parent = mainGui
	regions[name] = f
	return f
end

-- The HUD scale: viewport height over 727, clamped by width, raised on touch.
function Controller.computeScale(): number
	local vp = mainGui and mainGui.AbsoluteSize or workspace.CurrentCamera.ViewportSize
	if vp.Y <= 0 then
		return 1
	end
	local s = math.min(vp.Y / DESIGN.Y, vp.X / (DESIGN.X * 0.78))
	if isTouchFirst() then
		s = math.max(s, TOUCH_FLOOR)
	end
	return math.clamp(s * userScale, 0.45, 2.4)
end

function Controller.scale(): number
	return hudScaleValue
end

function Controller.onScaleChanged(fn: (number) -> ())
	table.insert(scaleListeners, fn)
end

local function fitWindow(w)
	local vp = windowGui.AbsoluteSize
	local s = hudScaleValue
	local fit = math.min((vp.X - MARGIN * 2) / w.size.X, (vp.Y - MARGIN * 2) / w.size.Y)
	w.slot.Fit.Scale = math.max(0.3, math.min(s, fit))
end

local function rescale()
	hudScaleValue = Controller.computeScale()
	for _, f in regions do
		f.HudScale.Scale = hudScaleValue
	end
	-- regions sit MARGIN real px from the edges; their contents scale
	for _, w in windows do
		fitWindow(w)
	end
	for _, fn in scaleListeners do
		task.spawn(fn, hudScaleValue)
	end
end

function Controller.setUserScale(v: number)
	userScale = math.clamp(v, 0.8, 1.3)
	if started then
		rescale()
	end
end

function Controller.start()
	if started then
		return Controller
	end
	started = true
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	backdropGui = newGui("StudUIBackdrop", 20, Enum.ScreenInsets.None)
	dimmer = Instance.new("Frame")
	dimmer.Name = "Dimmer"
	dimmer.BackgroundColor3 = Color3.new(0, 0, 0)
	dimmer.BackgroundTransparency = 1
	dimmer.Size = UDim2.fromScale(1, 1)
	dimmer.Visible = false
	dimmer.Parent = backdropGui
	backdropGui.Parent = playerGui

	mainGui = newGui("StudUI", 10, Enum.ScreenInsets.CoreUISafeInsets)
	mainGui.Parent = playerGui
	windowGui = newGui("StudUIWindows", 21, Enum.ScreenInsets.CoreUISafeInsets)
	windowGui.Parent = playerGui

	-- HUD regions (design px; each scales from its anchor)
	local top = region("Top", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 6), Vector2.new(700, 260))
	C.list(top, Enum.FillDirection.Vertical, 10, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.BackgroundTransparency = 1
	bar.Size = UDim2.new(1, 0, 0, Theme.Size.hudButtonLarge.Y + 6)
	bar.LayoutOrder = 1
	C.list(bar, Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)
	bar.Parent = top
	local notices = Instance.new("Frame")
	notices.Name = "Notices"
	notices.BackgroundTransparency = 1
	notices.Size = UDim2.new(1, 0, 0, 160)
	notices.LayoutOrder = 2
	C.list(notices, Enum.FillDirection.Vertical, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)
	notices.Parent = top
	regions.TopBar = nil

	local left = region("Left", Vector2.new(0, 0.5), UDim2.new(0, MARGIN, 0.5, -20), Vector2.new(Theme.Size.tile * 2 + Theme.Size.tileGap + 10, 420))
	C.Grid(left, Vector2.new(Theme.Size.tile, Theme.Size.tile), Theme.Size.tileGap + 4, 2).VerticalAlignment = Enum.VerticalAlignment.Center
	local right = region("Right", Vector2.new(1, 0.5), UDim2.new(1, -MARGIN, 0.5, -20), Vector2.new(Theme.Size.tileSmall + 10, 420))
	C.list(right, Enum.FillDirection.Vertical, Theme.Size.tileGap + 6, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local bottomLeft = region("BottomLeft", Vector2.new(0, 1), UDim2.new(0, MARGIN, 1, -MARGIN), Vector2.new(360, 200))
	C.list(bottomLeft, Enum.FillDirection.Vertical, 2, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Bottom)
	local bottomRight = region("BottomRight", Vector2.new(1, 1), UDim2.new(1, -MARGIN, 1, -MARGIN), Vector2.new(360, 200))
	C.list(bottomRight, Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom)

	Controller._hud = { top = bar, notices = notices, left = left, right = right, bottomLeft = bottomLeft, bottomRight = bottomRight, gui = mainGui }

	mainGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	pcall(function()
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(rescale)
	end)
	rescale()

	-- ButtonB closes the open window (Escape belongs to Roblox)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB and openName then
			Controller.close(openName)
		end
	end)
	-- clicking the dimmer closes too
	dimmer.Active = true
	dimmer.InputBegan:Connect(function(input)
		if openName and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			Controller.close(openName)
		end
	end)
	return Controller
end

function Controller.hud()
	assert(started, "[StudUI] call Controller.start() first")
	return Controller._hud
end

function Controller.register(w)
	assert(started, "[StudUI] call Controller.start() first")
	windows[w.name] = w
	w.slot.Parent = windowGui
	w.open = false
	w.requestClose = function()
		Controller.close(w.name)
	end
	fitWindow(w)
	return w
end

local function motionTween(inst: Instance, time: number, props, style, dir)
	if Theme.isReducedMotion() then
		time = 0
	end
	local t = TweenService:Create(inst, TweenInfo.new(time, style, dir), props)
	t:Play()
	return t
end

local previousSelection: GuiObject? = nil

function Controller.open(name: string)
	local w = windows[name]
	if not w or w.open then
		return
	end
	if openName and openName ~= name then
		Controller.close(openName, true)
	end
	openName = name
	w.open = true
	fitWindow(w)
	local motion = w.panel.Motion
	if not w.slot.Visible then
		motion.Scale = Theme.Motion.openFrom
	end
	w.slot.Visible = true
	motionTween(motion, Theme.Motion.open, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	dimmer.Visible = true
	motionTween(dimmer, 0.18, { BackgroundTransparency = 0.45 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	C.play("open")
	if isGamepad() then
		previousSelection = GuiService.SelectedObject
		GuiService.SelectedObject = w.defaultSelection
	end
	if w.onOpened then
		task.spawn(w.onOpened)
	end
end

function Controller.close(name: string, swapping: boolean?)
	local w = windows[name]
	if not w or not w.open then
		return
	end
	w.open = false
	if openName == name then
		openName = nil
	end
	local t = motionTween(w.panel.Motion, Theme.Motion.close, { Scale = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	t.Completed:Connect(function()
		if not w.open then
			w.slot.Visible = false
		end
	end)
	if Theme.isReducedMotion() then
		w.slot.Visible = false
	end
	if not swapping then
		local d = motionTween(dimmer, Theme.Motion.close, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		d.Completed:Connect(function()
			if not openName then
				dimmer.Visible = false
			end
		end)
		C.play("close")
		if isGamepad() and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(w.slot) then
			GuiService.SelectedObject = previousSelection
		end
	end
	if w.onClosed then
		task.spawn(w.onClosed)
	end
end

function Controller.toggle(name: string)
	local w = windows[name]
	if w and w.open then
		Controller.close(name)
	else
		Controller.open(name)
	end
end

function Controller.isOpen(name: string): boolean
	local w = windows[name]
	return w ~= nil and w.open == true
end

function Controller.window(name: string)
	return windows[name]
end

-- Notices: newest at the top of the stack, max 3, auto-dismiss.
function Controller.notify(text: string, kind: string?, duration: number?)
	assert(started, "[StudUI] call Controller.start() first")
	local stack = Controller._hud.notices
	local bars = {}
	for _, child in stack:GetChildren() do
		if child:IsA("Frame") then
			table.insert(bars, child)
		end
	end
	table.sort(bars, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	while #bars >= 3 do
		table.remove(bars):Destroy()
	end
	for _, b in bars do
		b.LayoutOrder += 1
	end
	local bar = C.Notice(text, kind or "dark", { parent = stack, order = 0 })
	local scale = Instance.new("UIScale")
	scale.Scale = if Theme.isReducedMotion() then 1 else 0.6
	scale.Parent = bar
	motionTween(scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	if kind == "red" then
		C.play("error")
	end
	task.delay(duration or Theme.Motion.notice, function()
		if bar.Parent then
			local t = motionTween(scale, 0.12, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			t.Completed:Wait()
			bar:Destroy()
		end
	end)
	return bar
end

return Controller
