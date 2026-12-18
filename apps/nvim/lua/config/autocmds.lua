-- Things that happen by themselves.
-- The group is emptied first, so running this file again doesn't double them.
local group = vim.api.nvim_create_augroup("config", { clear = true })

vim.api.nvim_create_autocmd("TextYankPost", {
    group = group,
    desc = "Flash what was copied",
    callback = function() vim.hl.on_yank() end,
})

vim.api.nvim_create_autocmd("BufReadPost", {
    group = group,
    desc = "Reopen a file at the last line",
    callback = function(args)
        local line = vim.api.nvim_buf_get_mark(args.buf, '"')[1]
        local commit = vim.bo[args.buf].filetype:match("^git")
        if not commit and line > 1 and line <= vim.api.nvim_buf_line_count(args.buf) then
            vim.cmd('normal! g`"')
        end
    end,
})
