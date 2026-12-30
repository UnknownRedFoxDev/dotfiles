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

vim.api.nvim_clear_autocmds({ group = "nvim.terminal", event = "TermClose" })
local exitmsg_ns = vim.api.nvim_create_namespace("custom_termClose")

vim.api.nvim_create_autocmd("TermClose", {
    callback = function (ev)
        if not vim.api.nvim_buf_is_valid(ev.buf) then return end
        if vim.bo[ev.buf].buftype ~= "terminal" then return end

        local exit_code = vim.v.event.status
        local prefix = "Process "
        local status_text = (exit_code == 0) and "finished" or "exited abnormally"
        local join_status = " with code "
        local date = " at " .. os.date("%H:%M:%S %Y-%m-%d")
        local duration_str = ""

        local start_time = vim.b[ev.buf].start_time
        if start_time ~= nil then
            local elapsed_ms = (vim.uv.hrtime() - start_time) / 1e6
            local duration
            if elapsed_ms >= 1000 then
                duration = string.format("%.2fs", elapsed_ms / 1000)
            else
                duration = string.format("%dms", math.floor(elapsed_ms))
            end
            duration_str = ", duration: " .. duration
        end

        if exit_code == 0 then
            vim.api.nvim_buf_set_extmark(ev.buf, exitmsg_ns, ev.data.pos, 0, {
                virt_text = {
                    {prefix, "Normal"},
                    {status_text, "DiagnosticOk"},
                    {date, "Normal"},
                    {duration_str, "Normal"},
                },
                virt_text_pos = "overlay",
            })
        else
            vim.api.nvim_buf_set_extmark(ev.buf, exitmsg_ns, ev.data.pos, 0, {
                virt_text = {
                    {prefix, "Normal"},
                    {status_text, "DiagnosticError"},
                    {join_status, "Normal"},
                    {tostring(exit_code), "DiagnosticError"},
                    {date, "Normal"},
                    {duration_str, "Normal"},
                },
                virt_text_pos = "overlay",
            })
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
