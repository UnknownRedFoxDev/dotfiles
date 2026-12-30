function GrepByCwd()
    local success, input = pcall(vim.fn.input, { prompt = "Grep > " })
    if success and input ~= "" then
        require("telescope.builtin").grep_string({ search = input, cwd = vim.fn.expand('%:h') })
    end
end

function FindTaskByHUID()
    local curr_line = vim.api.nvim_get_current_line()
    local huid_pattern = "%d%d%d%d%d%d%d%d%-%d%d%d%d%d%d"
    local match = string.match(curr_line, huid_pattern)
    if not match then
        vim.notify("No task timestamp found on line", vim.log.levels.WARN)
        return
    end

    -- TASK(20260719-172727): bogus amongus
    local path = vim.fs.find(match, {
        path = vim.uv.cwd(),
        limit = 1,
    })

    if #path == 0 then
        vim.notify("No task of HUID: " .. match .. " was found", vim.log.levels.WARN)
        return
    end

    vim.cmd('botright 16split')
    vim.cmd('e ' .. path[1] .. "/TASK.md")
    vim.cmd('normal! gg')

    -- require("telescope.builtin").live_grep({
    --     cwd = vim.fn.expand('%:p:h'),
    --     default_text = comment_char .. " TODO\\(" .. timestamp .. "\\)",
    --     grep_open_files = true,
    -- })
end

