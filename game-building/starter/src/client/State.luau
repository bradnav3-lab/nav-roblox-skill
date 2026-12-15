--!strict
-- State (a stand-in for Unbox An Animal's own State module, which the copied interface kit calls in one place):
-- Windows.luau fires "an.win" the first time a visit opens each window. It is kept here (State.last) and goes nowhere;
-- a game that wants it in analytics sends it to the server, whose Game/Systems/Analytics logs it.

local State = {}

State.last = nil :: { name: string, data: any }?

function State.fire(name: string, data: any)
	State.last = { name = name, data = data }
end

return State
