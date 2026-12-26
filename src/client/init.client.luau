--!strict
for _, module in script:WaitForChild("Controllers"):GetChildren() do
	local controller: { start: () -> () } = (require :: any)(module)
	task.spawn(controller.start)
end
