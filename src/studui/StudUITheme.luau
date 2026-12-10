--!strict
--[[
	StudUITheme
	Design tokens for the Stud UI look: candy-bright brick slabs with a studded
	face, a white top rim, a lighter bottom rim, a dark lip and a black outline,
	set on near-black panels with a light grey border.

	Every number here was measured from the reference screens at 1292 x 727
	(the "design resolution"). Author in these units; the controller scales
	the whole UI to the real screen.
]]

local Theme = {}

export type Swatch = {
	top: Color3, -- face colour at the top edge
	bottom: Color3, -- face colour at the bottom edge
	rim: Color3, -- 2 px highlight just inside the top outline
	shine: Color3, -- 2 px highlight just above the lip
	lip: Color3, -- the dark "thickness" band under the face
	glow: Color3, -- outer halo colour (used when glow is on)
	stud: Color3?, -- stud tint (defaults to a lighter face colour)
	text: Color3?, -- label colour (defaults to white)
}

local function hex(s: string): Color3
	return Color3.fromHex(s)
end

local function swatch(top: string, bottom: string, rim: string, shine: string, lip: string, glow: string?): Swatch
	return {
		top = hex(top),
		bottom = hex(bottom),
		rim = hex(rim),
		shine = hex(shine),
		lip = hex(lip),
		glow = hex(glow or top),
	}
end

-- Slab colours, sampled from the references. Names describe the colour,
-- not the use, so any game can map them to its own meaning.
Theme.Swatches = {
	green = swatch("#86F81E", "#3BCF24", "#F2FFD6", "#5FE061", "#12971A", "#7CFF3C"),
	red = swatch("#FF2D2D", "#DE0A0A", "#FFE4E3", "#FF4B48", "#A30000", "#FF3B3B"),
	coral = swatch("#F26462", "#D8302E", "#FFB8B6", "#FF9897", "#9A1516", "#FF6A68"), -- softer red (HUD)
	yellow = swatch("#F8E23C", "#F4B51E", "#FFF5A0", "#FFED7A", "#C98402", "#FFE14A"),
	orange = swatch("#FDB24A", "#E8902C", "#FFE3BE", "#FFD592", "#9D5D1D", "#FFB34E"),
	cyan = swatch("#45DDF3", "#127BE0", "#B4F6FF", "#91EEFF", "#0F45B2", "#4FE3FF"), -- cyan into blue
	sky = swatch("#57D6F9", "#2496CC", "#C6F2FF", "#83CFFF", "#0E4E86", "#5AD8FF"),
	purple = swatch("#CA3BF7", "#9C1FE0", "#F3D6FF", "#B04DFF", "#4A1296", "#C64CFF"),
	magenta = swatch("#FC5AEE", "#C80EC0", "#FFE0FB", "#F070E6", "#6B0F66", "#FF5CF0"),
	pink = swatch("#F98AD0", "#E054A9", "#FFE0F4", "#FFB4EF", "#8E1F63", "#FF8ADB"),
	grey = swatch("#949494", "#727272", "#FEFEFE", "#A9A9A7", "#3C3C3C", "#B0B0B0"),
	dark = swatch("#333333", "#212121", "#555553", "#3A3A3A", "#0C0C0C", "#444444"),
	ice = swatch("#F4FDFF", "#A9ECF7", "#FFFFFF", "#D8FBFF", "#47A9BD", "#C8FAFF"),
	locked = swatch("#2B2A30", "#1D1C21", "#3B3A40", "#2F2E34", "#0C0B10", "#2B2A30"),
}

-- Rainbow header / featured fill: hue stops left to right (sampled).
Theme.Rainbow = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, hex("#FF4B4A")),
	ColorSequenceKeypoint.new(0.10, hex("#FF3CA4")),
	ColorSequenceKeypoint.new(0.20, hex("#E745F0")),
	ColorSequenceKeypoint.new(0.32, hex("#9C8CFF")),
	ColorSequenceKeypoint.new(0.42, hex("#66CBFF")),
	ColorSequenceKeypoint.new(0.52, hex("#2FFFBF")),
	ColorSequenceKeypoint.new(0.62, hex("#73FF42")),
	ColorSequenceKeypoint.new(0.72, hex("#D7FB11")),
	ColorSequenceKeypoint.new(0.82, hex("#F7D559")),
	ColorSequenceKeypoint.new(1.00, hex("#F84C4C")),
})
Theme.Swatches.rainbow = swatch("#FFFFFF", "#FFFFFF", "#FFFFFF", "#FFFFFF", "#9D1F2A", "#FF6AD5")

