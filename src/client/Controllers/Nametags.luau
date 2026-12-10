--!nonstrict
-- Equipped title (rarity coloured) and VIP tag above every player's head.
-- Built on each client from attributes; finite MaxDistance, no AlwaysOnTop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))

local Ui = require(script.Parent.Parent.UI.Ui)

local Nametags = {}

local MAX_DISTANCE = 90

local function build(player: Player, character: Model)
	local head = character:WaitForChild("Head", 10)
	if not head or not head:IsA("BasePart") then
		return
	end
	local old = head:FindFirstChild("TitleTag")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "TitleTag"
	gui.Size = UDim2.fromOffset(220, 56)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = MAX_DISTANCE
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.Adornee = head
	local layout = Instance.new("UIListLayout")
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = gui
	local vip = Ui.text("small", "VIP", { color = Ui.P.gold, scaled = true, size = UDim2.new(1, 0, 0, 20), layoutOrder = 1, parent = gui })
	local title = Ui.text("title", "", { scaled = true, size = UDim2.new(1, 0, 0, 30), layoutOrder = 2, parent = gui })

	local function update()
		local text = player:GetAttribute("Title") or ""
		local rarity = Config.Rarities.ByName[(player:GetAttribute("TitleRarity") :: string?) or ""]
		title.Text = text
		title.Visible = text ~= ""
		title.TextColor3 = if rarity then rarity.color else Ui.P.textHi
		vip.Visible = player:GetAttribute("Pass_VIP") == true
	end
	update()
	local connections = {
		player:GetAttributeChangedSignal("Title"):Connect(update),
		player:GetAttributeChangedSignal("Pass_VIP"):Connect(update),
	}
	gui.Destroying:Connect(function()
		for _, c in connections do
			c:Disconnect()
		end
	end)
	gui.Parent = head
end

local function track(player: Player)
	if player.Character then
		task.spawn(build, player, player.Character)
	end
	player.CharacterAdded:Connect(function(character)
		build(player, character)
	end)
end

function Nametags.Mount()
	for _, p in Players:GetPlayers() do
		track(p)
	end
	Players.PlayerAdded:Connect(track)
end

return Nametags
