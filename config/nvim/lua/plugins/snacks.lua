local function git_status_preview(ctx)
    local status = ctx.item.status
    if status == "??" or status == "!!" then return Snacks.picker.preview.file(ctx) end

    -- Snacks highlights unified patches, not the output of Git's configured Difftastic driver.
    local cmd = { "git", "--no-pager", "--literal-pathspecs", "diff", "--no-ext-diff", "--no-color" }
    if status == "AA" or status == "DD" or status:find("U", 1, true) then
        cmd[#cmd + 1] = "--cc"
    elseif status:sub(1, 1) ~= " " then
        cmd[#cmd + 1] = "--cached"
    end
    vim.list_extend(cmd, { "--", ctx.item.file, ctx.item.rename })
    return Snacks.picker.preview.cmd(cmd, ctx, { ft = "diff" })
end

---@type LazySpec
return {
    "folke/snacks.nvim",
    opts = {
        input = { enabled = true },
        picker = {
            enabled = true,
            ui_select = true,
            win = {
                input = {
                    keys = {
                        ["<c-d>"] = { "preview_scroll_down", mode = { "i", "n" } },
                        ["<c-u>"] = { "preview_scroll_up", mode = { "i", "n" } },
                    },
                },
                list = {
                    keys = {
                        ["<c-d>"] = "preview_scroll_down",
                        ["<c-u>"] = "preview_scroll_up",
                    },
                },
            },
            sources = {
                git_status = { preview = git_status_preview },
                select = {
                    win = {
                        input = {
                            keys = {
                                ["<c-d>"] = { "list_scroll_down", mode = { "i", "n" } },
                                ["<c-u>"] = { "list_scroll_up", mode = { "i", "n" } },
                            },
                        },
                        list = {
                            keys = {
                                ["<c-d>"] = "list_scroll_down",
                                ["<c-u>"] = "list_scroll_up",
                            },
                        },
                    },
                },
            },
        },
    },
}
