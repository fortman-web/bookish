--!nonstrict
-- Clicking anywhere (mouse, touch, or a gamepad trigger) earns Aura.
-- Taps on buttons and menus do not count. The client throttles to the
-- server's cap so honest players never waste clicks; the server enforces it.
-- Each accepted click shows a floating "+X" at the cursor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Game = ReplicatedStorage:WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Formula = require(Game:WaitForChild("Formula"))
local Format = require(Game:WaitForChild("Format"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))

local Client = script.Parent.Parent
local Store = require(Client.Store)
local Kit = require(Client.UI.Kit)

local player = Players.LocalPlayer
local Balance = Config.Balance

local Input = {}

local layer: Frame? = nil
local lastClick = 0
local MIN_GAP = 1 / Balance.MaxClicksPerSecond

local function popText(position: Vector2, amount: number)
	if not layer then
		return
	end
	local label = Kit.Label({
		Parent = layer,
		Text = `+{Format.Number(amount)}`,
		TextColor3 = Kit.Colors.Aura,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(position.X + math.random(-20, 20), position.Y + math.random(-10, 10)),
		Size = UDim2.fromOffset(160, 36),
		MaxTextSize = 32,
		StrokeThickness = 2.5,
	})
	label.Rotation = math.random(-12, 12)
	Kit.Tween(label, { Position = label.Position - UDim2.fromOffset(0, 70), TextTransparency = 1 }, 0.7)
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		Kit.Tween(stroke, { Transparency = 1 }, 0.7)
	end
	task.delay(0.75, function()
		label:Destroy()
	end)
end

local function currentDummyMultiplier(): number
	local index = player:GetAttribute("Dummy") or 0
	local data = Store.data
	if index > 0 and data then
		local dummy = Formula.Dummies(data.World)[index]
		if dummy then
			return dummy.multiplier
		end
	end
	return 1
end

function Input.Click(screenPosition: Vector2?)
	local now = os.clock()
	if now - lastClick < MIN_GAP then
		return
	end
	lastClick = now
	Net.Send("Click")
	Kit.Sound("Tap", 0.25)
	local stats = Store.stats
	if stats then
		local camera = workspace.CurrentCamera
		local position = screenPosition or (camera.ViewportSize / 2)
		popText(position, stats.perClick * currentDummyMultiplier())
	end
end

-- screenGui must have no UIScale and IgnoreGuiInset = false, so the
-- InputObject positions line up with label offsets.
function Input.Mount(screenGui: ScreenGui)
	layer = Kit.new("Frame", {
		Name = "ClickPops",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 15,
		Parent = screenGui,
	})
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return -- a button, a menu or chat took this input
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			Input.Click(Vector2.new(input.Position.X, input.Position.Y))
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
			Input.Click(nil)
		end
	end)
end

return Input
