--!strict
-- Each module loads in its own thread, so one that errors can't keep the others from starting.
for _, module in script:WaitForChild("Controllers"):GetChildren() do
	task.spawn(function()
		local controller: { start: () -> () } = (require :: any)(module)
		controller.start()
	end)
end