-- Neutral surfaces.
Theme.Palette = {
	outline = hex("#0B0A0F"), -- every outline and text stroke
	panel = hex("#16151B"), -- window body
	panelBorder = hex("#B9B0AB"), -- 2 px light grey border inside the panel outline
	panelDeep = hex("#0E0D12"), -- recessed areas, toggle tracks
	divider = hex("#3A3940"),
	white = hex("#FFFFFF"),
	textDim = hex("#BDBAC4"),
	-- Accent text colours (stat numbers, highlights, warnings)
	gold = hex("#FFD23A"),
	orangeText = hex("#FFAE2B"),
	greenText = hex("#8CFF3A"),
	cyanText = hex("#4FD8FF"),
	pinkText = hex("#FF5CF0"),
	redText = hex("#FF3B3B"),
	robux = hex("#8CFF3A"),
	toggleTrack = hex("#261410"),
	toggleRim = hex("#66534C"),
}

-- Fonts: one heavy rounded face (built into Roblox, no download, no flash).
Theme.Fonts = {
	heavy = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal),
	heavyItalic = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic),
	body = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy, Enum.FontStyle.Normal),
	bodyItalic = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic),
}

export type TextStyleName = "title" | "titleLarge" | "hudLarge" | "button" | "buttonLarge" | "label" | "body" | "small" | "tiny" | "stat" | "statSmall" | "caption"
export type TextSpec = { font: Font, size: number, stroke: number }

-- Sizes measured from the references (design px).
Theme.Text = {
	titleLarge = { font = Theme.Fonts.heavy, size = 44, stroke = 3 }, -- big window titles (shop)
	title = { font = Theme.Fonts.heavy, size = 42, stroke = 3 }, -- window titles
	hudLarge = { font = Theme.Fonts.heavy, size = 34, stroke = 3 }, -- the focal top-bar button
	buttonLarge = { font = Theme.Fonts.heavy, size = 30, stroke = 3 },
	button = { font = Theme.Fonts.heavy, size = 24, stroke = 2.5 },
	label = { font = Theme.Fonts.heavy, size = 22, stroke = 2.5 }, -- tile captions, top-bar buttons
	body = { font = Theme.Fonts.heavy, size = 21, stroke = 2 }, -- dialog text
	small = { font = Theme.Fonts.heavy, size = 17, stroke = 2 }, -- notices, chips
	tiny = { font = Theme.Fonts.heavy, size = 14, stroke = 1.5 }, -- tile sub-captions
	stat = { font = Theme.Fonts.heavyItalic, size = 30, stroke = 2.5 }, -- HUD numbers
	statSmall = { font = Theme.Fonts.heavyItalic, size = 18, stroke = 2 },
	caption = { font = Theme.Fonts.heavy, size = 15, stroke = 1.5 }, -- smallest allowed
} :: { [TextStyleName]: TextSpec }

Theme.MinTextSize = 12

