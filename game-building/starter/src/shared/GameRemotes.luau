--!strict
-- The game's remotes. The server makes them in ReplicatedStorage.GAME_Remotes (Game/Systems/Remotes); clients wait
-- for them by these names. Three are enough for most games (Roll Up Animals ran on four):
--   State      server -> client: the player's save view (Game/Systems/Data), after every change
--   GameEvent  server -> client: everything else the screen reacts to ({ kind = "...", ... }: a toast, "upgradeBought",
--              "bonus" ...; each system adds its own kinds)
--   Action     client -> server: every request a player makes ({ kind = "...", ... }); the server checks each one
--              (Game/Systems/Actions: a known kind, a table, a token bucket a player and a kind) and never takes an
--              amount of anything from the client
-- A game that streams something big and frequent (a herd's positions, a buffer) adds one more remote for it here,
-- for example "Herd" in Roll Up Animals. Never one remote a feature: a new feature is a new Action kind.
-- Examples of Action kinds in the starter: "collect" {} (Game/Systems/Income), "upgrade_buy" { i } (Upgrades),
-- "settings" { values } (Settings), "robux_buy" { key } (Robux), "dev" { cmd, n, name } (Dev).

return table.freeze({
	FOLDER = "GAME_Remotes",
	EVENTS = { "State", "GameEvent", "Action" },
})
