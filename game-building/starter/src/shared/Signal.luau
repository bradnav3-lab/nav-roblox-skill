--!strict
-- Minimal signal for module-to-module events (no Instances, so it works under Lune too).
-- Handlers run in their own thread, so one that yields or errors never blocks the others.

export type Connection = { disconnect: (self: Connection) -> () }

export type Signal<T...> = {
	connect: (self: Signal<T...>, handler: (T...) -> ()) -> Connection,
	fire: (self: Signal<T...>, T...) -> (),
}

local Signal = {}

function Signal.new<T...>(): Signal<T...>
	local handlers: { (T...) -> () } = {}
	local self = {}

	function self.connect(_, handler: (T...) -> ()): Connection
		table.insert(handlers, handler)
		return {
			disconnect = function()
				local i = table.find(handlers, handler)
				if i then
					table.remove(handlers, i)
				end
			end,
		}
	end

	function self.fire(_, ...: T...)
		for _, handler in table.clone(handlers) do
			task.spawn(handler, ...)
		end
	end

	return (self :: any) :: Signal<T...>
end

return Signal
