--!strict
-- Each module loads in its own thread, so one that errors can't keep the others from starting.
for _, module in script.Services:GetChildren() do
	task.spawn(function()
		local service: { start: () -> () } = (require :: any)(module)
		service.start()
	end)
end
