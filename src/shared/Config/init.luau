--!strict
-- Game configuration root: require(ReplicatedStorage.Game.Config)
-- Everything here is safe to show to players (no secrets).

return table.freeze({
	Worlds = require(script.Worlds),
	Characters = require(script.Characters),
	Rarities = require(script.Rarities),
	Pets = require(script.Pets),
	Titles = require(script.Titles),
	Artifacts = require(script.Artifacts),
	Balance = require(script.Balance),
	Rewards = require(script.Rewards),
	Shop = require(script.Shop),
	Codes = require(script.Codes),
})
