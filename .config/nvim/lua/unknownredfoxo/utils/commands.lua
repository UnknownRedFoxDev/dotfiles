local M = {}

function M.runLastCommandRan()
    local buffers = require("unknownredfoxo.buffers")
    local buf_name = "*Run Output*"
    local cmd_ran = vim.b[vim.api.nvim_win_get_buf(0)].cmd_ran
    if cmd_ran == nil or cmd_ran == "" then
        cmd_ran = _G.last_command_ran
    end

    if cmd_ran ~= nil and cmd_ran ~= "" then
        local wrapped_cmd = buffers.wrap_cmd(cmd_ran, buf_name)
        buffers.execute_command_buffer(cmd_ran, wrapped_cmd, buf_name)
    end
end

return M
