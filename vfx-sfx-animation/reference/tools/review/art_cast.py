"""Cast every move of one power through the real keys in the running playtest and say what happened.

  python3 tools/art_cast.py <power> [keys]      keys default: M1x4 Z X C V F

Studio must be in Play, in the world (a save entered), scripts synced, the Studio lock held. It equips the power on
the dev save with the real chat commands (`/eb power <id>`, `/eb mastery 600`, `/eb refill`; one command per call,
3 s apart: chat drops commands sent back to back). For each key it prints the states the character went through, the clip that
played and the most effect parts alive at once, then the output's warnings. "No warnings" proves nothing unless the
states show `casting`: check that line first. (Fight Bosses' copy of this tool also switches its fight-anywhere
mode on; this game's fighting inputs are always on outside cutscenes.)
"""
import json
import sys

sys.path.insert(0, "tools")
from studio_mcp import Client, studio_id  # noqa: E402

c = Client()
sid = studio_id(c)
power = sys.argv[1]
order = sys.argv[2:] or ["M1x4", "Z", "X", "C", "V", "F"]
WAIT = {"M1x4": 2600, "Z": 2200, "X": 2400, "C": 2800, "V": 6500, "F": 3800}


def luau(code):
    return c.call("execute_luau", {"code": code, "datamodel_type": "Client", "studio_id": sid})


def chat(cmd):
    """One /eb command from the client, the way a player types it. SendAsync is spawned: waiting on it holds the call
    until it times out (about 50 s a command), though the command itself runs at once. Chat drops commands sent back
    to back, so leave 3 s after each."""
    r = luau('task.spawn(function() game:GetService("TextChatService").TextChannels.RBXGeneral:SendAsync("/eb %s") end) '
             'task.wait(3.2) return "sent"' % cmd)[:80]
    return r


for cmd in ("power " + power, "mastery 600", "refill"):
    print(cmd, "->", chat(cmd))
print(luau('task.wait(0.6) return "power " .. tostring(game.Players.LocalPlayer.Character:GetAttribute("EB_Power"))')[:120])

WATCH = '''
local P = game.Players.LocalPlayer
local char = P.Character
local old = P:FindFirstChild("FBCastLog"); if old then old:Destroy() end
local log = Instance.new("StringValue"); log.Name = "FBCastLog"; log.Parent = P
local an = char:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator")
local RS = game:GetService("ReplicatedStorage")
local names = {}
pcall(function()
	local ids = require(RS.Shared.AnimIds)
	for k, v in ids.clips do if type(v) == "table" and v.id then names[tostring(v.id):match("%%d+") or ""] = k end end
end)
task.spawn(function()
	local t0 = os.clock()
	local states, clips, peak, sounds = {}, {}, 0, {}
	local last = ""
	local function count()
		local n = 0
		for _, d in workspace:GetDescendants() do
			if d:IsA("Folder") and d.Name == "EB_FX" then n += #d:GetChildren() end
		end
		return n
	end
	while os.clock() - t0 < %f do
		local s = tostring(char:GetAttribute("EB_State"))
		if s ~= last then table.insert(states, s); last = s end
		for _, tr in an:GetPlayingAnimationTracks() do
			local id = tr.Animation.AnimationId:match("%%d+") or "?"
			if names[id] and not clips[names[id]] and tr.Priority.Value >= Enum.AnimationPriority.Action.Value then clips[names[id]] = true end
		end
		peak = math.max(peak, count())
		local cl = {}
		for k in clips do table.insert(cl, k) end
		log.Value = table.concat(states, ">") .. " | clips " .. table.concat(cl, ",") .. " | fx peak " .. peak
		task.wait(0.03)
	end
end)
return "ok"
'''


def press(key, wait):
    if key == "M1x4":
        acts = [{"action": "moveTo", "x": 760, "y": 520}, {"action": "wait", "wait_time_ms": 150}]
        for _ in range(4):
            acts += [{"action": "mouseButtonClick", "mouse_button": "left"}, {"action": "wait", "wait_time_ms": 480}]
        acts.append({"action": "wait", "wait_time_ms": 700})
        return c.call("user_mouse_input", {"actions": acts, "datamodel_type": "Client", "studio_id": sid})
    return c.call("user_keyboard_input", {"actions": [
        {"action": "wait", "wait_time_ms": 150},
        {"action": "keyDown", "key_code": key},
        {"action": "wait", "wait_time_ms": 90},
        {"action": "keyUp", "key_code": key},
        {"action": "wait", "wait_time_ms": wait},
    ], "datamodel_type": "Client", "studio_id": sid})


c.call("user_keyboard_input", {"actions": [{"action": "keyPress", "key_code": "Two"}, {"action": "wait", "wait_time_ms": 700}],
                               "datamodel_type": "Client", "studio_id": sid})
print("slot", luau('return tostring(game.Players.LocalPlayer.Character:GetAttribute("EB_Slot"))')[:60])
for key in order:
    w = WAIT.get(key, 2000)
    luau(WATCH % ((w + 300) / 1000.0))
    press(key, w)
    print(f"{power} {key}: " + luau('local l = game.Players.LocalPlayer:FindFirstChild("FBCastLog"); return l and l.Value or "none"')[:300])
    if key != "M1x4":
        chat("refill")
out = c.call("get_console_output", {"studio_id": sid})
bad = [ln for ln in out.splitlines() if any(t in ln for t in ("[Flame]", "[Tide]", "[Stone]", "[Gust]", "[Sand]", "[Arts]", "[ArtKit]", "[FX]", "attempt to", "Stack Begin", "is not a valid member"))]
print("warnings:", len(bad))
for ln in bad[-12:]:
    print("  ", ln[:240])
c.p.terminate()
