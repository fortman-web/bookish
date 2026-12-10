--!nonstrict
-- Tutorial hints for new players. The server owns the step (the
-- "TutorialStep" attribute, see server/Services/Tutorial.luau); this only
-- shows a stud hint bar under the top bar and a "!" on the Titles tile.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local Stud = require(script.Parent.Stud)
local Menus = require(script.Parent.Menus)
local Toast = require(script.Parent.Toast)

local C = Stud.C
local Balance = Config.Balance
local DONE = Balance.TutorialDone

local HINTS = {
	[1] = "Click anywhere to gain Aura!",
	[2] = "Walk into the wall to break it with your Aura!",
	[3] = "Open Titles to boost your Aura!",
	[4] = "Press ROLL for your free starter title!",
}

local Tutorial = {}

function Tutorial.Mount()
	if not Config.Balance.TutorialEnabled then
		return -- tutorial is off for now
	end
	local player = Players.LocalPlayer
	local gui = C.new("ScreenGui", {
		Name = "Tutorial",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		DisplayOrder = 6,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local holder = C.new("Frame", {
		Name = "Hint",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 132),
		Size = UDim2.fromOffset(640, 44),
		Visible = false,
		Parent = gui,
	})
	local scale = C.new("UIScale", { Parent = holder })
	Stud.onScale(function(value: number)
		scale.Scale = value
	end)
	C.list(holder, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)

	local step = C.Text("label", "", { parent = holder, auto = "x", size = UDim2.fromOffset(0, 40), order = 0, color = Stud.Theme.Palette.gold, name = "Step" })
	local notice = C.Notice("", "purple", { parent = holder, order = 1 })
	notice.Size = UDim2.fromOffset(0, 40)
	local label = notice:FindFirstChild("Label", true)
	C.Button({ name = "Skip", text = "SKIP", color = "grey", textStyle = "small", size = UDim2.fromOffset(78, 36), lip = 3, order = 2, parent = holder, onActivated = function()
		Toast.Result(Net.Request("SkipTutorial"))
	end })

	local current = 0
	local function refresh()
		local s = player:GetAttribute("TutorialStep")
		if type(s) ~= "number" or s == current then
			return
		end
		local was = current
		current = s
		local hint = HINTS[s]
		holder.Visible = hint ~= nil
		if hint then
			step.Text = `{s}/4`
			label.Text = hint
		end
		Menus.SetBadge("Titles", s == 3 or s == 4)
		if s >= DONE and was == 4 then
			Toast.Show(`Tutorial complete! {Config.Titles.Starter.name}: x{Config.Titles.Starter.aura} Aura!`, "good")
		end
	end
	player:GetAttributeChangedSignal("TutorialStep"):Connect(refresh)
	refresh()

	-- Step 3 finishes when the Titles menu is opened.
	task.spawn(function()
		while current < DONE do
			task.wait(0.25)
			if current == 3 and Menus.IsOpen("Titles") then
				Net.Request("TutorialOpenedTitles")
				task.wait(1)
			end
		end
	end)
end

return Tutorial
