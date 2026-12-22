local M = {}

-- GNU Make looks for makefile before Makefile, but on macOS's case-insensitive
-- disk that check would match Makefile under the wrong name
local names = { "GNUmakefile", "Makefile", "makefile" }

local function exists(path)
	local f = io.open(path, "r")
	if f then
		f:close()
		return true
	end
	return false
end

local function read(path)
	local f = io.open(path, "r")
	if not f then
		return ""
	end
	local text = f:read("*a")
	f:close()
	return text
end

-- the nearest makefile at or above dir, as its directory and file name
function M.find(dir)
	dir = dir:gsub("/+$", "")
	while true do
		for _, name in ipairs(names) do
			if exists((dir == "" and "" or dir) .. "/" .. name) then
				return (dir == "" and "/" or dir), name
			end
		end
		if dir == "" then
			return nil
		end
		dir = dir:match("^(.*)/[^/]*$") or ""
	end
end

-- the makefile's targets, in the order they appear, with any trailing "## description"
function M.targets(dir, name)
	-- make's database includes targets from included makefiles and expanded variables
	local r, err = rex.exec(
		{ "make", "-pRrq", "-f", name, ":" },
		{ cwd = dir, env = { PATH = rex.exec.login_path() }, timeout = 10 }
	)
	if not r then
		error("make failed: " .. tostring(err))
	end

	local found, seen = {}, {}
	local in_files, skip = false, false
	for line in r.stdout:gmatch("[^\n]*") do
		if line == "# Files" then
			in_files = true
		elseif line:match("^# Finished Make data base") then
			break
		elseif in_files then
			if line == "# Not a target:" then
				skip = true
			else
				local target = line:match("^(%w[^$#/\t=]*):")
				local after = target and line:sub(#target + 2, #target + 2)
				if target and after ~= "=" and after ~= ":" then
					if not skip and target ~= name and not seen[target] then
						seen[target] = true
						table.insert(found, target)
					end
				end
				if line ~= "" then
					skip = false
				end
			end
		end
	end

	-- order and describe targets from the makefile's own text
	local text = read(dir .. "/" .. name)
	local position, description = {}, {}
	local index = 0
	for line in text:gmatch("[^\n]*") do
		index = index + 1
		local list, rest = line:match("^([^%s#:=][^:=]*):([^=].*)$")
		if not list then
			list, rest = line:match("^([^%s#:=][^:=]*):$"), ""
		end
		if list then
			local desc = rest:match("##%s*(.-)%s*$")
			local column = 0
			for target in list:gmatch("%S+") do
				column = column + 1
				position[target] = position[target] or (index * 1000 + column)
				if desc and desc ~= "" then
					description[target] = description[target] or desc
				end
			end
		end
	end

	table.sort(found, function(a, b)
		local pa, pb = position[a] or math.huge, position[b] or math.huge
		if pa ~= pb then
			return pa < pb
		end
		return a < b
	end)

	local items = {}
	for _, target in ipairs(found) do
		table.insert(items, {
			id = target,
			title = target,
			subtitle = description[target],
			icon = "terminal",
		})
		if #items >= 2000 then
			break
		end
	end
	return items
end

return M
