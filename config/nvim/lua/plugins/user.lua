---@type LazySpec

return {
    {
        "nvim-neotest/neotest",
        -- diagnostics consumer caches wiped CodeDiff buffers -> "Invalid buffer id" from nio
        opts = { diagnostic = { enabled = false } },
    },
    {
        "akinsho/toggleterm.nvim",
        enabled = true,
        opts = {
            shade_terminals = false,
            highlights = {
                NormalFloat = { link = "Normal" },
                FloatBorder = { link = "Normal" },
            },
        },
    },
    {
        "ray-x/lsp_signature.nvim",
        event = "BufRead",
        config = function() require("lsp_signature").setup() end,
    },
    { "max397574/better-escape.nvim", enabled = false },
    {
        "stevearc/oil.nvim",
        ---@module 'oil'
        ---@type oil.SetupOpts
        opts = {},
        -- Optional dependencies
        dependencies = {
            { "nvim-mini/mini.icons", opts = {} },

            { -- AstroCore is always loaded on startup, so making it a dependency doesn't matter
                "AstroNvim/astrocore",
                opts = {
                    mappings = { -- define a mapping to load the plugin module
                        n = {
                            ["="] = { cmd = ":Oil<cr>", desc = "Oil" },
                        },
                    },
                },
            },
        },
        config = function()
            require("oil").setup {
                default_file_explorer = false,
            }
            vim.api.nvim_create_autocmd("VimEnter", {
                once = true,
                callback = function()
                    if vim.fn.argc() == 0 then vim.cmd "Oil" end
                end,
            })
        end,
        -- dependencies = { "nvim-tree/nvim-web-devicons" }, -- use if you prefer nvim-web-devicons
        -- Lazy loading is not recommended because it is very tricky to make it work correctly in all situations.
        lazy = false,
    },
    {
        "L3MON4D3/LuaSnip",
        config = function(plugin, opts)
            require "astronvim.plugins.configs.luasnip"(plugin, opts) -- include the default astronvim config that calls the setup call
            -- add more custom luasnip configuration such as filetype extend or custom snippets
            local luasnip = require "luasnip"
            luasnip.filetype_extend("javascript", { "javascriptreact" })
        end,
    },
    {
        "windwp/nvim-autopairs",
        config = function(plugin, opts)
            require "astronvim.plugins.configs.nvim-autopairs"(plugin, opts) -- include the default astronvim config that calls the setup call
            -- add more custom autopairs configuration such as custom rules
            local npairs = require "nvim-autopairs"
            local Rule = require "nvim-autopairs.rule"
            local cond = require "nvim-autopairs.conds"
            npairs.add_rules(
                {
                    Rule("$", "$", { "tex", "latex" })
                        -- don't add a pair if the next character is %
                        :with_pair(
                            cond.not_after_regex "%%"
                        )
                        -- don't add a pair if  the previous character is xxx
                        :with_pair(
                            cond.not_before_regex("xxx", 3)
                        )
                        -- don't move right when repeat character
                        :with_move(cond.none())
                        -- don't delete if the next character is xx
                        :with_del(
                            cond.not_after_regex "xx"
                        )
                        -- disable adding a newline when you press <cr>
                        :with_cr(cond.none()),
                },
                -- disable for .vim files, but it work for another filetypes
                Rule("a", "a", "-vim")
            )
        end,
    },

    {
        "okuuva/auto-save.nvim",
        opts = {}, -- initialize the plugin and enable autosave with its defaults
        version = "^1.0.0", -- see https://devhints.io/semver, alternatively use '*' to use the latest tagged release
        cmd = "ASToggle", -- optional for lazy loading on command
        event = { "InsertLeave", "TextChanged" }, -- optional for lazy loading on trigger events
    },
    {
        "vhyrro/luarocks.nvim",
    },
    {
        "folke/flash.nvim",
        event = "VeryLazy",
        ---@type Flash.Config
        opts = {},
        config = function(_, opts)
            require("flash").setup(opts)
            vim.api.nvim_set_hl(0, "FlashLabel", { fg = "#000000", bg = "#d75f00", bold = true })
        end,
        -- stylua: ignore
        keys = {
            { "s",     mode = { "n", "x", "o" }, function() require("flash").jump() end,              desc = "Flash" },
            { "r",     mode = "o",               function() require("flash").remote() end,            desc = "Remote Flash" },
            { "R",     mode = { "o", "x" },      function() require("flash").treesitter_search() end, desc = "Treesitter Search" },
            { "<c-s>", mode = { "c" },           function() require("flash").toggle() end,            desc = "Toggle Flash Search" },
        },
    },
    {
        "sainnhe/everforest",
        lazy = false,
        priority = 1000,
    },
    {
        "esmuellert/codediff.nvim",
        version = "*", -- Track stable releases; current Atlas requires CodeDiff >= 3.0.0.
        cmd = "CodeDiff",
        -- Conflict workflow: accept every hunk, then :w in the result pane (bottom).
        -- Accepting edits the buffer; saving alone does not mark the Git conflict resolved.
        -- In the CodeDiff explorer, press - on that file to stage/mark it resolved.
        -- Review the result before staging, then continue the merge/rebase in your Git tool.
    },
    {
        "ywpkwon/yank-path.nvim",
        dependencies = { "ibhagwan/fzf-lua" },
        config = function()
            local yank_path = require "yank-path"
            yank_path.setup {
                default_mapping = false,
                use_oil = true,
            }
            yank_path.register_provider(function()
                -- Atlas reviews use CodeDiff; resolve real paths instead of virtual buffer names.
                local lifecycle = package.loaded["codediff.ui.lifecycle"]
                if not lifecycle then return end

                local tab = vim.api.nvim_get_current_tabpage()
                local buf = vim.api.nvim_get_current_buf()
                local left, right = lifecycle.get_buffers(tab)
                if buf ~= left and buf ~= right then return end

                local original, modified = lifecycle.get_paths(tab)
                local first, second = original, modified
                if buf == right then
                    first, second = modified, original
                end
                if first and first.absolute ~= "" then return first.absolute end
                if second and second.absolute ~= "" then return second.absolute end
            end)
        end,
    },
    {
        "yousefhadder/markdown-plus.nvim",
        ft = "markdown",
        opts = {},
    },
    {
        "willfish/herdr-navigator.nvim",
        config = function() require("herdr-navigator").setup() end,
    },
    {
        "selimacerbas/mdkite.nvim",
        -- a kitehost.nvim checkout under another dir name needs its spec to
        -- say name = "kitehost.nvim", or lazy.nvim clones upstream beside it
        dependencies = { "selimacerbas/kitehost.nvim" },
        -- kitehost.nvim v2.0.0 or newer, the first release with its Host check
        config = function()
            require("mdkite").setup {
                instance_mode = "takeover", -- "takeover" or "multi" (see below)
                port = 0, -- 0 = auto (8421 for takeover, OS-assigned for multi)
                host = "127.0.0.1", -- bind address; "0.0.0.0" for network access (see Remote access)
                open_browser = false, -- browser is opened from on_start so takeover joins open it too

                -- nil = system default browser
                -- string = browser name ("Firefox") or binary ("google-chrome")
                -- table = full command, URL appended ({ "google-chrome", "--incognito" })
                -- On macOS, string values are passed via `open -a <name>`.
                browser = nil,

                content_name = "content.md", -- workspace content file
                index_name = "index.html", -- workspace HTML file
                custom_css = "", -- CSS file layered over bundled styles (~ and $VARS ok; "" = off)
                workspace_dir = nil, -- nil = auto (shared for takeover, per-buffer for multi); multi mode serves a set directory whole, so keep nothing else in it: on a network bind its other files need no token

                overwrite_index_on_start = true, -- copy plugin's index.html on every start

                auto_refresh = true, -- auto-update on buffer changes
                auto_refresh_events = { -- which events trigger refresh
                    "InsertLeave",
                    "TextChanged",
                    "TextChangedI",
                    "BufWritePost",
                },
                debounce_ms = 300, -- debounce interval
                notify_on_refresh = false, -- show notification on refresh

                mermaid_renderer = "js", -- "js" (browser mermaid.js) or "rust" (mmdr CLI, ~400x faster)

                default_theme = "dark", -- "dark" or "light"; initial preview theme (toggleable in browser)

                yaml_mode = "panel", -- front matter: "panel" (collapsible above preview), "hide", or "raw"

                filetypes = { "md" }, -- more filetypes previewed whole as markdown, e.g. { "quarto", "rmd" } (see Other filetypes)

                allow_raw_html = true, -- render raw HTML in markdown; false is meant to render it as text and is being hardened (see Security)

                scroll_sync = true, -- browser follows cursor position

                -- Fraction (0–1): vertical position of the final line when scrolled to end.
                -- 0.5 = middle of viewport (default), 1.0 = bottom edge (no extra space)
                bottom_padding = 0.5,

                hooks = {
                    on_start = function(url) vim.ui.open(url) end, -- open both fresh previews and takeover joins
                    on_stop = nil, -- fun()|nil, called after preview stops
                },
            }
        end,
    },
    {
        "adalessa/laravel.nvim",
        dependencies = {
            "MunifTanjim/nui.nvim",
            "nvim-lua/plenary.nvim",
            "nvim-neotest/nvim-nio",
        },
        ft = { "php", "blade" },
        event = { "BufEnter composer.json" },
        keys = {
            { "<leader>ll", function() Laravel.pickers.laravel() end, desc = "Laravel: Picker" },
            { "<leader>la", function() Laravel.pickers.artisan() end, desc = "Laravel: Artisan Picker" },
            { "<leader>lr", function() Laravel.pickers.routes() end, desc = "Laravel: Routes Picker" },
            { "<leader>lm", function() Laravel.pickers.make() end, desc = "Laravel: Make Picker" },
            {
                "<leader>lc",
                function() Laravel.pickers.commands() end,
                desc = "Laravel: Custom Commands Picker",
            },
            { "<leader>lo", function() Laravel.pickers.resources() end, desc = "Laravel: Resources Picker" },
            { "<leader>lh", function() Laravel.run "artisan docs" end, desc = "Laravel: Documentation" },
            { "<leader>lt", function() Laravel.commands.run "actions" end, desc = "Laravel: Code Actions" },
            { "<leader>lu", function() Laravel.commands.run "hub" end, desc = "Laravel: Artisan Hub" },
            { "<leader>lp", function() Laravel.commands.run "command_center" end, desc = "Laravel: Command Center" },
            { "<c-g>", function() Laravel.commands.run "view:finder" end, desc = "Laravel: View Finder" },
            {
                "gf",
                function()
                    if Laravel.app("gf").cursorOnResource() then return "<cmd>lua Laravel.commands.run('gf')<cr>" end
                    return "gf"
                end,
                expr = true,
                noremap = true,
                desc = "Laravel: Go to resource",
            },
        },
        opts = {
            -- These async extensions access deleted CodeDiff buffers after yielding.
            -- Disable until laravel.nvim checks buffer validity after async work.
            extensions = {
                model_info = { enable = false },
                diagnostic = { enable = false },
                route_info = { enable = false },
                override = { enable = false },
            },
            features = {
                pickers = {
                    provider = "fzf-lua", -- telescope | fzf-lua | snacks | ui.select
                },
            },
        },
    },
    {
        dir = "~/yq-parser",
        lazy = true,
    },
    {
        "basola21/PDFview",
        lazy = false,
        dependencies = { "nvim-telescope/telescope.nvim" },
    }
}
