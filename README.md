# Anime Aura Walls: a "+1" wall-breaking simulator for Roblox

This is an anime-themed incremental simulator in the "+1" genre. You click to gain Aura, Aura raises your Level, and your Level sets how hard your heroes smash walls. You climb 100 walls per world, claim Wins at a Win Pad after every 2 walls, and beat a boss every 10 walls. Wins buy heroes, eggs, title rolls and upgrades. Rebirths unlock stronger training dummies, and clearing a world opens the next.

Everything is built in code (Luau + [Rojo](https://rojo.space)). The map is a clean, generated blockout and all UI uses the **LihFolk UI kit** ("Ink and Candy", `src/ui`). There are **no placeholder models**: heroes, pets, bosses and training dummies show nothing in the world until real models are added, but every system works and shows in the menus (initials tiles stand in for portraits). Real models and icons drop in by name (see [Adding art and sound](#adding-art-and-sound)).

> **Status: first Studio play test done (unpublished place, single player).** Clicking, the passive tick, training dummies, the generated map, breaking walls 1 to 10, claiming the wall-10 room, daily rewards, title rolls and the purchase checks all work. Not yet play-tested: bosses, rebirths, eggs with enough Wins, portals, saving with real data stores, Robux purchases, and multi-player.
>
> In an unpublished place (or without Studio API access), Studio runs on in-memory data and warns in the Output that progress is not saved.

---

## Open it in Roblox Studio

**Option A: the built place file.** Open `AnimeAuraWalls.rbxl` in Studio (File > Open from File). To rebuild it, run:

```bash
rojo build default.project.json -o AnimeAuraWalls.rbxl
```

**Option B: live sync while you edit.** Install the Rojo Studio plugin, then run:

```bash
rojo serve
```

Then press **Connect** in the plugin.

Before pressing Play:

1. Game Settings > Security > **Enable Studio Access to API Services** (saving needs it; Studio uses a separate `_STUDIO` data store, so tests never touch live saves).
2. Press Play. You spawn in the World 1 hub.

## How the game plays

| Step | What happens |
|---|---|
| Click anywhere | +Aura per click (set by your best hero, multiplied by everything else). There is also a free "+1 every second" tick. |
| Stand on a training pad while clicking | x2 to x100 Aura in World 1 (up to x40,000 in World 3). Each pad needs a number of rebirths. |
| Walk into the lane | Your hero auto-attacks the next wall. Damage is set by your Level (x damage bonuses). Walls themselves pay nothing. |
| Every 2 walls | A Win Pad on the side of the road. Step on it to claim its Wins (each pad pays more than the last); the run ends and you return to the start line. |
| Every 10 walls | A boss with a 60 s timer. It slams red circles at you; dodge them. Kills pay Wins (3x the pad after it, shown on the boss sign) with a chance of an **Artifact**. |
| Wall 100 | The world's final boss. Beat it **without taking a hit** for that world's **Trail**. The portal to the next world opens. |
| Level | Aura is experience. Each level needs a little more Aura than the last (+3.3% per level). Your Level sets your damage. |
| Rebirth | Needs Level 10, then 20, 30, ... Resets your Aura and Level. Permanent multiplier x(1 + rebirths). Unlocks dummies. |

**Spending Wins:** heroes (bought in order, no skipping), eggs (pets give Aura only), title rolls (with Auto Roll), and 8 upgrades (Aura, Wins, Damage, Attack Speed, Walk Speed, Egg Luck, Title Luck, Pet Storage).

**Free rewards:** a 7-day daily streak (Day 7 is the big one) and 10 playtime gifts per session. Rewards that pay Wins scale to the best room you have reached.

**Auto Clicker:** unlocked by joining the game's Roblox group (community). It runs on the server, so it is no faster than clicking by hand.

### Multiplier rules (one function, `Formula.Stats`)

- Within one category, bonuses **add**. Two x1.5 pets give x2.0, not x2.25. Artifacts of the same kind add too.
- Categories **multiply** each other: hero x rebirth x pets x title x artifacts x trail x upgrade x boosts x passes, and x dummy while you train.

The HUD, the click handler and the combat loop all read the same `Formula.Stats`, so the numbers shown always match what the server applies.

## Research that shaped the design

- **The "+1" genre** sits in the incremental-simulator category, for example *+1 Strength Per Punch* (punch dummies for strength, break walls) and *Every Second You Get +1 Strength* (wins from training). Some changes came from that:
  - The passive "+1 every second" tick.
  - Room claims that return you to the start, so the farming loop repeats.
  - Short worlds (100 walls) instead of warps, so a run never makes you walk far.
- **Retention guidance** (LihFolk vault: Genre Playbook, Progression and Pacing):
  - Rebirths unlock features (dummies), not just a reset.
  - Every zone has a visible reward.
  - Category multipliers are capped (pets add, luck has a cap of x25).
- **2026 rules for paid random items.** Eggs and title rolls cost **Wins only**. No Robux product sells Wins, eggs, rolls or luck, so they are not paid random items. Odds are still shown on every egg and on the title list, computed from the same table the server rolls. If you ever sell Wins or luck for Robux, gate those purchases with `PolicyService` (`ArePaidRandomItemsRestricted`) first.
- **Group perks:**
  - The Auto Clicker is a convenience perk for community members.
  - The membership check uses `Player:IsInGroupAsync`. The older `IsInGroup` and `GetRankInGroup` are deprecated.
  - Results are cached per session and re-checked when the player presses the button.
- **Big numbers:** doubles go up to about 1e308. Values are clamped at 1e300 and checked for NaN before saving. Leaderboards store `log` values, because OrderedDataStores need integers.

## Pacing (balance simulator)

`tools/simulate.luau` plays a steady, efficient player through the real config. Clicks are always on the best dummy, and Wins are spent on heroes, then eggs, then titles, then upgrades. A real new player will be slower at first.

| Milestone | Simulated time |
|---|---|
| World 1 complete (wall 100) | ~0.65 h |
| World 2 complete | ~6.3 h (varies with egg and title luck) |
| World 3 | long tail (wall ~90 after 30 h) |

Change numbers in `src/shared/Config/Balance.luau` (wall growth, rewards, rebirth cost, dummies, upgrades) and rerun the simulator:

```bash
tools/run_pure.sh tools/simulate.luau
```

Known balance choice: the Secret title (1 in 1,000,000, x1000) follows the design document and is very strong. The simulated player rolled it at roughly 11 h. Lower its `aura` in `Config/Titles.luau` if it trivialises World 2.

## Before you publish: checklist

- [ ] **Group id:** set `Balance.GroupId` (Config/Balance.luau). While it is 0, the Auto Clicker works in Studio only.
- [ ] **Robux items:** create the Game Passes and Developer Products, then put their ids in `Config/Shop.luau`. Items with id 0 show "Coming soon" and can never be prompted.
- [ ] **Names:** heroes, bosses and pets are original placeholder names, so no real anime characters or IP are used. Keep it that way, or use only characters you have rights to.
- [ ] **Art and sounds** (below). The game runs without them, but looks like a prototype.
- [ ] **Play-test in Studio,** including a multi-player test (Test > Start with 2 to 3 players).
- [ ] Keep `storeName = "AuraWalls_PlayerData_v1"` (in `src/server/Main.server.luau`) once live: renaming it would start everyone from zero.

## UI

All menus are LihFolk windows built once at start-up (`UI/Menus.Define`) and run by the kit controller: fit-to-screen scaling, one menu at a time, dimmer, tap-outside, gamepad focus and ButtonB to close.

- **Left launcher grid:** Heroes, Pets, Upgrades, Titles, Items, Worlds, Rebirth, Settings. **Right column:** Shop, Rewards, Auto (click). Badges (`!`) show when something is affordable or claimable.
- **HUD:** Level / Wins / Rebirths chips, a level bar (Aura to the next level), a damage pill, per-click and training pills, boss bar, wall progress, boost timers. Toasts sit bottom-centre.
- **Egg window** opens from an egg pad's prompt; hatch results play in a full-screen reveal.
- **Settings** (sound effects, music, reduced motion, larger menus, hide other players' followers) save to the player's data through the `SetSetting` remote (whitelisted keys, booleans only).
- Kit sources are vendored in `src/ui` with small additions: extra menu themes, fallback icons for game nouns, a right launcher column, `Controller.onHudScale`, and `Theme.muted`.

## Adding art and sound

Create `ReplicatedStorage/Assets` in Studio. Anything here is picked up by name, so no code changes are needed.

| Folder | Name | Used for |
|---|---|---|
| `Assets/Characters` | hero id, e.g. `Kenji` | hero follower model (needs a PrimaryPart) |
| `Assets/Pets` | pet id, e.g. `SpiritFox` | pet follower model |
| `Assets/Walls` | `Boss_<world>_<n>`, e.g. `Boss_1_10` | boss model |
| `Assets/Sounds` | `Click`, `Tap`, `Hit`, `Break`, `Hatch`, `Rare`, `Reward`, `Error`, `Purchase`, `Rebirth`, `Roll`, `EggShake`, `Slam`, `Hurt`, `BossStart`, `BossDefeated`, `Open` | Sound objects (use sounds you have the rights to) |

Icons and portraits: call `Icons.register(name, "rbxassetid://...")` from the kit (`ReplicatedStorage.LihFolkUI.LihFolkUIIcons`) or fill its `Assets` table. Menu art uses `hero_<id>`, `pet_<id>`, `egg_<id>` and `artifact_<id>`; HUD and buttons use `aura`, `wins`, `hero`, `pet`, `egg`, `title`, `item`, `world`, `upgrade`, `roll`, `boost`, `gift`, `shop` and the kit's own names. Until registered, each draws a clean fallback.

Training pads, egg pads and boss arenas are bare markers in the blockout: place your dummy, egg and boss models on them (bosses via `Assets/Walls`).

The map is generated by `MapBuilder` unless a `Workspace.Map` folder already exists. To hand-build the map, keep the tags and attributes the scripts use:
- `RoomPlatform` (World, Wall)
- `WorldPortal` (World)
- `EggStand` (Egg), with a ProximityPrompt carrying an `Egg` attribute
- `TrainingPad` (World, Index, Rebirths, Multiplier)
- `WorldGate` (World)
- `LeaderboardBoard` (Board)

## Project layout

```
default.project.json          Rojo mapping
src/shared/  -> ReplicatedStorage.Game
  Config/                     all content and numbers (worlds, heroes, pets, titles, artifacts, rewards, shop, balance)
  Formula.luau                pure maths: layout, wall HP, rewards, multipliers, odds tables, daily streak
  Format.luau                 1.5K / 2.3M / 4.1Qa formatting
src/lib/     -> ReplicatedStorage.LihFolk   Net (validated, rate-limited remotes), Odds, Signal, RateLimit, Janitor
src/server/  -> ServerScriptService.Server
  Main.server.luau            bootstrap (the only server Script)
  LihFolk/PlayerData          session-locked saving, autosave, BindToClose, receipt idempotency
  LihFolk/Leaderboard         global boards (OrderedDataStore, budget-aware)
  Services/GameData           player state, attributes, snapshots, Aura/Wins helpers
  Services/Progression        clicks, auto clicker, passive tick, dummies, rebirth, heroes, upgrades
  Services/Runs               walls, bosses, rooms, portals, anti-skip
  Services/Collection         eggs/pets, titles, artifacts, trails
  Services/Rewards            daily streak, playtime gifts
  Services/Monetization       game passes, developer products (single ProcessReceipt)
  Services/MapBuilder         generated blockout map (tags + attributes, no models)
src/client/  -> StarterPlayerScripts.Client
  Main.client.luau, Store     bootstrap and read-only state mirror
  Controllers/                Input (clicks), Walls (local walls, bosses), Followers, Nametags, WorldFX
  Settings.luau               player settings (saved on the server, applied on the client)
  UI/                         Ui (kit + helpers), Menus, Hud, Toast, Panels/* (Heroes, Pets+Egg, Upgrades, Titles, Items, Worlds, Rebirth, Settings, Shop, Rewards)
src/ui/      -> ReplicatedStorage.LihFolkUI   LihFolk UI kit (Theme, Icons, Components, Controller)
tests/Formula.spec.luau       pure tests (run outside Studio)
tools/                        simulator, bundler and runner for pure tests
```

### Security model (server-authoritative)

- The client only says "I clicked", "buy the next hero" or "hatch this egg". Prices, odds, rewards, damage and positions are all decided on the server.
- Every remote goes through `Net`, which applies a rate limit, then type and range checks, then one request at a time per player.
- Clicks share one per-player token bucket (12 per second), so spamming the remote earns nothing extra.
- Walls are per player and drawn locally. The server tracks each player's run and puts anyone past an unbroken wall back in front of it.
- Saving: `PlayerData` uses a session lease, so a player is never loaded on two servers at once. Saves happen every 30 s and on leave or shutdown. Bad values (NaN, inf) are refused before writing, and a failed load kicks the player rather than letting them play on empty data.

## Running the checks

```bash
tools/run_pure.sh tests/Formula.spec.luau
```

```bash
rojo build default.project.json -o AnimeAuraWalls.rbxl
```

`tools/run_pure.sh` needs the standalone [`luau`](https://github.com/luau-lang/luau/releases) CLI on PATH, or in `$LUAU`.

## Not built yet

- **Trading:** listed as a future feature in the design document.
- **A second currency:** the design mentions a "secondary currency multiplier", but no second currency is defined yet. `Formula.Stats` and `Balance.Upgrades` are where it would go.
- **A guided tutorial:** the first-minute hint is a toast.

## Credits

Data saving, remotes, odds and leaderboard modules are adapted from the **LihFolk Vault V2** systems library, licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
