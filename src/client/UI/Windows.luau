--!nonstrict
-- Menu windows: one open at a time, centred, with a title bar and close
-- button. Each panel module calls Windows.Register(name, title, color, build)
-- where build(body, window) fills the body once and returns an optional
-- refresh() called on open and whenever the store changes while open.

local Kit = require(script.Parent.Kit)
local Store = require(script.Parent.Parent.Store)

local Windows = {}

type Entry = {
	frame: Frame,
	refresh: (() -> ())?,
	built: boolean,
	build: (body: Frame, entry: any) -> (() -> ())?,
	body: Frame,
}

local entries: { [string]: Entry } = {}
local openName: string? = nil
local root: ScreenGui? = nil

function Windows.Mount(screenGui: ScreenGui)
	root = screenGui
	Store.NumbersChanged:Connect(Windows.RefreshOpen)
	Store.Changed:Connect(function()
		if openName then
			local entry = entries[openName]
			if entry and entry.refresh then
				entry.refresh()
			end
		end
	end)
end

function Windows.Register(name: string, title: string, color: Color3, build: (body: Frame, entry: any) -> (() -> ())?, size: UDim2?)
	assert(root, "Windows.Mount first")
	local frame = Kit.new("Frame", {
		Name = name .. "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.53),
		Size = size or UDim2.fromOffset(700, 470),
		BackgroundColor3 = Kit.Colors.Panel,
		Visible = false,
		ZIndex = 5,
		Parent = root,
	}, {
		Kit.Corner(18),
		Kit.Stroke(4),
		Kit.Gradient(Kit.Colors.PanelLight, Kit.Colors.Panel),
	})
	local bar = Kit.new("Frame", {
		Name = "TitleBar",
		Size = UDim2.new(1, 0, 0, 54),
		BackgroundColor3 = color,
		Parent = frame,
	}, { Kit.Corner(18), Kit.Gradient(Kit.Lighten(color, 0.15), Kit.Darken(color, 0.1)) })
	-- Square off the bottom of the bar.
	Kit.new("Frame", {
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.new(0, 0, 1, -18),
		BackgroundColor3 = Kit.Darken(color, 0.1),
		BorderSizePixel = 0,
		Parent = bar,
	})
	Kit.Label({ Parent = bar, Text = title, Size = UDim2.new(1, -120, 1, -10), Position = UDim2.fromOffset(18, 5), TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 36 })
	Kit.Button({ Parent = bar, Text = "X", Color = Kit.Colors.Bad, Size = UDim2.fromOffset(46, 42), Position = UDim2.new(1, -54, 0, 6) }, function()
		Windows.Close()
	end)
	local body = Kit.new("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 62),
		Size = UDim2.new(1, -24, 1, -74),
		Parent = frame,
	})
	entries[name] = { frame = frame, build = build, built = false, body = body, refresh = nil }
end

-- Re-runs the open window's refresh (throttled to twice a second), e.g.
-- when Wins change and price buttons should turn green.
local lastRefresh = 0
local pending = false
function Windows.RefreshOpen()
	if not openName or pending then
		return
	end
	local wait = 0.5 - (os.clock() - lastRefresh)
	pending = true
	task.delay(math.max(0, wait), function()
		pending = false
		lastRefresh = os.clock()
		local entry = openName and entries[openName]
		if entry and entry.refresh then
			entry.refresh()
		end
	end)
end

function Windows.IsOpen(name: string): boolean
	return openName == name
end

function Windows.Open(name: string)
	local entry = entries[name]
	if not entry then
		return
	end
	if openName and openName ~= name then
		entries[openName].frame.Visible = false
	end
	if not entry.built then
		entry.built = true
		entry.refresh = entry.build(entry.body, entry)
	end
	openName = name
	entry.frame.Visible = true
	Kit.Pop(entry.frame)
	Kit.Sound("Open", 0.4)
	if entry.refresh and Store.ready then
		entry.refresh()
	end
end

function Windows.Close()
	if openName then
		entries[openName].frame.Visible = false
		openName = nil
	end
end

function Windows.Toggle(name: string)
	if openName == name then
		Windows.Close()
	else
		Windows.Open(name)
	end
end

return Windows
