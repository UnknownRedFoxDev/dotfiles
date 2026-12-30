vim.api.nvim_create_autocmd("TextYankPost", {
    desc = "",
    group = vim.api.nvim_create_augroup("kickstart_highlight-yank", { clear = true }),
    callback = function()
        -- vim.hl.hl_op()
        vim.highlight.on_yank()
    end,
})
vim.api.nvim_create_autocmd("BufWritePre", {
    pattern = "*",
    callback = function()
        local curPosBefore = vim.fn.getcurpos()
        vim.cmd("%s/\\s\\+$//e")
        vim.fn.setpos(".", curPosBefore)
    end,
})

vim.api.nvim_create_user_command("Format", function(args)
    local range = nil
    if args.count ~= -1 then
        local end_line = vim.api.nvim_buf_get_lines(0, args.line2 - 1, args.line2, true)[1]
        range = {
            start = { args.line1, 0 },
            ["end"] = { args.line2, end_line:len() },
        }
    end
    require("conform").format({ async = true, lsp_format = "fallback", range = range })
end, { range = true })

_G.last_editor_win = vim.api.nvim_get_current_win()

vim.api.nvim_create_autocmd("WinLeave", {
  callback = function()
    local buf = vim.api.nvim_win_get_buf(0)
    if not vim.b[buf].is_run_output and vim.bo[buf].buftype == "" and not vim.bo[buf].buftype == "terminal" then
      _G.last_editor_win = vim.api.nvim_get_current_win()
    end
  end,
})

local utils = require("unknownredfoxo.utils")
vim.api.nvim_create_user_command("FindTask",            utils.tasks.findTaskByHUID, {})
vim.api.nvim_create_user_command("CopyHuidToClipboard", utils.tasks.copyHuidToClipboard, {})
vim.api.nvim_create_user_command("GrepByCwd",           utils.search.grepByCwd, { range = true, nargs = "?" })
vim.api.nvim_create_user_command("FindFirstError",      utils.search.findFirstError, {})
vim.api.nvim_create_user_command("RenameBuffer",        utils.buffers.renameBuffer, {})
vim.api.nvim_create_user_command("AlignRegex",          utils.text.alignSections, { range = true, nargs = "?" })
