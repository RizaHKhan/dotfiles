local M = {}
local function zoxide_list_in_table()
	-- The Rex server starts with launchd's minimal PATH, which has no Homebrew.
	local path = "/opt/homebrew/bin:/usr/local/bin:" .. (os.getenv("PATH") or "/usr/bin:/bin")
	local r, err = rex.exec({ "zoxide", "query", "-l" }, { env = { PATH = path } })

	if not r or not r.ok then
		rex.log("warn", "zoxide failed: " .. tostring(err or (r and r.stderr)))
		return {}
	end

	local home = os.getenv("HOME") or ""
	local items = {}

	for dir in r.stdout:gmatch("[^\n]+") do
		if #items >= 2000 then
			break
		end

		-- Only repository roots; .git is a directory, or a file in worktrees and submodules.
		local git = io.open(dir .. "/.git", "r")
		if git then
			git:close()
			table.insert(items, {
				id = dir,
				title = dir:match("([^/]+)/?$") or dir,
				subtitle = dir:gsub("^" .. home:gsub("%p", "%%%0"), "~"),
				icon = "folder",
			})
		end
	end

	return items
end


-- Loaded lazily: rex.exec is not callable while init.lua is loading.
setmetatable(M, {
	__index = function(_, key)
		if key == "directories" then
			return zoxide_list_in_table()
		end
	end,
})

M.find_name_by_dir = function(path)
	for _, dir in ipairs(M.directories) do
		if dir.id == path then
			return dir.title
		end
	end
	return nil
end

return M
