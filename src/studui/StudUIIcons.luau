--!strict
--[[
	StudUIIcons
	Name -> image registry. The references use painted, outlined 3D-style icons;
	those are art you make and upload. Until an icon is registered, every name
	draws a clean fallback (a glossy candy badge with an ink-outlined glyph), so
	screens read correctly with no art at all.

	Register art:  Icons.register("shop", "rbxassetid://123")
	Or fill Icons.Assets below. Never paste ids you have not uploaded or checked.

	Textures (optional, sharper and cheaper than the procedural fallbacks):
	  "stud"     a stud tile (assets/stud_tile.png in the skill), tiled on faces
	  "glow"     a soft square glow (assets/glow.png), 9-sliced behind slabs
	  "sunburst" ray burst (assets/sunburst.png)
	  "stripes"  diagonal stripe tile for progress fills (assets/stripes.png)
]]

local Theme = require(script.Parent.StudUITheme)

local Icons = {}

Icons.Assets = {} :: { [string]: string }

function Icons.register(name: string, asset: string)
	Icons.Assets[name] = asset
end

function Icons.get(name: string): string?
	local a = Icons.Assets[name]
	if a and a ~= "" then
		return a
	end
	return nil
end

function Icons.has(name: string): boolean
	return Icons.get(name) ~= nil
end

-- Fallback badges: colour + glyph. Shape "round" or "square".
type Fallback = { color: Color3, glyph: string, shape: string? }
local h = Color3.fromHex
local FALLBACK: { [string]: Fallback } = {
	shop = { color = h("#FF9A1F"), glyph = "$", shape = "square" },
	rebirth = { color = h("#FF3D5E"), glyph = "R" },
	index = { color = h("#3D8BFF"), glyph = "i", shape = "square" },
	gift = { color = h("#8A4DFF"), glyph = "G", shape = "square" },
	pets = { color = h("#FF5CC8"), glyph = "P" },
	backpack = { color = h("#C9762E"), glyph = "B", shape = "square" },
	boost = { color = h("#9FB6D6"), glyph = ">>" },
	plot = { color = h("#E0285A"), glyph = "H", shape = "square" },
	sell = { color = h("#2FBF4A"), glyph = "$", shape = "square" },
	cash = { color = h("#2FBF4A"), glyph = "$", shape = "square" },
	speed = { color = h("#3FA0FF"), glyph = ">" },
	height = { color = h("#FFB21F"), glyph = "^" },
	friends = { color = h("#FF9A1F"), glyph = "+" },
	robux = { color = h("#2B2B2B"), glyph = "R$" },
	lock = { color = h("#FFB300"), glyph = "L", shape = "square" },
	check = { color = h("#2FD35A"), glyph = "\u{2713}" },
	close = { color = h("#FF2D2D"), glyph = "X", shape = "square" },
	arrow = { color = h("#FFFFFF"), glyph = "\u{25B6}" },
	star = { color = h("#FFD23A"), glyph = "\u{2605}" },
	clover = { color = h("#2FD35A"), glyph = "4" },
	spin = { color = h("#22B8FF"), glyph = "@" },
	settings = { color = h("#7C8AA5"), glyph = "=" },
	codes = { color = h("#18C6B4"), glyph = "#", shape = "square" },
	trophy = { color = h("#FFC21F"), glyph = "1" },
	night = { color = h("#C8D2FF"), glyph = "C" },
	question = { color = h("#FFB21F"), glyph = "?" },
}

-- Let a game add or override fallback badges for its own icon names
-- (e.g. Icons.fallback("aura", Color3.fromHex("#B44DFF"), "A")).
function Icons.fallback(name: string, color: Color3, glyph: string, shape: string?)
	FALLBACK[name] = { color = color, glyph = glyph, shape = shape }
end

local function stroke(parent: Instance, thickness: number, color: Color3?)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or Theme.Palette.outline
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
end

-- Make an icon GuiObject at `size`. Registered art becomes an ImageLabel;
-- anything else becomes a fallback badge.
function Icons.make(name: string, size: UDim2): GuiObject
	local asset = Icons.get(name)
	if asset then
		local image = Instance.new("ImageLabel")
		image.Name = "Icon_" .. name
		image.BackgroundTransparency = 1
		image.Image = asset
		image.ScaleType = Enum.ScaleType.Fit
		image.Size = size
		return image
	end
	local spec = FALLBACK[name] or { color = h("#9C9CB0"), glyph = string.upper(string.sub(name, 1, 1)) }
	local root = Instance.new("Frame")
	root.Name = "Icon_" .. name
	root.BackgroundTransparency = 1
	root.Size = size
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.Parent = root

	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(0.5, 0.5)
	badge.Size = UDim2.fromScale(0.86, 0.86)
	badge.BackgroundColor3 = Color3.new(1, 1, 1)
	badge.Rotation = if spec.shape == "square" then -8 else 0
	local c = Instance.new("UICorner")
	c.CornerRadius = if spec.shape == "square" then UDim.new(0.22, 0) else UDim.new(0.5, 0)
	c.Parent = badge
	stroke(badge, 2.5)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	local hue, sat, val = spec.color:ToHSV()
	g.Color = ColorSequence.new(Color3.fromHSV(hue, math.max(0, sat - 0.15), math.min(1, val + 0.15)), Color3.fromHSV(hue, sat, val * 0.78))
	g.Parent = badge
	badge.Parent = root

	-- hard-edged gloss on the upper half: what makes it read as candy, not flat
	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.55
	gloss.Size = UDim2.new(0.7, 0, 0.3, 0)
	gloss.Position = UDim2.fromScale(0.15, 0.1)
	local gc = Instance.new("UICorner")
	gc.CornerRadius = UDim.new(0.5, 0)
	gc.Parent = gloss
	gloss.Parent = badge

	local label = Instance.new("TextLabel")
	label.Name = "Glyph"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.52)
	label.Size = UDim2.fromScale(0.78, 0.66)
	label.FontFace = Theme.Fonts.heavy
	label.Text = spec.glyph
	label.TextScaled = true
	label.TextColor3 = if spec.color == h("#FFFFFF") then Theme.Palette.outline else Color3.new(1, 1, 1)
	stroke(label, 2)
	label.Parent = badge
	return root
end

return Icons
