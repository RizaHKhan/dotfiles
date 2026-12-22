local M = {}

local function zoxide_list_in_table()
	local r, err = rex.exec({ "zoxide", "query", "-l" }, { env = { PATH = rex.exec.login_path() } })

	if not r or not r.ok then
		rex.log("warn", "zoxide failed" .. (err or r.stderr))
		return
	end

	local home = os.getenv("HOME") or ""
	local items = {}

	for dir in r.stdout:gmatch("[^\n]+") do
		if #items >= 2000 then
			break
		end

		table.insert(items, {
			id = dir,
			title = dir:match("([^/]+)/?$") or dir,
			subtitle = dir:gsub("^" .. home:gsub("%p", "%%%0"), "~"),
			icon = "folder",
		})
	end

	return items
end


local directories = zoxide_list_in_table()
M.directories = directories

M.find_name_by_dir = function(path)
	for _, dir in ipairs(directories) do
		if dir.id == path then
			return dir.name
		end
	end
	return nil
end

return M
