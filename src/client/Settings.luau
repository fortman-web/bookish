--!nonstrict
-- Player settings: saved on the server (data.Settings, whitelisted keys) and
-- applied here on the client. Unset keys use the defaults below; Reduced
-- Motion follows the platform setting until the player changes it.
--   Settings.Get(key) -> boolean
--   Settings.Set(key, value)   applies at once, saves in the background
--   Settings.Changed(key, value)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("LihFolk")
local Net = require(Shared:WaitForChild("Net"))
local Signal = require(Shared:WaitForChild("Signal"))

local Store = require(script.Parent.Store)
local Ui = require(script.Parent.UI.Ui)

local Settings = {}
Settings.Changed = Signal.new()

Settings.Defaults = {
	Sfx = true,
	Music = true,
	ReducedMotion = nil, -- nil = follow the platform
	LargeUI = false,
	HideOthers = false,
}

local LARGE_UI_SCALE = 1.15
local MUSIC_VOLUME = 0.5

local local_: { [string]: boolean } = {} -- set this session, before the server echoes it

function Settings.Get(key: string): boolean?
	if local_[key] ~= nil then
		return local_[key]
	end
	local data = Store.data
	local saved = data and data.Settings and data.Settings[key]
	if saved ~= nil then
		return saved
	end
	if key == "ReducedMotion" then
		return Ui.Theme.isReducedMotion()
	end
	return Settings.Defaults[key]
end

local function apply()
	Ui.Theme.muted = Settings.Get("Sfx") == false
	local music = SoundService:FindFirstChild("Music")
	if music and music:IsA("SoundGroup") then
		music.Volume = if Settings.Get("Music") == false then 0 else MUSIC_VOLUME
	end
	local data = Store.data
	local savedMotion = local_.ReducedMotion
	if savedMotion == nil and data and data.Settings then
		savedMotion = data.Settings.ReducedMotion
	end
	Ui.Controller.setReducedMotion(savedMotion)
	Ui.Controller.setPlayerScale(if Settings.Get("LargeUI") then LARGE_UI_SCALE else 1)
end

function Settings.Set(key: string, value: boolean)
	local_[key] = value
	apply()
	Settings.Changed:Fire(key, value)
	task.spawn(function()
		local result = Net.Request("SetSetting", key, value)
		if not result.ok and result.code ~= "Busy" then
			warn(`[Settings] could not save {key}: {result.code}`)
		end
	end)
end

function Settings.Start()
	-- A SoundGroup for music, so the Music setting works once music is added.
	if not SoundService:FindFirstChild("Music") then
		local group = Instance.new("SoundGroup")
		group.Name = "Music"
		group.Volume = MUSIC_VOLUME
		group.Parent = SoundService
	end
	local last: { [string]: any } = {}
	Store.Changed:Connect(function()
		apply()
		for _, key in { "Sfx", "Music", "ReducedMotion", "LargeUI", "HideOthers" } do
			local value = Settings.Get(key)
			if last[key] ~= value then
				last[key] = value
				Settings.Changed:Fire(key, value)
			end
		end
	end)
	apply()
end

return Settings
