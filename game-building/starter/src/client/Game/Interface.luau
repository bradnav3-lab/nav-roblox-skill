--!strict
-- Interface: what the server says, on the screen (Roll Up Animals' Game/Interface, which is Mine A Diamond's, cut to
-- the starter). It builds the windows and the HUD, then glues them to the save and to the server's messages:
--   * the HUD: cash and cash a second (the save's view carries "income": Game/Systems/Income's Data.onView);
--   * toasts from the server ("toast" events: Actions.toast);
--   * a purchase that went through (PurchaseFX, on "robuxGot");
--   * the settings live in the save: loaded once from the first save, sent back 2 s after the last change
--     (Game/Systems/Settings keeps them clean);
--   * (Studio QA) Workspace's GAME_TestSize (a Vector2, e.g. 844 x 390) draws every screen at that size.
-- A new window is required here and started in Interface.start, before Windows.start().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit")) :: any
local Products = require(Shared:WaitForChild("Products"))
local Client = script.Parent.Parent
local Windows = require(Client:WaitForChild("Windows")) :: any
local UISettings = require(Client:WaitForChild("UISettings"))
local PurchaseFX = require(Client:WaitForChild("PurchaseFX")) :: any
local Store = require(script.Parent:WaitForChild("Store"))
local HUD = require(script.Parent:WaitForChild("HUD"))
local SettingsWindow = require(script.Parent:WaitForChild("SettingsWindow")) :: any
local WindowsFolder = script.Parent:WaitForChild("Windows")
local Kit = require(WindowsFolder:WaitForChild("Kit")) :: any
local UpgradesWindow = require(WindowsFolder:WaitForChild("UpgradesWindow")) :: any

local Interface = {}

local player = Players.LocalPlayer

-- ------------------------------------------------------------------ the settings live in the save

local settingsLoaded = false
local sendAt = 0
local function loadSettings(d: any)
	if settingsLoaded or not d then
		return
	end
	settingsLoaded = true
	for key, v in d.settings or {} do
		UISettings.unpack(key, v)
	end
end

local function saveSettingsSoon()
	sendAt = os.clock() + 2
	task.delay(2.05, function()
		if os.clock() >= sendAt then
			Store.send("settings", { values = UISettings.packAll() })
		end
	end)
end

-- ------------------------------------------------------------------ the save on the HUD

local function saveChanged(d: any)
	HUD.setCash(d.cash or 0, tonumber(d.income) or 0)
	-- the windows show your cash over their corner (Windows: showCash): read from the player's Cash attribute
	local cash = math.floor(d.cash or 0)
	if player:GetAttribute("Cash") ~= cash then
		player:SetAttribute("Cash", cash)
	end
end

local function listen()
	Store.on("toast", function(msg: any)
		if type(msg.text) == "string" then
			HUD.toast(msg.text)
		end
	end)
	-- (Game/Systems/Robux: a purchase granted, saved first)
	Store.on("robuxGot", function(msg: any)
		if type(msg.key) ~= "string" then
			return
		end
		local p = Products.passByKey[msg.key] or Products.productByKey[msg.key]
		local title = if type(msg.words) == "string"
			then msg.words
			elseif p then string.upper(p.name)
			else "THANK YOU!"
		local line = if type(msg.cash) == "number" and msg.cash > 0
			then "+" .. UIKit.short(msg.cash) .. " CASH"
			else nil
		PurchaseFX.show(if p then p.icon else "icon_star", title, line, "Sun")
	end)
	Store.on("robuxNo", function(msg: any)
		local why = msg.why
		HUD.toast(
			if why == "soon"
				then "COMING SOON"
				elseif why == "owned" then "YOU HAVE IT ALREADY"
				elseif why == "restricted" then "NOT AVAILABLE HERE"
				else "NOT RIGHT NOW",
			Color3.fromHex("FF5C7A")
		)
	end)
end

function Interface.open(id: string, at: string?)
	Windows.open(id, at)
end

function Interface.close()
	Windows.close()
end

function Interface.start()
	-- the windows, in the order they are built
	UpgradesWindow.start()
	SettingsWindow.start()
	Kit.startConfirm()
	HUD.start()
	Windows.start()
	PurchaseFX.start()
	SettingsWindow.setToast(function(words: string)
		HUD.toast(words)
	end)
	-- (Studio QA) Workspace's GAME_TestSize (a Vector2, e.g. 844 x 390 for a phone) draws every screen at that size
	-- inside the Studio window; taking the attribute away goes back. Never read outside Studio.
	if RunService:IsStudio() then
		local function testSize()
			local v = workspace:GetAttribute("GAME_TestSize")
			UIKit.setTestSize(if typeof(v) == "Vector2" then v else nil)
		end
		workspace:GetAttributeChangedSignal("GAME_TestSize"):Connect(testSize)
		testSize()
	end
	UISettings.onChange("*", function(_key: string)
		if settingsLoaded then
			saveSettingsSoon()
		end
	end)
	Store.changed:connect(function(d: any)
		loadSettings(d)
		saveChanged(d)
	end)
	if Store.data then
		loadSettings(Store.data)
		saveChanged(Store.data)
	end
	listen()
end

return Interface