-- Geometry (design px).
Theme.Size = {
	design = Vector2.new(1292, 727), -- the screen size the references were measured at
	outline = 2, -- black outline around every slab
	rim = 2, -- top white rim / bottom shine
	lip = 4, -- default lip (popup buttons 3, HUD buttons 5-6)
	lipLarge = 6,
	radiusSharp = 2, -- popup buttons, headers, chips
	radiusRound = 7, -- HUD buttons and launcher tiles
	pitch = 22, -- stud spacing on buttons
	pitchLarge = 28, -- stud spacing on headers and big cards
	stud = 11, -- stud square (buttons)
	studLarge = 13,
	button = Vector2.new(160, 52), -- popup action button (Yes / No / Claim)
	hudButton = Vector2.new(144, 57), -- top bar button
	hudButtonLarge = Vector2.new(156, 68), -- focal top bar button
	tile = 84, -- left launcher tile
	tileSmall = 68, -- right column tile
	tileGap = 8,
	close = 54, -- close button (square)
	header = 75, -- window header height incl. outline and lip
	headerLarge = 86,
	panelBorder = 2,
	touchMin = 44, -- smallest drawn tap target on touch, in real pixels
	screenMargin = 22,
	notice = 34, -- notification bar height
	progress = 34,
	rewardTile = 84,
	toggle = Vector2.new(160, 38),
}

Theme.Motion = {
	press = 0.06,
	release = 0.14,
	hoverScale = 1.05,
	pressScale = 0.95,
	open = 0.22, -- window pop: 0.8 -> 1, Back Out
	openFrom = 0.8,
	close = 0.12,
	sweepPeriod = 2.6, -- shine sweep across featured slabs
	sweepPause = 1.8,
	badgeBob = 0.6,
	notice = 3.2,
}

Theme.Sounds = {
	click = "",
	hover = "",
	open = "",
	close = "",
	claim = "",
	error = "",
}

local reducedOverride: boolean? = nil
function Theme.setReducedMotion(value: boolean?)
	reducedOverride = value
end
function Theme.isReducedMotion(): boolean
	if reducedOverride ~= nil then
		return reducedOverride
	end
	local ok, value = pcall(function()
		return (game:GetService("GuiService") :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end
Theme.muted = false

-- Optional light outline for slabs instead of the black one, e.g.
-- Theme.SlabEdge = { color = Color3.fromHex("#E4E4EA"), thickness = 1.5, transparency = 0.2 }
Theme.SlabEdge = nil :: { color: Color3, thickness: number, transparency: number }?

-- Buttons (interactive slabs) get a soft coloured glow and a stationary shine
-- when these are on. Off by default: the kit's rule is one focal item per screen.
Theme.GlowButtons = false
Theme.ShineButtons = false

-- Look up a named swatch, or derive one from any Color3 so a game can use
-- its own colours and still get the full rim / lip / glow treatment.
function Theme.swatch(value: string | Color3 | Swatch): Swatch
	if typeof(value) == "Color3" then
		return Theme.fromColor(value)
	elseif type(value) == "string" then
		local s = Theme.Swatches[value]
		assert(s, `[StudUI] unknown swatch "{value}"`)
		return s
	end
	return value :: Swatch
end

function Theme.fromColor(c: Color3): Swatch
	local h, s, v = c:ToHSV()
	local top = Color3.fromHSV(h, math.max(0, s - 0.06), math.min(1, v + 0.08))
	local bottom = Color3.fromHSV(h, math.min(1, s + 0.06), v * 0.86)
	return {
		top = top,
		bottom = bottom,
		rim = top:Lerp(Color3.new(1, 1, 1), 0.72),
		shine = top:Lerp(Color3.new(1, 1, 1), 0.35),
		lip = Color3.fromHSV(h, math.min(1, s + 0.1), v * 0.55),
		glow = top,
	}
end

function Theme.faceSequence(s: Swatch): ColorSequence
	return ColorSequence.new(s.top, s.bottom)
end

-- 1250 -> "1,250"; 1250000 -> "1.25M"
local SUFFIXES = { "K", "M", "B", "T", "Qa", "Qi" }
function Theme.formatShort(n: number): string
	if n < 1000 then
		return tostring(math.floor(n))
	end
	local i = math.min(math.floor(math.log10(n) / 3), #SUFFIXES)
	local v = n / 10 ^ (i * 3)
	local text = if v >= 100 then tostring(math.floor(v)) elseif v >= 10 then string.format("%.1f", v) else string.format("%.2f", v)
	if string.find(text, "%.") then
		text = (string.gsub(text, "0+$", ""))
		text = (string.gsub(text, "%.$", ""))
	end
	return text .. SUFFIXES[i]
end

function Theme.formatComma(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

return Theme
