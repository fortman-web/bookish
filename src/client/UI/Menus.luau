--!nonstrict
-- Every menu is a Stud UI window (UI/StudWindow.luau: studded frame, glossy
-- header, grey backing, white content), built once at start-up and registered
-- with the LihFolk controller (fit-to-screen scaling, one menu at a time,
-- dimmer, gamepad focus, ButtonB to close).
--
-- Menus.Define{ name, title, theme, icon, size?, headerAction?, headerIcon?, dark?, hud?, build }
--   build(window) fills window.body once and returns refresh() or nil.
--   refresh() runs on open, and while open whenever the server state changes
--   (throttled when only Aura/Wins move). Closed menus do no work.
--   hud = { label, icon, side = "left"|"right"|"topleft"|"topbar", order, color? }
--   adds a Stud UI launcher tile (see UI/Stud.luau). "topleft" tiles are small
--   and icon-only (settings gear). "topbar" tiles sit in the stat row at the top
--   (order 0 = left of Wins, 4 = right of Rebirths: Playtime and Daily).

local Ui = require(script.Parent.Ui)
local Stud = require(script.Parent.Stud)
local StudWindow = require(script.Parent.StudWindow)
local Store = require(script.Parent.Parent.Store)

local Controller = Ui.Controller

local Menus = {}

type Def = { window: any, refresh: (() -> ())?, hud: any? }
local defs: { [string]: Def } = {}

local function runRefresh(name: string)
	local def = defs[name]
	if def and def.refresh and Store.ready then
		def.refresh()
	end
end

function Menus.Define(options: { [string]: any }): Def
	local window = StudWindow.new({
		name = options.name,
		title = options.title,
		theme = options.theme,
		icon = options.icon,
		size = options.size,
		headerAction = options.headerAction,
		headerIcon = options.headerIcon,
		bodyGap = options.bodyGap,
		dark = options.dark,
	})
	local def: Def = { window = window, refresh = nil, hud = nil }
	defs[options.name] = def
	def.refresh = options.build(window)
	Controller.register(window)
	if options.hud then
		-- Launchers are Stud UI tiles: left = 2-column grid, right = small column.
		local hud = Stud.start().Controller.hud()
		local side = options.hud.side
		local right = side == "right"
		local corner = side == "topleft"
		local topbar = side == "topbar"
		local tile = Stud.C.Tile({
			name = "Tile_" .. options.name,
			label = if corner or topbar then nil else options.hud.label,
			icon = options.hud.icon,
			color = options.hud.color or Stud.ThemeSwatch[options.theme] or "orange",
			small = right,
			sizePx = if corner then 56 elseif topbar then 62 else nil,
			order = options.hud.order,
			parent = if corner then hud.topLeft elseif topbar then hud.top elseif right then hud.right else hud.left,
			onActivated = function()
				Controller.toggle(options.name)
			end,
		})
		local shown = false
		def.hud = {
			tile = tile,
			setBadge = function(visible: boolean)
				if visible ~= shown then
					shown = visible
					tile.setBadge(if visible then "!" else nil)
				end
			end,
		}
	end
	return def
end

function Menus.Get(name: string): Def?
	return defs[name]
end

function Menus.SetBadge(name: string, visible: boolean)
	local def = defs[name]
	if def and def.hud then
		def.hud.setBadge(visible)
	end
end

function Menus.Open(name: string)
	Controller.open(name)
end

function Menus.Close(name: string?)
	if name then
		Controller.close(name)
	else
		Controller.closeAll()
	end
end

function Menus.Toggle(name: string)
	Controller.toggle(name)
end

function Menus.IsOpen(name: string): boolean
	return Controller.isOpen(name)
end

-- Re-run the open menu's refresh (throttled to 4 per second).
local pending = false
local lastRun = 0
function Menus.RefreshOpen()
	local name = Controller.getCurrent()
	if not name or pending then
		return
	end
	pending = true
	task.delay(math.max(0, 0.25 - (os.clock() - lastRun)), function()
		pending = false
		lastRun = os.clock()
		local current = Controller.getCurrent()
		if current then
			runRefresh(current)
		end
	end)
end

function Menus.Start()
	Controller.start({ displayOrder = 41 })
	Controller.onChanged(function(name: string, isOpen: boolean)
		if isOpen then
			runRefresh(name)
		end
	end)
	Store.Changed:Connect(function()
		local current = Controller.getCurrent()
		if current then
			runRefresh(current)
		end
	end)
	Store.NumbersChanged:Connect(Menus.RefreshOpen)
end

return Menus
