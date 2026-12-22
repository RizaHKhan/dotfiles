local terminal = "com.superlogical.terminal"
local fs = "com.superlogical.fs.browser"
local zoxide = require("lua/zoxide")

-- the focused pane's foreground process, with its name, pid and cwd
local function foreground(ctx)
	local proc = rex.block.call(terminal, "process", { block_id = ctx.block_id })
	return proc and proc.foreground
end

-- the focused pane's directory, from what the shell last reported or else its foreground process
local function focused_cwd(ctx)
	if not ctx.block_id then
		return nil
	end
	local pwd = rex.block.call(terminal, "pwd", { block_id = ctx.block_id })
	if pwd and pwd.pwd and pwd.pwd ~= "" then
		local path = pwd.pwd:match("^file://[^/]*(/.*)$")
		if path then
			return (path:gsub("%%(%x%x)", function(byte)
				return string.char(tonumber(byte, 16))
			end))
		end
		return pwd.pwd
	end
	local fg = foreground(ctx)
	return fg and fg.cwd
end

-- a terminal pane layout running command, or a shell if command is nil, in cwd
local function shell(command, cwd)
	return rex.layout.block({ flavor = terminal .. ".shell", options = { command = command, cwd = cwd } })
end

-- a palette action that opens a floating pane in the focused pane's directory, running command or a shell
-- bounds is x, y, w, h as fractions of the window, nearly full-window by default
local function float(spec)
	rex.action({
		name = spec.name,
		title = spec.title,
		keywords = spec.keywords,
		run = function(ctx)
			local cwd = focused_cwd(ctx)
			if spec.require_cwd and not cwd then
				error("No working directory for the focused pane")
			end
			local _, err = rex.session.new_layer({
				bounds = spec.bounds or { 0.05, 0.05, 0.9, 0.9 },
				layout = shell(spec.command, cwd),
				focus = true,
			})
			if err then
				error(err)
			end
		end,
	})
end

local function picker(spec)
	rex.action({
		name = spec.name,
		title = spec.title,
		keywords = spec.keywords,
		run = spec.run,
	})
end

-- the scripts next to this file, and the float sizes they use
local scripts = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/rex/scripts/"
-- local picker = { 0.25, 0.2, 0.5, 0.5 }
-- local prompt = { 0.3, 0.4, 0.4, 0.2 }

float({
	name = "lazygit_float",
	title = "Lazygit",
	keywords = "git lazygit float",
	command = { "lazygit" },
})

float({
	name = "lazydocker_float",
	title = "Lazydocker",
	keywords = "docker lazydocker float",
	command = { "lazydocker" },
})

float({
	name = "television_float",
	title = "Television",
	keywords = "television float",
	command = { "tv" },
})

float({
	name = "make_float",
	title = "Makefile Targets",
	keywords = "make makefile target run float",
	command = { "sh", scripts .. "make-targets.sh" },
	bounds = { 0.15, 0.15, 0.7, 0.7 },
	require_cwd = true,
})

float({
	name = "gitbutler_float",
	title = "gitbutler",
	keywords = "gitbutler float",
	command = { "but", "tui" },
})

picker({
	name = "zoxide_window",
	title = "Zoxide Window",
	keywords = "zoxide rex window",
	run = function()
		local items = zoxide.directories

		local dir, why = rex.ui.pick({
			title = "Open project",
			placeholder = "Filter projects",
			items = items,
		})
		if dir == nil then
			return
		end

		rex.session.new_window({
			layout = rex.layout.block({
				flavor = "com.superlogical.terminal.shell",
				options = { cwd = dir },
			}),
		})
	end,
})

picker({
	name = "zoxide_session",
	title = "Zoxide Session",
	keywords = "zoxide rex session",
	run = function()
		local items = zoxide.directories

		local cwd, why = rex.ui.pick({
			title = "Open project",
			placeholder = "Filter projects",
			items = items,
		})

		if cwd == nil then
			return
		end

		local label = zoxide.find_name_by_dir(cwd) or cwd:match("([^/]+)/?$") or cwd

		rex.call("session.create", {
			label = label,
			initial_windows = {
				{
					layout = rex.layout.block({
						flavor = "com.superlogical.terminal.shell",
						options = { cwd = cwd, focus = true },
					}),
				},
			},
		})
	end,
})
