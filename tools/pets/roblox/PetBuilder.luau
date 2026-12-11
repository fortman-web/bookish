-- Builds stud-voxel pets from the packed text made by tools/pets/pack.py.
local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
local NOSTUD = { EY = true, IR = true, WH = true, SH = true, PU = true }
return function(packed, parent)
	local built = {}
	local model, colors, glow
	for line in string.gmatch(packed, "[^\n]+") do
		if string.sub(line, 1, 1) == "#" then
			local name, cols, gl = string.match(line, "^#([^|]+)|([^|]*)|(.*)$")
			colors, glow = {}, {}
			for k, h in string.gmatch(cols, "(%w+)=(%x+)") do colors[k] = Color3.fromHex(h) end
			for k in string.gmatch(gl, "%w+") do glow[k] = true end
			local old = parent:FindFirstChild(name)
			if old then old:Destroy() end
			model = Instance.new("Model")
			model.Name = name
			local root = Instance.new("Part")
			root.Name = "Root"
			root.Size = Vector3.one * 0.5
			root.Transparency = 1
			root.Anchored = true
			root.CanCollide, root.CanQuery, root.CanTouch = false, false, false
			root.CFrame = CFrame.new()
			root.Parent = model
			model.PrimaryPart = root
			model.Parent = parent
			table.insert(built, name)
		else
			local t = string.split(line, " ")
			local k = t[1]
			local n = {}
			for i = 2, #t do n[i - 1] = tonumber(t[i]) end
			local size = Vector3.new(n[1], n[2], n[3])
			local pos = Vector3.new(n[4], n[5], n[6])
			local cf
			if n[15] then
				cf = CFrame.fromMatrix(pos, Vector3.new(n[7], n[8], n[9]), Vector3.new(n[10], n[11], n[12]), Vector3.new(n[13], n[14], n[15]))
			else
				cf = CFrame.fromMatrix(pos, Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 1, 0))
			end
			local p = Instance.new("Part")
			p.Name = k
			p.Size = Vector3.new(math.max(size.X, 0.01), math.max(size.Y, 0.01), math.max(size.Z, 0.01))
			p.CFrame = cf
			p.Color = colors[k] or Color3.new(1, 0, 1)
			if glow[k] then
				p.Material = Enum.Material.Neon
			elseif NOSTUD[k] then
				p.Material = Enum.Material.SmoothPlastic
			else
				p.Material = Enum.Material.Plastic
				for _, f in FACES do p[f] = Enum.SurfaceType.Studs end
			end
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			p.Massless = true
			p.Parent = model
		end
	end
	return built
end
