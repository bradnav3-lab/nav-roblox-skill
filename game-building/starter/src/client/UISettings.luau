--!strict
-- Every setting (Unbox An Animal's UISettings, by way of Mine A Diamond and Roll Up Animals): the list the
-- Settings window draws, the values, and what changes when one changes. A setting applies the moment it changes and is
-- saved with the player (Client/Game/Interface sends it; Game/Systems/Settings keeps it in the save). Nothing here changes
-- what a player can win or how fast.
--   UISettings.TABS            the list
--   UISettings.get(key)        UISettings.set(key, value)        UISettings.onChange(key, fn)
--   UISettings.reset(tabId)    UISettings.resetAll()          UISettings.pack(key) / unpack(key, v)
--
-- The starter's rows: the kit's own, a key row for each of the starter's windows (Upgrades, Settings), and one slider
-- for each sound group in Client/Sfx. A new game adds a key row for each window it registers (keyRow(windowId, ...)),
-- a slider for each sound group it adds to Sfx's GROUPS ("vol" .. group), and its own rows under GAME. A row's key is
-- what the save keeps: never rename one that has shipped.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local UIKit = require(Shared:WaitForChild("UIKit"))

local UISettings = {}

export type Row = {
	key: string,
	name: string,
	kind: string, -- "slider" | "toggle" | "chips" | "key" | "note" | "button" | "code"
	default: any?,
	options: { string }?,
	min: number?,
	max: number?,
	step: number?,
	unit: string?,
	locked: boolean?, -- always on, cannot be turned off
	window: string?, -- for "key": the window it opens
	action: string?, -- for "button"
}
export type Tab = { id: string, name: string, icon: string, rows: { Row } }

local function slider(
	key: string,
	name: string,
	default: number,
	min: number,
	max: number,
	step: number,
	unit: string?
): Row
	return {
		key = key,
		name = name,
		kind = "slider",
		default = default,
		min = min,
		max = max,
		step = step,
		unit = unit or "%",
	}
end
local function toggle(key: string, name: string, default: boolean, locked: boolean?): Row
	return { key = key, name = name, kind = "toggle", default = default, locked = locked }
end
local function chips(key: string, name: string, options: { string }, default: string): Row
	return { key = key, name = name, kind = "chips", options = options, default = default }
end
local function keyRow(window: string, name: string, default: Enum.KeyCode): Row
	return { key = "key_" .. window, name = name, kind = "key", default = default, window = window }
end

UISettings.TABS = {
	{
		id = "Sound",
		name = "SOUND",
		icon = "tab_sound",
		rows = {
			slider("volMaster", "Master volume", 100, 0, 100, 5),
			slider("volMusic", "Music", 70, 0, 100, 5),
			-- a slider for each group of sounds (Client/Sfx GROUPS: "vol" .. the group's name)
			slider("volWorld", "World", 100, 0, 100, 5),
			slider("volRewards", "Rewards", 100, 0, 100, 5),
			slider("volInterface", "Interface clicks", 80, 0, 100, 5),
			slider("volOthers", "Other players' sounds", 80, 0, 100, 5),
			toggle("muteUnfocused", "Mute when the window is not in focus", true),
		},
	},
	{
		id = "Picture",
		name = "PICTURE",
		icon = "tab_picture",
		rows = {
			chips("effects", "Effects amount", { "Full", "Reduced", "Minimal" }, "Full"),
			slider("shake", "Screen shake", 100, 0, 100, 10),
			chips("flashes", "Screen flashes", { "Full", "Soft", "Off" }, "Full"),
		},
	},
	{
		id = "Interface",
		name = "INTERFACE",
		icon = "tab_interface",
		rows = {
			slider("uiSize", "Size", 100, 80, 120, 5),
			slider("hudFade", "HUD see-through", 0, 0, 60, 5),
			chips("motion", "Motion", { "Full", "Reduced", "Off" }, "Full"),
			toggle("blur", "Blur behind windows", true),
			toggle("effectsBehind", "Effects behind windows", true),
			toggle("buttonSounds", "Button sounds", true),
			chips("numbers", "Numbers", { "Short 1.2K", "Full 1,200" }, "Short 1.2K"),
			toggle("bigWords", "Big words on screen", true),
			toggle("badges", "Badges", true),
			toggle("highContrast", "High-contrast text", false),
			toggle("leftHanded", "Left-handed layout", false),
			toggle("hideHud", "Hide the whole HUD (any key brings it back)", false),
		},
	},
	{
		id = "Controls",
		name = "CONTROLS",
		icon = "tab_controls",
		rows = {
			keyRow("Upgrades", "Open Upgrades", Enum.KeyCode.U),
			keyRow("Settings", "Open Settings", Enum.KeyCode.P),
			keyRow("Close", "Close whatever is open", Enum.KeyCode.X),
			chips("touchSize", "Touch button size", { "Small", "Normal", "Large" }, "Normal"),
			-- Client/Haptics
			toggle("vibration", "Vibration (phones, tablets and controllers)", true),
			{
				key = "cameraNote",
				name = "Camera and movement are Roblox's own: find them in the Roblox menu > Settings",
				kind = "note",
			},
		},
	},
	{
		id = "Game",
		name = "GAME",
		icon = "tab_game",
		rows = {
			-- (a game's own choices; Roll Up Animals had "Ask before a rebirth", locked on, and "Ask before selling")
			toggle("askBuy", "Ask before a big purchase", false),
		},
	},
	{
		id = "Extras",
		name = "EXTRAS",
		icon = "tab_extras",
		rows = {
			{ key = "credits", name = "Credits", kind = "button", action = "VIEW" },
			{
				key = "version",
				name = GameConfig.TITLE .. ", version " .. GameConfig.VERSION,
				kind = "note",
			},
			{ key = "resetAll", name = "Reset every setting", kind = "button", action = "RESET" },
		},
	},
} :: { Tab }

local values: { [string]: any } = {}
local rows: { [string]: Row } = {}
local listeners: { [string]: { (any) -> () } } = {}

for _, tab in UISettings.TABS do
	for _, row in tab.rows do
		rows[row.key] = row
		if row.default ~= nil then
			values[row.key] = row.default
		end
	end
end

function UISettings.get(key: string): any
	return values[key]
end

-- a setting as it is kept in the save: plain values only
function UISettings.pack(key: string): any
	local v = values[key]
	return if typeof(v) == "EnumItem" then (v :: EnumItem).Name else v
end
-- and back (a saved value that no longer fits is ignored)
function UISettings.unpack(key: string, v: any)
	local row = rows[key]
	if not row or row.locked or row.default == nil then
		return
	end
	if row.kind == "key" then
		local ok, code = pcall(function()
			return (Enum.KeyCode :: any)[v]
		end)
		if ok and typeof(code) == "EnumItem" then
			UISettings.set(key, code)
		end
	elseif type(v) == type(row.default) then
		if row.kind == "slider" then
			UISettings.set(key, math.clamp(v, row.min or 0, row.max or 100))
		elseif row.kind ~= "chips" or (row.options and table.find(row.options, v)) then
			UISettings.set(key, v)
		end
	end
end

-- every saved key, packed (what the save keeps)
function UISettings.packAll(): { [string]: any }
	local out = {}
	for key, row in rows do
		if row.default ~= nil and not row.locked then
			out[key] = UISettings.pack(key)
		end
	end
	return out
end

function UISettings.onChange(key: string, fn: (any) -> ())
	listeners[key] = listeners[key] or {}
	table.insert(listeners[key], fn)
end

function UISettings.set(key: string, value: any)
	local row = rows[key]
	if row and row.locked then
		return
	end
	if values[key] == value then
		return
	end
	values[key] = value
	local mine = listeners[key]
	if mine then
		for _, fn in mine do
			task.spawn(fn, value)
		end
	end
	local all = listeners["*"]
	if all then
		for _, fn in all do
			task.spawn(fn, key)
		end
	end
end

function UISettings.reset(tabId: string)
	for _, tab in UISettings.TABS do
		if tab.id == tabId then
			for _, row in tab.rows do
				if row.default ~= nil then
					UISettings.set(row.key, row.default)
				end
			end
		end
	end
end

function UISettings.resetAll()
	for _, tab in UISettings.TABS do
		UISettings.reset(tab.id)
	end
end

-- what the kit itself can apply; the HUD, the windows and the effects listen for the rest
UISettings.onChange("uiSize", function(v: number)
	UIKit.setUserScale(v / 100)
end)
UISettings.onChange("numbers", function(v: string)
	UIKit.setFullNumbers(string.sub(v, 1, 4) == "Full")
end)
UISettings.onChange("highContrast", function(v: boolean)
	UIKit.setHighContrast(v)
end)

return UISettings
