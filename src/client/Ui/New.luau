--!strict
type Properties = { [string]: any }

-- Parents the instance last, so it joins the tree fully built.
local function New(className: string, properties: Properties, children: { Instance }?): any
	local instance: any = Instance.new(className :: any)
	for name, value in properties do
		if name ~= "Parent" then
			instance[name] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	instance.Parent = properties.Parent
	return instance
end

return New
