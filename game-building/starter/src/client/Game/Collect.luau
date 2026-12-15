--!strict
-- Collect: the starter's sample client controller, the screen's half of Game/Systems/Income. It shows the client's
-- side of every system in this kit:
--   * it draws with the kit (a COLLECT bar in the HUD's bottom row, HUD.actions());
--   * a press only ASKS (Store.send("collect")): no amount, no bonus roll, no cooldown decision. The server decides all
--     three and answers "collected" { cash, bonus };
--   * what comes back is drawn: a sound, a toast, the big words for a bonus. The cash counter moves by itself when the
--     server pushes the save (Interface);
--   * the chance it prints comes from the config (GameRules.BONUS_ONE_IN, worked out by tools/gen_config.py), never a
--     number typed here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIKit = require(Shared:WaitForChild("UIKit")) :: any
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig")) :: any
local GameRules = require(Shared:WaitForChild("GameRules"))
local Client = script.Parent.Parent
local UIFx = require(Client:WaitForChild("UIFx")) :: any
local Sfx = require(Client:WaitForChild("Sfx"))
local Store = require(script.Parent:WaitForChild("Store"))
local HUD = require(script.Parent:WaitForChild("HUD"))

local Collect = {}

local GREEN = Color3.fromHex("4BE25C")

function Collect.start()
	Store.wait()
	local row = HUD.actions()
	local b = UIKit.bar(row, "Sun", "COLLECT", UDim2.fromOffset(240, 64), "icon_cash", {
		name = "Collect",
		glow = true,
		order = 1,
	})
	UIFx.button(b, {
		burst = true,
		sound = "press",
		onPress = function()
			Store.send("collect")
		end,
	})
	HUD.hint(
		`1 IN {UIKit.commas(GameRules.BONUS_ONE_IN)} PRESSES PAYS ×{EconomyConfig.collect.bonus_mult}!`,
		UIKit.FAMILIES.Sun.top,
		6
	)
	Store.on("collected", function(msg: any)
		if type(msg) ~= "table" or type(msg.cash) ~= "number" then
			return
		end
		if msg.bonus then
			Sfx.play("bonus")
			HUD.bigWords(`BONUS ×{EconomyConfig.collect.bonus_mult}!`, UIKit.FAMILIES.Sun.top)
		else
			Sfx.play("collect")
		end
		HUD.toast("+" .. UIKit.short(msg.cash), GREEN)
	end)
end

return Collect
