local M = {}

function M.grepByCwd()
    local success, input = pcall(vim.fn.input, { prompt = "Grep > " })
    if success and input ~= "" then
        require("telescope.builtin").grep_string({ search = input, cwd = vim.fn.expand('%:h') })
    end
end

function M.findFirstError()
    local lines = vim.api.nvim_buf_get_lines(0, 2, -1, false)
    local find_error_regex = "([^:\n%s]+):(%d+):(%d+):?"
    local file, line_num, col_num
    vim.cmd("normal! gg")
    for i, line in ipairs(lines) do
        file, line_num, col_num = string.match(line, find_error_regex)
        if file and line_num and col_num then
            -- print(string.format("File: %s\n\tat line: %d\n\ton column: %d\n", file, line_num, col_num))
            vim.api.nvim_win_set_cursor(0, { i + 2, 0 })
            break;
        end
    end

    openFileUnderCursor()
end

function M.openFileUnderCursor()
    -- Pattern matches: path/file.ext:digits (handles HUID folder structures cleanly)
    local line = vim.api.nvim_get_current_line()
    local path = ""
    local line_num = ""
    local col_num = ""
    path, line_num, col_num = line:match("([^:\n%s]+):(%d+):(%d+):?")

    if path == "" or path == nil then
        path, line_num = line:match("([^:\n%s]+):(%d+):")
    end

    if path == "" then
        print("No valid file path and line number found on this line.")
        return
    end

    -- Ensure the target window still exists, fallback to a smart split if it doesn't
    if _G.last_editor_win and vim.api.nvim_win_is_valid(_G.last_editor_win) then
        vim.api.nvim_set_current_win(_G.last_editor_win)
    else
        vim.cmd("wincmd k") -- Jump up one window as a sane fallback
        _G.last_editor_win = vim.api.nvim_get_current_win()
    end

    local target = ""
    if path ~= "" and path ~= nil then
        target = vim.fn.fnameescape(path)
    end

    if target ~= nil and target ~= "" then
        if col_num == nil then
            vim.cmd(string.format("edit +call\\ cursor(%d,1) %s", line_num, target))
        else
            vim.cmd(string.format("edit +call\\ cursor(%d,%s) %s", line_num, col_num, target))
        end
    end
end

return M
