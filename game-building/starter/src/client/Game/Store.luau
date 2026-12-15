--!strict
-- Store: what this screen knows of its player's save (the server's State pushes: Game/Systems/Data) and the one way
-- to ask the server for anything (the Action remote). Every server message (GameEvent) is handed to whoever listens
-- for its kind. The screen never decides money, rolls or what sticks: it asks, then draws what comes back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(Shared:WaitForChild("Signal"))
local GameRemotes = require(Shared:WaitForChild("GameRemotes"))

local Store = {}

Store.data = nil :: any
Store.changed = Signal.new() :: Signal.Signal<any, any>
Store.ready = false

local folder = ReplicatedStorage:WaitForChild(GameRemotes.FOLDER)
local stateRemote = folder:WaitForChild("State") :: RemoteEvent
local eventRemote = folder:WaitForChild("GameEvent") :: RemoteEvent
local actionRemote = folder:WaitForChild("Action") :: RemoteEvent

local listeners: { [string]: { (any) -> () } } = {}

-- listens for a server message of one kind
function Store.on(kind: string, fn: (any) -> ())
	local list = listeners[kind]
	if not list then
		list = {}
		listeners[kind] = list
	end
	table.insert(list, fn)
end

-- asks the server for something ({ kind = ..., ... })
function Store.send(kind: string, payload: { [string]: any }?)
	local msg: { [string]: any } = { kind = kind }
	if payload then
		for k, v in payload do
			msg[k] = v
		end
	end
	actionRemote:FireServer(msg)
end

-- waits for the first save
function Store.wait(): any
	while not Store.data do
		task.wait()
	end
	return Store.data
end

-- the server's clock (os.time on the server, near enough)
function Store.now(): number
	return workspace:GetServerTimeNow()
end

function Store.start()
	stateRemote.OnClientEvent:Connect(function(view: any)
		if type(view) ~= "table" then
			return
		end
		local old = Store.data
		Store.data = view
		Store.ready = true
		Store.changed:fire(view, old)
	end)
	eventRemote.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" or type(msg.kind) ~= "string" then
			return
		end
		local list = listeners[msg.kind]
		if list then
			for _, fn in list do
				task.spawn(fn, msg)
			end
		end
	end)
end

return Store
