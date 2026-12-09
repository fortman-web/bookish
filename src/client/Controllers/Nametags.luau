--!nonstrict
-- Equipped title (rarity coloured) and VIP tag above every player's head.
-- Built on each client from attributes; finite MaxDistance, no AlwaysOnTop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))

local Kit = require(script.Parent.Parent.UI.Kit)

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
	local vip = Kit.Label({ Parent = gui, Text = "[VIP]", TextColor3 = Kit.Colors.Wins, Size = UDim2.new(1, 0, 0, 20), MaxTextSize = 20, LayoutOrder = 1 })
	local title = Kit.Label({ Parent = gui, Text = "", Size = UDim2.new(1, 0, 0, 30), MaxTextSize = 28, LayoutOrder = 2 })

	local function update()
		local text = player:GetAttribute("Title") or ""
		local rarity = Config.Rarities.ByName[(player:GetAttribute("TitleRarity") :: string?) or ""]
		title.Text = text
		title.Visible = text ~= ""
		title.TextColor3 = if rarity then rarity.color else Kit.Colors.Text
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
