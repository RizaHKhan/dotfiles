-- AstroCore provides a central place to modify mappings, vim options, autocommands, and more!
-- Configuration documentation can be found with `:h astrocore`
-- NOTE: We highly recommend setting up the Lua Language Server (`:LspInstall lua_ls`)
--       as this provides autocomplete and documentation while editing

local scratch_buf = nil
local function toggle_scratch()
    if scratch_buf and vim.api.nvim_buf_is_valid(scratch_buf) then
        local win = vim.fn.bufwinid(scratch_buf)
        if win ~= -1 then
            vim.api.nvim_win_close(win, true)
            return
        end
    else
        scratch_buf = vim.api.nvim_create_buf(false, true)
        vim.bo[scratch_buf].buftype = "nofile"
        vim.bo[scratch_buf].bufhidden = "hide"
        vim.bo[scratch_buf].swapfile = false
        vim.bo[scratch_buf].filetype = "markdown"
    end
    vim.cmd "botright 100vnew"
    vim.api.nvim_win_set_buf(0, scratch_buf)
end

local function jump_reference(count)
    local ns = vim.api.nvim_create_namespace "vim_lsp_references"
    local extmarks = vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {})
    if #extmarks == 0 then
        local clients = vim.lsp.get_clients { bufnr = 0, method = "textDocument/documentHighlight" }
        if #clients > 0 then
            vim.lsp.buf.document_highlight()
            extmarks = vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {})
        end
    end
    if #extmarks == 0 then
        vim.cmd(count > 0 and "normal! *n" or "normal! *N")
        return
    end
    local cursor = vim.api.nvim_win_get_cursor(0)
    local cur_row, cur_col = cursor[1] - 1, cursor[2]
    local target = nil
    if count > 0 then
        for _, m in ipairs(extmarks) do
            if m[2] > cur_row or (m[2] == cur_row and m[3] > cur_col) then
                target = m
                break
            end
        end
        target = target or extmarks[1]
    else
        for i = #extmarks, 1, -1 do
            local m = extmarks[i]
            if m[2] < cur_row or (m[2] == cur_row and m[3] < cur_col) then
                target = m
                break
            end
        end
        target = target or extmarks[#extmarks]
    end
    if target then vim.api.nvim_win_set_cursor(0, { target[2] + 1, target[3] }) end
end

local function pick(source, opts)
    return function() require("snacks").picker[source](opts) end
end

local function find_all_files(hidden_only)
    require("snacks").picker.files {
        hidden = true,
        ignored = true,
        exclude = { ".git", ".jj", "node_modules", "vendor" },
        transform = hidden_only and function(item) return vim.fs.basename(item.file):sub(1, 1) == "." end or nil,
    }
end

---@type LazySpec
return {
    "AstroNvim/astrocore",
    ---@type AstroCoreOpts
    opts = {
        -- Configure core features of AstroNvim
        features = {
            large_buf = { size = 1024 * 256, lines = 10000 }, -- set global limits for large files for disabling features like treesitter
            autopairs = true, -- enable autopairs at start
            cmp = false, -- completion engine disabled
            diagnostics_mode = 3, -- diagnostic mode on start (0 = off, 1 = no signs/virtual text, 2 = no virtual text, 3 = on)
            highlighturl = true, -- highlight URLs at start
            notifications = false, -- enable notifications at start
        },
        -- Diagnostics configuration (for vim.diagnostics.config({...})) when diagnostics are on
        diagnostics = {
            virtual_text = true,
            virtual_lines = false, -- Neovim v0.11+ only
            update_in_insert = false,
            underline = false,
            severity_sort = true,
        },
        -- vim options can be configured here
        options = {
            opt = { -- vim.opt.<key>
                relativenumber = false, -- sets vim.opt.relativenumber
                number = true, -- sets vim.opt.number
                spell = false, -- sets vim.opt.spell
                signcolumn = "yes", -- sets vim.opt.signcolumn to yes
                wrap = false, -- sets vim.opt.wrap
                foldcolumn = "0",
                showtabline = 1,
                tabline = "%!v:lua.NumberedTabline()",
                cmdheight = 0,
            },
            g = { -- vim.g.<key>
                -- configure global vim variables (vim.g)
                -- NOTE: `mapleader` and `maplocalleader` must be set in the AstroNvim opts or before `lazy.setup`
                -- This can be found in the `lua/lazy_setup.lua` file
                snacks_indent = false,
                snacks_scope = false,
            },
        },
        -- Mappings can be configured through AstroCore as well.
        -- NOTE: keycodes follow the casing in the vimdocs. For example, `<Leader>` must be capitalized
        mappings = {
            -- first key is the mode
            n = {
                ["<leader>J"] = { function() require("parser").parse() end },
                -- navigate buffer tabs
                ["tt"] = { cmd = ":tabnew <cr>", desc = "New tab" },
                ["tc"] = { cmd = ":tabclose <cr>", desc = "Close tab" },
                ["<lt>"] = { "<Cmd>tabprevious<CR>", desc = "Previous tab" },
                [">"] = { "<Cmd>tabnext<CR>", desc = "Next tab" },
                [";d"] = { cmd = ":CodeDiff<cr>", desc = "Open Diffview" },
                [";h"] = { cmd = ":CodeDiff history %<cr>", desc = "Close Diffview" },
                ["<leader>gp"] = {
                    function() require("mini.diff").toggle_overlay(0) end,
                    desc = "Preview Git hunk overlay",
                },
                ["<Leader>gb"] = { "<Cmd>GitBlameToggle<CR>", desc = "Toggle Git blame for current line" },
                ["<leader>gr"] = {
                    function()
                        local diff = require "mini.diff"
                        local line = vim.api.nvim_win_get_cursor(0)[1]
                        local data = diff.get_buf_data(0)

                        for _, hunk in ipairs(data and data.hunks or {}) do
                            local hunk_start = hunk.buf_count > 0 and hunk.buf_start or math.max(hunk.buf_start, 1)
                            local hunk_end = hunk.buf_count > 0 and (hunk.buf_start + hunk.buf_count - 1) or hunk_start

                            if hunk_start <= line and line <= hunk_end then
                                diff.do_hunks(0, "reset", { line_start = hunk_start, line_end = hunk_end })
                                return
                            end
                        end

                        vim.notify("No Git hunk under cursor", vim.log.levels.INFO)
                    end,
                    desc = "Reset Git hunk",
                },
                ["M"] = { function() require("mdkite").start() end, desc = "Markdown Preview" },
                ["<Leader><Space>"] = { pick "smart", desc = "Smart Find Files" },
                ["<Leader>/"] = { pick "grep", desc = "Live Grep" },
                ["fw"] = { pick "grep_word", desc = "Search Word Under Cursor" },
                ["<Leader>?"] = { pick "keymaps", desc = "Search Keymaps" },
                ["<Leader>G"] = { pick "git_status", desc = "Git Status" },
                ["H"] = { "<Cmd>tabprevious<CR>", desc = "Previous tab" },
                ["L"] = { "<Cmd>tabnext<CR>", desc = "Next tab" },
                ["<leader>b"] = { pick "buffers", desc = "Find Active Buffers" },
                ["<Leader>F"] = { function() find_all_files(false) end, desc = "Find Files (including hidden)" },
                ["<Leader>H"] = { function() find_all_files(true) end, desc = "Find Hidden Files" },
                ["<Leader>fl"] = { pick "lines", desc = "Find Lines" },
                ["<Leader>ls"] = { pick "lsp_symbols", desc = "LSP Document Symbols" },
                ["<Leader>lsw"] = { pick "lsp_workspace_symbols", desc = "LSP Workspace Symbols" },
                ["<Leader>:"] = { pick "command_history", desc = "Command History" },
                ["<Leader>D"] = { pick "diagnostics_buffer", desc = "Buffer Diagnostics" },
                ["R"] = { pick "registers", desc = "Registers" },
                ["gm"] = { pick "marks", desc = "Marks" },
                ["gl"] = { function() require("snacks").git.blame_line() end, desc = "Blame Line" },
                ["gr"] = { pick("lsp_references", { auto_confirm = false }), nowait = true, desc = "References" },
                ["gi"] = { pick("gh_issue", { limit = 100, confirm = { "gh_browse", "close" } }), desc = "Git Issues" },
                ["<Leader>n"] = {
                    function()
                        local ok, noice = pcall(require, "noice")
                        if ok then
                            noice.cmd "all"
                        else
                            vim.cmd "messages"
                        end
                    end,
                    desc = "Notification History",
                },
                ["<Leader>uD"] = {
                    function()
                        local ok, noice = pcall(require, "noice")
                        if ok then noice.cmd "dismiss" end
                    end,
                    desc = "Dismiss All Notifications",
                },
                ["<Leader>."] = { toggle_scratch, desc = "Toggle Scratch Buffer" },
                ["<Leader>S"] = { toggle_scratch, desc = "Select Scratch Buffer" },
                ["]]"] = { function() jump_reference(vim.v.count1) end, desc = "Next Reference" },
                ["[["] = { function() jump_reference(-vim.v.count1) end, desc = "Prev Reference" },
                ["<leader>A"] = { cmd = ":Atlas<cr>", desc = "Atlas" },
                ["<leader>M"] = { function() require("mdkite").stop() end, desc = "Close Markdown Preview" },
                ["<leader>y"] = { cmd = ":YankPath<cr>", desc = "Yank path" },
                [".."] = {
                    cmd = function()
                        local word = vim.fn.expand "<cWORD>"
                        local row = unpack(vim.api.nvim_win_get_cursor(0))
                        local line = vim.api.nvim_get_current_line()
                        local s, e = line:find(word, 1, true)
                        if s and e then
                            local new_line = line:sub(1, s - 1)
                                .. "<"
                                .. word
                                .. "></"
                                .. word
                                .. ">"
                                .. line:sub(e + 1)
                            vim.api.nvim_set_current_line(new_line)
                            vim.api.nvim_win_set_cursor(0, { row, s + #word + 1 })
                            vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("i", true, false, true), "n", true)
                        end
                    end,
                    desc = "Wrap word in HTML tag, place cursor inside, and enter insert mode",
                },
            },
            t = {
                ["]]"] = { function() jump_reference(vim.v.count1) end, desc = "Next Reference" },
                ["[["] = { function() jump_reference(-vim.v.count1) end, desc = "Prev Reference" },
            },
            x = {
                ["fw"] = { pick "grep_word", desc = "Search Selection" },
                ["<leader>J"] = { cmd = ":YqParser<cr>" },
                ["/"] = { "<Esc>/\\%V", desc = "Search within visual selection" },
                ["?"] = { "<Esc>?\\%V", desc = "Search backward within visual selection" },
            },
        },
    },
}
