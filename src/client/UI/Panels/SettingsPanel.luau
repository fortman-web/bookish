--!nonstrict
-- SETTINGS (theme Denim): one row per option, the whole row is the tap
-- target. Saved with the player's data. RESET (header) restores defaults.

local UI = script.Parent.Parent
local Ui = require(UI.Ui)
local Menus = require(UI.Menus)
local Settings = require(UI.Parent.Settings)

local C = Ui.C
local P = Ui.P

local SettingsPanel = {}

local ROWS = {
	{ key = "Sfx", label = "Sound effects", description = "Clicks, hits, rewards and menu sounds.", icon = "sound" },
	{ key = "Music", label = "Music", description = "Background music.", icon = "music" },
	{ key = "ReducedMotion", label = "Reduced motion", description = "No pops, spins, pulses or shakes.", icon = "motion" },
	{ key = "LargeUI", label = "Larger menus", description = "Makes menus and the HUD bigger.", icon = "scale" },
	{ key = "HideOthers", label = "Hide other players' followers", description = "Less clutter when the hub is busy.", icon = "eye" },
}

local function build(window)
	local body = window.body
	local toggles = {}
	for i, row in ROWS do
		local setting = C.SettingRow({
			label = row.label,
			description = row.description,
			icon = row.icon,
			value = Settings.Get(row.key) == true,
			layoutOrder = i,
			parent = body,
			onChanged = function(value: boolean)
				Settings.Set(row.key, value)
			end,
		})
		toggles[row.key] = setting.toggle
		if i == 1 then
			window.defaultSelection = setting.hit
		end
	end
	Ui.text("caption", "Settings are saved to your account.", { color = P.textLow, size = UDim2.new(1, 0, 0, 20), layoutOrder = 100, parent = body })

	local function refresh()
		for key, toggle in toggles do
			toggle.set(Settings.Get(key) == true, true)
		end
	end
	Settings.Changed:Connect(function(key: string, value: boolean?)
		local toggle = toggles[key]
		if toggle then
			toggle.set(value == true, true)
		end
	end)
	return refresh
end

function SettingsPanel.Register()
	Menus.Define({
		name = "Settings",
		title = "Settings",
		theme = "settings",
		icon = "settings",
		size = Vector2.new(680, 540),
		headerAction = {
			text = "RESET",
			width = 120,
			onActivated = function()
				for _, row in ROWS do
					local default = Settings.Defaults[row.key]
					if row.key == "ReducedMotion" then
						default = false
					end
					if Settings.Get(row.key) ~= default then
						Settings.Set(row.key, default == true)
					end
				end
			end,
		},
		hud = { label = "Settings", icon = "settings", side = "topleft", order = 1 },
		build = build,
	})
end

return SettingsPanel
