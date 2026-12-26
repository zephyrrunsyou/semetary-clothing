--!strict
for _, module in script.Services:GetChildren() do
	local service: { start: () -> () } = (require :: any)(module)
	task.spawn(service.start)
end
