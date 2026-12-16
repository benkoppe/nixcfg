local function exists(module)
	for pattern in package.path:gmatch("[^;]+") do
		local file = io.open((pattern:gsub("%?", module)), "r")
		if file then
			file:close()
			return true
		end
	end
	return false
end

if exists("local") then
	require("local")
end
