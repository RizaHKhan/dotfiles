require("actions")
require("keymaps")

-- Share Neovim's managed reviewr copy. Reload Rex after plugin updates.
do
    local data_home = os.getenv("XDG_DATA_HOME") or os.getenv("HOME") .. "/.local/share"
    local path = data_home .. "/nvim/lazy/reviewr.nvim/rex/reviewr/init.lua"
    local ok, reviewr = pcall(dofile, path)
    if ok then
        -- Rex reports the login wrapper as the foreground process, which has no cwd.
        -- Fill it in from the directory the shell last reported (OSC 7).
        local toggle = reviewr.toggle
        reviewr.toggle = function(ctx)
            local call = rex.call
            rex.call = function(method, args, ...)
                local result = call(method, args, ...)
                if method == "block.method" and args.method == "process" and type(result) == "table" then
                    local fg = result.foreground
                    if type(fg) == "table" and not fg.cwd then
                        local got, info = pcall(call, "block.method",
                            { session_id = args.session_id, block_id = args.block_id, method = "pwd" })
                        local pwd = got and type(info) == "table" and info.pwd
                        if type(pwd) == "string" then
                            pwd = pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(hex)
                                return string.char(tonumber(hex, 16))
                            end)
                            fg.cwd = pwd
                        end
                    end
                end
                return result
            end
            local results = { pcall(toggle, ctx) }
            rex.call = call
            if not results[1] then error(results[2], 0) end
            return unpack(results, 2)
        end
        reviewr.setup()
    end
end
