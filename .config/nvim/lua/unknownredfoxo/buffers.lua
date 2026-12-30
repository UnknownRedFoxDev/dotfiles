local M = {}

--- Build the header string for the command
---@param cmd string
---@param cwd string
---@return string
local function build_header(cmd, cwd)
    return "printf '-*- mode: command; default-directory: \"" .. cwd .. "\" -*-\\nProcess started at " .. os.date("%Y-%m-%d %H:%M:%S") .. "\\n\\n" .. cmd .. "\\n'; " .. cmd
end
--- Format elapsed time
---@param elapsed_ns number
---@return string
local function format_elapsed_time(elapsed_ns)
    local elapsed_ms = elapsed_ns / 1e6
    if elapsed_ms >= 1000 then
        return string.format("%.2fs", elapsed_ms / 1000)
    else
        return string.format("%dms", math.floor(elapsed_ms))
    end
end

--- Build the completion status message
---@param exit_code number
---@param duration string
---@return string
local function build_status_message(exit_code, duration)
    local prefix = "Process "
    local status_text = (exit_code == 0) and "finished" or "exited abnormally"
    local full_status = (exit_code == 0) and status_text or (status_text .. " with code " .. tostring(exit_code))
    return prefix .. full_status .. string.format(" at %s", os.date("%H:%M:%S %Y-%m-%d")) .. ", duration: " .. duration
end

--- Apply syntax highlighting to the status line
---@param buf number
---@param line_idx number
---@param exit_code number
---@param status_text string
local function apply_status_highlighting(buf, line_idx, exit_code, status_text)
    local ns_id = vim.api.nvim_create_namespace("run_cmd_status")
    local symbol_hl = (exit_code == 0) and "DiagnosticOk" or "DiagnosticError"

    local line = vim.api.nvim_buf_get_lines(buf, line_idx, line_idx + 1, false)[1]
    local status_start = string.len("Process ")
    local status_end = status_start + string.len(status_text)

    vim.api.nvim_buf_add_highlight(buf, ns_id, symbol_hl, line_idx, status_start, status_end)

    if exit_code ~= 0 then
        local exit_code_start = status_end + string.len(" with code ")
        local exit_code_end = exit_code_start + string.len(tostring(exit_code))
        vim.api.nvim_buf_add_highlight(buf, ns_id, symbol_hl, line_idx, exit_code_start, exit_code_end)
    end
end

--- Scroll all windows showing the buffer to the bottom
---@param buf number
local function scroll_windows_to_bottom(buf)
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
        if vim.api.nvim_win_is_valid(win) then
            vim.api.nvim_win_call(win, function()
                local total_lines = vim.api.nvim_buf_line_count(buf)
                vim.api.nvim_win_set_cursor(win, { total_lines, 0 })
            end)
        end
    end
end

--- Replace exit message with custom status
---@param buf number
---@param last_content_line number
---@param full_msg string
local function replace_exit_message(buf, last_content_line, full_msg)
    vim.api.nvim_buf_set_lines(buf, last_content_line, -1, false, { "", full_msg })
end

-- ============================================================================
--                                 PUBLIC API
-- ============================================================================

--- Create and configure a new buffer
---@return number buf Buffer number
function M.create_and_configure_buffer(opts)
    opts = opts or {}
    local buf = vim.api.nvim_create_buf(true, true)
    if buf then
        vim.bo[buf].buftype = opts.buftype or 'nofile'
    end
    return buf
end


--- Find the last content line in buffer
---@param buf number
---@return number Line index
function M.find_last_content_line(buf)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    for i = #lines, 1, -1 do
        if lines[i]:match("%S") then
            return i - 1  -- 0-indexed
        end
    end
    return 0
end


--- Find a window that has a buffer with the given name pattern
---@param buf_name string
---@return number? win Window number if found
---@return number? buf Buffer number if found
function M.find_window_and_buffer(buf_name)
    for _, win in ipairs(vim.api.nvim_list_wins()) do
        local buf = vim.api.nvim_win_get_buf(win)
        local name = vim.api.nvim_buf_get_name(buf)
        if name:match(vim.pesc(buf_name) .. "$") then
            return win, buf
        end
    end
    return nil, nil
end

--- Find a window that has a buffer with the given name pattern
---@param buf_name string
---@return number? win Window number if found
function M.get_window_by_buf_name(buf_name)
    local win, _ = M.find_window_and_buffer(buf_name)
    return win
end

--- Delete a buffer by name pattern
---@param buf_name string
function M.delete_buffer(buf_name)
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        local name = vim.api.nvim_buf_get_name(buf)
        if name:match(vim.pesc(buf_name) .. "$") then
            vim.api.nvim_buf_delete(buf, { force = true })
            break
        end
    end
end