function AlignSections(opts)
    local sep = ""

    if opts ~= nil then
        sep = opts.args
    end

    if sep == "" or sep == nil then
        sep = vim.fn.input("Align regexp: ")
    end

    local f_line = opts.line1
    local l_line = opts.line2

    -- Exit if user cancels input
    if sep == "" then
        return
    end

    local extra  = 1
    local lines  = vim.api.nvim_buf_get_lines(0, f_line - 1, l_line, false)
    local maxpos = 0

    -- Escape special Lua pattern characters in the separator
    local safe_sep = sep:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")

    -- Pass 1: Find the maximum width of the prefix
    for _, line in ipairs(lines) do
        local prefix = line:match("(.-)%s*" .. safe_sep)
        if prefix then
            if #prefix > maxpos then
                maxpos = #prefix
            end
        end
    end

    -- Pass 2: Reconstruct lines
    local new_lines = {}
    for _, line in ipairs(lines) do
        local prefix, suffix = line:match("(.-)%s*(" .. safe_sep .. ".*)")
        if prefix and suffix then
            local padding = string.rep(" ", maxpos - #prefix + extra)
            table.insert(new_lines, prefix .. padding .. suffix)
        else
            table.insert(new_lines, line)
        end
    end

    vim.api.nvim_buf_set_lines(0, f_line - 1, l_line, false, new_lines)
end

function RunLastCommandRan()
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

function DisplayScratch()
    local buf_name = "*Scratch*"
    local target_win = nil
    local target_buf = nil

    for _, win in ipairs(vim.api.nvim_list_wins()) do
        local buf = vim.api.nvim_win_get_buf(win)
        local name = vim.api.nvim_buf_get_name(buf)
        if name:match(vim.pesc(buf_name) .. "$") then
            target_win = win
            target_buf = buf
            break
        end
    end


    local new_buf = vim.api.nvim_create_buf(true, true)
    vim.bo[new_buf].buftype = "nofile"
    vim.bo[new_buf].filetype = "markdown"

    local header = {
        ";; This buffer is for notes you don't want to save. You can evaluate your lua functions here too.",
        ";; If you want to create a file, visit that file with `:e <filename>`",
        ";; then enter the text in that file's own buffer.",
        "",
        "",
    }

    vim.api.nvim_buf_set_lines(new_buf, 0, -1, false, header)
    if not target_win then
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            local name = vim.api.nvim_buf_get_name(buf)
            if name:match(vim.pesc(buf_name) .. "$") then
                target_buf = buf
                break
            end
        end
    end
    if target_buf then vim.api.nvim_buf_delete(target_buf, { force = true })
    end
    vim.api.nvim_buf_set_name(new_buf, buf_name)
    vim.api.nvim_win_set_buf(0, new_buf)

    vim.cmd('normal! G')  -- Go to the bottom the buffer
end

function OpenFileUnderCursor()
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

local function isTasksDirPresent()
    local isTasksDirPresent = vim.system({ "tatr", "ls" }):wait()

    if isTasksDirPresent.code == 1 then
        vim.notify("Tasks is not present", vim.log.levels.INFO)
    --     vim.ui.input({
    --         prompt = "No tasks/ directory was found. Create one? Y/n: ",
    --     }, function(choice)
    --         if choice == "" or choice == "y" or choice == "Y" then
    --             vim.system({ "tatr", "init", "y" }):wait()
    --         else
    --             cancelCommand = true
    --         end
    --     end)
        return false
    end
    return true
end

function CreateAndOpenTask(title)
    local result = ""
    -- result = vim.api.nvim_exec2("!tatr new --no-editor ".. title, {output = true})
    result = vim.system({ "tatr", "new", "--no-editor", title }):wait()

    if result == nil or result == "" then
        return;
    end

    local match = result.stderr:match(": (.-)$")

    if match == "" then
        vim.notify("Failed to find match", vim.log.levels.ERROR)
        return;
    end

    vim.cmd('botright 16split')
    vim.cmd(string.format("edit %s", match))
end

function newTask()
    local status, title = pcall(function()
        return vim.fn.input("task title: ")
    end)

    if not status or title == "" or title == nil then
        return
    end

    if isTasksDirPresent() then
        CreateAndOpenTask(title)
    end
end

-- TASK(): aaaaaaaaaaaaaaaaaa
function CreateTaskFromComment()
    local curr_line = vim.api.nvim_get_current_line()
    local huid_pattern = "%w+%(%): (%w+)"
    local match = string.match(curr_line, huid_pattern)
    if not match then
        vim.notify("No task match found on line", vim.log.levels.WARN)
        return
    end

    if isTasksDirPresent() then
        CreateAndOpenTask(match)
    end
end

function copyHuidToClipboard()
    local huid_pattern = "/?(%d+%-%d+)/?"
    -- local path = "/home/user/19970101-000000/TASK.md"
    -- local path = "/home/unknownredfoxo/dev/env/tasks/20260824-235359"
    local path = vim.fn.expand('%:p:h')
    local match = string.match(path, huid_pattern)
    -- local match_str = "(none)"
    -- if match ~= nil then
    --     match_str = match
    -- end
    --
    -- local msg = "Found huid: \""
    --             .. match_str
    --             .. "\" for path: \""
    --             .. path .. "\""
    -- vim.notify(msg, vim.log.levels.ERROR)

    if match ~= nil then
        vim.fn.setreg("+", match);
    end
end

function FindFirstError()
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

    OpenFileUnderCursor()
end

function SwitchSplitToMain()
    local current_win = vim.api.nvim_get_current_win()
    for _, win in ipairs(vim.api.nvim_list_wins()) do
        if win ~= current_win then
            vim.api.nvim_win_close(win, true)
        end
    end
end

function RenameBuffer()
    local curr_buf = vim.api.nvim_get_current_buf()
    local old_name = vim.fs.basename(vim.api.nvim_buf_get_name(curr_buf))
    local success, input = pcall(vim.fn.input, { prompt = "Rename buffer " .. old_name .. " to: " })
    local set_name = true

    if success and input ~= "" and input ~= old_name then
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            if input == vim.fs.basename(vim.api.nvim_buf_get_name(buf)) then
                success, res = pcall(vim.fn.input, { prompt = "There is already a buffer named \"" .. input .. "\", do wish to kill it first? [y,n,q] " })
                if success and res ~= "" then
                    if res == "y" or res == "Y" then
                        vim.api.nvim_buf_delete(buf, { force = true })
                    else
                        set_name = false
                    end
                    break
                end
            end
        end
        if set_name == true then
            vim.api.nvim_buf_set_name(curr_buf, input)
        end
    end
end
