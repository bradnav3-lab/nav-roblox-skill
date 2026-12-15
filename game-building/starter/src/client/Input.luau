--!strict
-- What is in this player's hands: fingers, a pad or a keyboard. Roblox's own answer (PreferredInput), so a phone, a tablet with
-- a keyboard, and a pad plugged in halfway all come out right, and it follows them when they change. And what each thing the
-- game asks for is called there, with the player's own keys (Settings > Controls).
--   Input.touch()  Input.pad()  Input.onChange(fn)  Input.name(act)  Input.typing()  Input.typed()
--   Input.tap(button, fn, top?)   a press that a thumb put down to move can never make      Input.taken()      Input.owned(touch)

local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local UISettings = require(script.Parent:WaitForChild("UISettings"))

local Input = {}

function Input.touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
function Input.pad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end
function Input.onChange(fn: () -> ()): RBXScriptConnection
	return UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(fn)
end

-- is the keyboard typing into something: a box of ours, or Roblox's own chat (that one is not among the boxes a game can see)?
-- No key may do anything else meanwhile
function Input.typing(): boolean
	if UserInputService:GetFocusedTextBox() then
		return true
	end
	local bar = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	return bar ~= nil and bar.IsFocused
end

-- and this is the click or the tap that put an end to it: it leaves the box (Roblox takes the keyboard away before it says that
-- anything was pressed) and does nothing else
local LEFT_S = 0.1
local leftAt = -1
UserInputService.TextBoxFocusReleased:Connect(function()
	leftAt = os.clock()
end)
task.spawn(function()
	local bar = TextChatService:WaitForChild("ChatInputBarConfiguration", 60)
	if bar and bar:IsA("ChatInputBarConfiguration") then
		bar:GetPropertyChangedSignal("IsFocused"):Connect(function()
			if not bar.IsFocused then
				leftAt = os.clock()
			end
		end)
	end
end)
function Input.typed(): boolean
	return Input.typing() or os.clock() - leftAt < LEFT_S
end

local PAD: { [string]: string } =
	{ Buy = "LB", Bat = "X", Swing = "RT", Trap = "Y", Drop = "RB", Jump = "A" }
local KEY: { [string]: string } =
	{ Buy = "E", Bat = "F", Swing = "CLICK", Trap = "Q", Drop = "C", Jump = "SPACE" }

-- the key or button for "Buy", "Bat", "Swing", "Trap", "Drop", "Jump" (nil: a finger, there is nothing to name)
function Input.name(act: string): string?
	if Input.touch() then
		return nil
	elseif Input.pad() then
		return PAD[act]
	end
	local own = UISettings.get("key_" .. act)
	return if typeof(own) == "EnumItem" then string.upper((own :: EnumItem).Name) else KEY[act]
end

-- A press meant for this button and nothing else. A mouse and a pad press it as always. A finger may come down there to move (the
-- joystick is wherever the left thumb lands, and the cash plus and a sign can be under it) or to turn the camera: so for
-- fingers the button lets the touch through, and only a quick tap that went nowhere counts. `top`: the button is on the
-- screen, so it has a tap before anything in the world behind it.
local TAP_S, TAP_PX, AFTER_S = 0.5, 14, 0.15
type Tap = { at: number, top: boolean, fn: () -> () }
local taps: { [InputObject]: Tap } = {}
local starts: { [InputObject]: Vector3 } = {} -- (where it came down, on the screen: a button on a sign has its own numbers)
local owned: { [InputObject]: boolean } = {} -- (it came down on a button that lets it through)
local takenUntil = 0

function Input.tap(b: TextButton, fn: () -> (), top: boolean?)
	local function hands()
		b.Active = not Input.touch()
	end
	hands()
	local changed = Input.onChange(hands)
	b.Destroying:Once(function()
		changed:Disconnect()
	end)
	b.Activated:Connect(fn)
	b.InputBegan:Connect(function(input: InputObject)
		-- (Begin only: Roblox also says "began" when a finger that is already down slides onto a button)
		if
			input.UserInputType ~= Enum.UserInputType.Touch
			or input.UserInputState ~= Enum.UserInputState.Begin
			or b.Active
		then
			return
		end
		owned[input] = true
		local was = taps[input]
		if not was or (top == true and not was.top) then
			taps[input] = { at = os.clock(), top = top == true, fn = fn }
		end
	end)
end

UserInputService.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.Touch then
		starts[input] = input.Position
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local from, t = starts[input], taps[input]
	starts[input], taps[input] = nil, nil
	if owned[input] then
		task.defer(function()
			owned[input] = nil -- (everybody who asks about the end of it has asked)
		end)
	end
	if not t then
		return
	end
	if t.top then
		takenUntil = os.clock() + AFTER_S
	end
	if
		input.UserInputState == Enum.UserInputState.End
		and os.clock() - t.at < TAP_S
		and from
		and (input.Position - from).Magnitude < TAP_PX
	then
		t.fn()
	end
end)

-- this very finger came down on one of these buttons, on the screen or out in the world (a sign, a crate's words): its tap is
-- that button's and nothing else's
function Input.owned(input: InputObject): boolean
	return owned[input] == true
end

-- a tap that came down on a button of the screen is still down, or has just been lifted: nothing behind it may take it too
function Input.taken(): boolean
	local now = os.clock()
	if now < takenUntil then
		return true
	end
	for _, t in taps do
		if t.top and now - t.at < TAP_S then
			return true
		end
	end
	return false
end

return Input
