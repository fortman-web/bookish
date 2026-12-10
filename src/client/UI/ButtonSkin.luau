--!nonstrict
-- Stud decorations for the LihFolk buttons used inside menus, so every button
-- matches the stud HUD: stud texture, top gloss, light rim and shine lines, a
-- diagonal shine (stationary; it sweeps on purchase buttons) and a soft glow in
-- the button's colour. Installed as Theme.ButtonSkin by Ui.luau; the LihFolk
-- Button calls it once and then setSwatch / setRole on every change.

local Stud = require(script.Parent.Stud)

local C = Stud.C
local WHITE = Color3.new(1, 1, 1)

return function(parts)
	local face = parts.face
	local radius = parts.radius
	parts.content.ZIndex = 6

	local studs = C.new("Frame", {
		Name = "Studs",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(1, -6, 1, -6),
		ZIndex = 1,
		Parent = face,
	})
	local texture = Stud.Icons.get("stud")
	if texture then
		C.new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = texture,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(22, 22),
			Size = UDim2.new(1, 22, 1, 22),
			Position = UDim2.fromOffset(-3, -2),
			ImageTransparency = 0.05,
			Parent = studs,
		})
	end

	local gloss = C.new("Frame", { Name = "Gloss", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.55), ZIndex = 2, Parent = face })
	C.corner(gloss, radius)
	C.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.8, 1), Parent = gloss })

	local rim = C.new("Frame", { Name = "Rim", BorderSizePixel = 0, Position = UDim2.fromOffset(2, 0), Size = UDim2.new(1, -4, 0, 2), ZIndex = 3, Parent = face })
	local line = C.new("Frame", { Name = "ShineLine", BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, 0), Size = UDim2.new(1, -4, 0, 2), ZIndex = 3, Parent = face })

	C.shine(face, radius, parts.purchase, 4)
	local glow = C.softGlow(parts.root, WHITE, 12, 0.3)

	-- A purchase that can't be bought yet stays green but is dimmed (its text says why).
	local dim = C.new("Frame", { Name = "Dim", BackgroundColor3 = Color3.fromHex("#1A1A22"), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = face })
	C.corner(dim, radius)

	local role = parts.role
	local function paint(sw)
		rim.BackgroundColor3 = sw.top:Lerp(WHITE, 0.65)
		line.BackgroundColor3 = sw.top:Lerp(WHITE, 0.3)
		if glow then
			glow.ImageColor3 = sw.top:Lerp(WHITE, 0.15)
		end
	end
	local function applyRole()
		local inactive = role == "locked" or role == "done"
		if glow then
			glow.Visible = not inactive
		end
		dim.BackgroundTransparency = if parts.purchase and role == "locked" then 0.78 else 1
	end
	paint(parts.swatch)
	applyRole()

	return {
		setSwatch = paint,
		setRole = function(newRole)
			role = newRole
			applyRole()
		end,
	}
end