function M.create_custom_buffer(buf_name, reuse_current_window, delete_prev_buf_instance, split_size)
    split_size = split_size or 16

    if reuse_current_window == true then
        local old_buf = vim.api.nvim_get_current_buf()
        local new_buf = M.create_and_configure_buffer()
        vim.api.nvim_win_set_buf(0, new_buf)
        if old_buf ~= new_buf then
            vim.api.nvim_buf_delete(old_buf, { force = true })
        end
        return new_buf
    end

    local target_win = M.get_window_by_buf_name(buf_name)
    if target_win then
        vim.api.nvim_win_close(target_win, true)
    end
    vim.cmd(string.format("botright %dsplit", split_size))

    if delete_prev_buf_instance then
        M.delete_buffer(buf_name)
    end

    local new_buf = M.create_and_configure_buffer()
    vim.api.nvim_win_set_buf(0, new_buf)
    return new_buf
end
function M.wrap_cmd(cmd, buf_name)
    local cwd = vim.uv.cwd()
    local header = build_header(cmd, cwd)
    local wrapped_cmd = string.format("%s -c %s", vim.o.shell, vim.fn.shellescape(header))
    return wrapped_cmd
end

local function run_term_cmd(curr_buf, wrapped_cmd)
    local start_time = vim.uv.hrtime()
    vim.fn.jobstart(wrapped_cmd, {
        term = true,
        on_exit = function(_, exit_code, _)
            local elapsed_ns = vim.uv.hrtime() - start_time
            local duration_str = format_elapsed_time(elapsed_ns)

            local prefix = "Process "
            local status_text = (exit_code == 0) and "finished" or "exited abnormally"
            local full_status = (exit_code == 0) and status_text or (status_text .. " with code " .. tostring(exit_code))
            local full_msg = build_status_message(exit_code, duration_str)

            vim.defer_fn(function()
                if not vim.api.nvim_buf_is_valid(curr_buf) then return end

                vim.bo[curr_buf].modifiable = true

                local last_content_line = M.find_last_content_line(curr_buf)
                replace_exit_message(curr_buf, last_content_line + 1, full_msg)

                apply_status_highlighting(curr_buf, last_content_line + 2, exit_code, status_text)

                vim.bo[curr_buf].modifiable = false

                scroll_windows_to_bottom(curr_buf)
            end, 5)
        end,
    })
end

local function run_buf_cmd(curr_buf, wrapped_cmd, buf_name)
    local start_time = vim.uv.hrtime()
    vim.fn.jobstart(wrapped_cmd, {
        term = true,
        on_exit = function(_, exit_code, _)
            local elapsed_ns = vim.uv.hrtime() - start_time
            local duration_str = format_elapsed_time(elapsed_ns)
            local prefix = "Process "
            local status_text = (exit_code == 0) and "finished" or "exited abnormally"
            local full_status = (exit_code == 0) and status_text or (status_text .. " with code " .. tostring(exit_code))

            if not vim.api.nvim_buf_is_valid(curr_buf) then return end

            -- Capture terminal output
            local last_content_line = M.find_last_content_line(curr_buf)
            local lines = vim.api.nvim_buf_get_lines(curr_buf, 0, last_content_line+1, false)

            -- Create replacement buffer
            local new_buf = vim.api.nvim_create_buf(true, true)
            vim.bo[new_buf].buftype = "nofile"
            vim.bo[new_buf].modifiable = true

            table.insert(lines, "")
            table.insert(lines, prefix .. full_status .. " at " .. os.date("%H:%M:%S %Y-%m-%d") .. ", duration: " .. duration_str)
            vim.api.nvim_buf_set_lines(new_buf, 0, -1, false, lines)
            apply_status_highlighting(new_buf, last_content_line+1, exit_code, status_text)

            vim.bo[new_buf].modifiable = false

            vim.api.nvim_win_set_buf(0, new_buf)

            vim.api.nvim_buf_delete(curr_buf, { force = true })
            vim.api.nvim_buf_set_name(new_buf, buf_name)
            vim.b[new_buf].buf_cwd = vim.uv.cwd()
            vim.b[new_buf].cmd_ran = cmd

            scroll_windows_to_bottom(new_buf)
        end,
    })
end

function M.execute_command_buffer(cmd, wrapped_cmd, buf_name)
    local curr_buf = vim.api.nvim_get_current_buf()
    local old_name = vim.fs.basename(vim.api.nvim_buf_get_name(curr_buf))
    local reuse_curr_win = (vim.b[curr_buf].cmd_ran ~= nil)
    curr_buf = M.create_custom_buffer(buf_name, reuse_curr_win, true)

    if curr_buf then
        -- run_buf_cmd(curr_buf, wrapped_cmd, buf_name)
        run_term_cmd(curr_buf, wrapped_cmd)

        if reuse_curr_win == true then
            vim.api.nvim_buf_set_name(curr_buf, old_name)
        else
            vim.api.nvim_buf_set_name(curr_buf, buf_name)
        end
        vim.b[curr_buf].buf_cwd = vim.uv.cwd()
        vim.b[curr_buf].cmd_ran = cmd
        vim.cmd("normal! G")
    end
end

return M
