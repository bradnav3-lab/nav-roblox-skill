--!strict
-- SaveTypes: the shape of a player's save, in one place, so the server's systems and the screen read the same names.
-- Server/Game/Systems/Data owns the save; the screen is sent Data.view, which is the save without its receipts and
-- with a few things of this visit added (serverNow, and whatever Data.onView hooks add, such as income).
-- A new field goes here, in Data.fresh and in Data's mend (its bounds), and, only if it changes the meaning of an
-- old field, in a migration step in Data (with Data.VERSION one higher).
-- (The pattern is Roll Up Animals'; the fields are the starter's sample loop.)

local SaveTypes = {}

export type Stats = {
	collects: number, -- COLLECT presses that paid
	bonuses: number, -- bonus rolls better than the plainest
}

export type Save = {
	v: number, -- the schema version this save was written by (Data.VERSION)
	cash: number,
	earned: number, -- every cash ever earned (never goes down: boards and analytics read it)
	upgrades: number, -- how many of config upgrades.list are owned, in order (1 = the free first one)
	stats: Stats,
	passes: { [string]: boolean }, -- game passes owned (Products.passes[].key), written by Game/Systems/Robux
	settings: { [string]: any }, -- the Settings window's values (Game/Systems/Settings keeps them clean)
	played: number, -- seconds played, every visit added up
	receipts: { [string]: number }, -- Robux PurchaseId -> os.time() it was granted (a receipt seen twice grants once)
	left: number?, -- os.time() of the last save written (how long they were away)
	born: number, -- os.time() the save was made
}

return SaveTypes
