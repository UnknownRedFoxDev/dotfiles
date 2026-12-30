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

function DisplayBuffers()
  local builtin = require('telescope.builtin')
  local themes = require('telescope.themes')

  -- Open the standard buffer list using a clean dropdown theme
  builtin.buffers(themes.get_dropdown({
    winblend = 10,
    previewer = false, -- Turn off preview if you want it to look minimal like a mini-buffer
    shorten_path = true,
  }))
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
        -- vim.cmd('botright 16split')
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

function DisplayBuffers()
  local builtin = require('telescope.builtin')
  local themes = require('telescope.themes')

  -- Open the standard buffer list using a clean dropdown theme
  builtin.buffers(themes.get_dropdown({
    winblend = 10,
    previewer = false, -- Turn off preview if you want it to look minimal like a mini-buffer
    shorten_path = true,
  }))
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

-- local function get_buffer_names()
--     local names = {}
--     for _, buf in ipairs(vim.api.nvim_list_bufs()) do
--         if vim.api.nvim_buf_is_loaded(buf) then
--             local name = vim.api.nvim_buf_get_name(buf)
--             if name ~= "" then
--                 -- Extract just the filename or tail path for easy reading
--                 table.insert(names, vim.fs.basename(name))
--             end
--         end
--     end
--     return names
-- end
--
-- -- Custom completion function passed to vim.fn.input
-- _G.buffer_input_completion = function(ArgLead, CmdLine, CursorPos)
--     local buffer_names = get_buffer_names()
--
--     if ArgLead == "" then
--         return buffer_names
--     end
--
--     -- Uses Neovim's built-in fuzzy matcher
--     return vim.fn.matchfuzzy(buffer_names, ArgLead)
-- end
--
-- -- Usage wrapper
-- function prompt_buffer_name()
--     local status, input = pcall(function()
--         return vim.fn.input({
--             prompt = "Buffer: ",
--             completion = "customlist,v:lua.buffer_input_completion",
--         })
--     end)
--
--     vim.cmd("redraw");
--     local selected_buf = input
--     if status and input ~= "" then
--         local buffer_names = get_buffer_names()
--         local matches = vim.fn.matchfuzzy(buffer_names, input)
--         selected_buf = matches[1] or input
--
--         vim.notify(string.format("Selected buffer: %s", selected_buf), vim.log.levels.INFO);
--     end
--
--     local target_buf = nil
--     for _, buf in ipairs(vim.api.nvim_list_bufs()) do
--         local name = vim.api.nvim_buf_get_name(buf)
--         if name:match(vim.pesc(selected_buf) .. "$") then
--             target_buf = buf
--             break
--         end
--     end
--
--     vim.api.nvim_win_set_buf(0, target_buf)
-- end

--
-- local buffer_names = {}
-- local delimer_pattern = "[%s%.,%-_/]"
--

function live_buffer_prompt(opts)
    opts = opts or {}
    local prompt_label = opts.prompt or "Input: "
    local get_candidates = opts.get_candidates or function() return {} end
    local delimer_pattern = opts.delimers or "[%s,%-_/]"
    local input = opts.initial_input or ""
    local prefer_candidate = opts.prefer_candidate or false
    local history = opts.history or {}

    local cursor = opts.initial_cursor or 1 -- from 1 to #input+1

    local bs_keys = { [string.char(127)] = true, [string.char(8)] = true, [vim.keycode("<BS>")] = true, }
    local ctrl_bs_keys = { [string.char(8)] = true, [string.char(23)] = true, [vim.keycode("<C-BS>")] = true, [vim.keycode("<C-W>")] = true, }
    local del_keys = { ["\128\107D"] = true, [vim.keycode("<Del>")] = true, }
    local ctrl_del_keys = { ["\128\252\4\128\107D"] = true, [vim.keycode("<C-Del>")] = true, }

    local up_keys = { ["\128\107ku"] = true, [vim.keycode("<Up>")] = true, }
    local down_keys = { ["\128\107kd"] = true, [vim.keycode("<Down>")] = true, }
    local left_keys = { ["\128\107kl"] = true, [vim.keycode("<Left>")] = true, }
    local right_keys = { ["\128\107kr"] = true, [vim.keycode("<Right>")] = true, }

    local ctrl_left_keys = { ["\128\253U"] = true, ["\128\252\4\128\107kl"] = true, [vim.keycode("<C-Left>")] = true, [string.char(2)] = true, }
    local ctrl_right_keys = { ["\128\253V"] = true, ["\128\252\4\128\107kr"] = true, [vim.keycode("<C-Right>")] = true, [string.char(6)] = true, }

    local home_keys = { ["\128\107kh"] = true, [vim.keycode("<Home>")] = true, [string.char(1)] = true, }
    local end_keys = { ["\128\107@7"] = true, [vim.keycode("<End>")] = true, [string.char(5)] = true, }
    local tab_keys = {[string.char(9)] = true,}

    local history_idx = #history + 1
    local saved_typed_input = ""

    while true do
        local prefix = input:match("([^/]*)$") or input
        local active_candidates = tab_candidates or get_candidates(input, prefix)

        local first_hint = active_candidates[1] or ""
        local remaining_hints = {}
        local trim_hints = false

        for i = 2, #active_candidates do
            if i > 8 then
                trim_hints = true
                break
            end
            table.insert(remaining_hints, active_candidates[i])
        end

        local start_hints = first_hint ~= "" and (#remaining_hints > 0 and " {" or #remaining_hints == 0 and " [") or ""
        local end_hints = first_hint ~= "" and (#remaining_hints > 0 and (trim_hints and " | ...}" or "}") or  #remaining_hints == 0 and "]") or ""
        local hint_str = ""
        if first_hint ~= "" then
            if #remaining_hints > 0 then
                hint_str = string.format(" | %s", table.concat(remaining_hints, " | "))
            end
        end

        local head = input:sub(1, cursor - 1)
        local char_at_cursor = input:sub(cursor, cursor)
        local tail = ""

        if char_at_cursor == "" then
            char_at_cursor = " "
        else
            tail = input:sub(cursor + 1) .. " "
        end
        vim.cmd("redraw")
        vim.api.nvim_echo({
            -- { prompt_label,   "Title"},
            { prompt_label,   "Special"},
            { head,           "Normal"  },
            { char_at_cursor, "Cursor"  },
            { tail,           "Normal"  },
            { start_hints,    "Normal"},
            { first_hint,     "MatchParen"},
            { hint_str,       "Normal" },
            { end_hints,      "Normal" },
        }, false, {})

        io.stdout:write("\27[?25l")

        local function cleanup()
            io.stdout:write("\27[?25h")
            vim.cmd("redraw")
            print("")
        end
        local ok, char = pcall(vim.fn.getcharstr)

        -- -------------------------
        -- PRINT KEYCODE
        -- input = input .. "Bytes: " .. vim.inspect({ char:byte(1, #char) })
        -- -------------------------

        if not tab_keys[char] then
            tab_candidates = nil
            tab_base_prefix = ""
            tab_tail_remainder = ""
        end

        if not ok or char == "\27" or char == vim.keycode("<Esc>") then
            cleanup()
            return nil
        elseif char == "\r" or char == "\n" or char == vim.keycode("<CR>") then
            cleanup()
            if prefer_candidate and active_candidates[1] then
                return active_candidates[1]
            end
            return input ~= "" and input or active_candidates[1]

        --  ================ [ LEFT KEY ] ================
        elseif left_keys[char] then
            if cursor > 1 then cursor = cursor - 1 end
        elseif ctrl_left_keys[char] then
            while cursor > 1 and input:sub(cursor - 1, cursor - 1):match(delimer_pattern) do
                cursor = cursor - 1
            end

            while cursor > 1 and not input:sub(cursor - 1, cursor - 1):match(delimer_pattern) do
                cursor = cursor - 1
            end

        --  ================ [ RIGHT KEY ] ================
        elseif right_keys[char] then
            if cursor <= #input then cursor = cursor + 1 end
        elseif ctrl_right_keys[char] then
            while cursor <= #input and not input:sub(cursor, cursor):match(delimer_pattern) do
                cursor = cursor + 1
            end

            while cursor <= #input and input:sub(cursor, cursor):match(delimer_pattern) do
                cursor = cursor + 1
            end

        --  ================ [ UP KEY ] ================
        elseif up_keys[char] then
            if #history > 0 then
                if history_idx > #history then
                    saved_typed_input = input
                end
                if history_idx > 1 then
                    history_idx = history_idx - 1 -- going up the history (i.e. to the left)
                    input = history[history_idx]
                    cursor = #input + 1
                end
            end

        --  ================ [ DOWN KEY ] ================
        elseif down_keys[char] then
            if #history > 0 and history_idx <= #history then
                history_idx = history_idx + 1 -- going down the history (i.e. to the right)
                if history_idx > #history then
                    input = saved_typed_input
                else
                    input = history[history_idx]
                end
                cursor = #input + 1
            end

        --  ================ [ HOME KEY ] ================
        elseif home_keys[char] then
            cursor = 1

        elseif end_keys[char] then
            cursor = #input + 1

        -- DELETE KEY
        elseif ctrl_del_keys[char] then
            -- Removing the trailing delimer
            while cursor <= #input and input:sub(cursor, cursor):match(delimer_pattern) do
                input = input:sub(1, cursor - 1) .. input:sub(cursor + 1)
            end

            -- Removing the word until the delimiter is found
            while cursor <= #input and not input:sub(cursor, cursor):match(delimer_pattern) do
                input = input:sub(1, cursor - 1) .. input:sub(cursor + 1)
            end
        elseif del_keys[char] then
            if cursor <= #input then
                input = input:sub(1, cursor - 1) .. input:sub(cursor + 1)
            end

        -- BACKSPACE KEY
        elseif ctrl_bs_keys[char] then
            -- Removing the trailing delimer
            while cursor > 1 and input:sub(cursor - 1, cursor - 1):match(delimer_pattern) do
                input = input:sub(1, cursor - 2) .. input:sub(cursor)
                cursor = cursor - 1
            end

            -- Removing the word until the delimiter is found
            while cursor > 1 and not input:sub(cursor - 1, cursor - 1):match(delimer_pattern) do
                input = input:sub(1, cursor - 2) .. input:sub(cursor)
                cursor = cursor - 1
            end
        elseif bs_keys[char] then
            if cursor > 1 then
                input = input:sub(1, cursor - 2) .. input:sub(cursor)
                cursor = cursor - 1
            end

        elseif tab_keys[char] then
            if not tab_candidates then
                tab_candidates = {}
                for _, c in ipairs(active_candidates) do
                    table.insert(tab_candidates, c)
                end

                local left_part = input:sub(1, cursor - 1)
                local right_part = input:sub(cursor)

                local token_start = left_part:find("[^/]*$") or 1
                tab_base_prefix = left_part:sub(1, token_start - 1)

                local token_end = right_part:find("[/.]")
                tab_tail_remainder = token_end and right_part:sub(token_end) or ""
            end

            if #tab_candidates > 0 then
                if input ~= "" then
                    local selected_match = tab_candidates[1]
                    input = tab_base_prefix .. selected_match .. tab_tail_remainder
                    cursor = #tab_base_prefix + #selected_match + 1
                end

                table.insert(tab_candidates, table.remove(tab_candidates, 1))
            end

        elseif #char == 1 and char:byte() >= 32 then -- Printable characters
            input = input:sub(1, cursor - 1) .. char .. input:sub(cursor)
            cursor = cursor + 1
        end
    end
end

function select_buffers()
    local selected = live_buffer_prompt({
        prompt = "Buffer: ",
        prefer_candidate = true,
        get_candidates = function(_, prefix)
            local names = {}
            for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                if vim.api.nvim_buf_is_loaded(buf) then
                    local name = vim.api.nvim_buf_get_name(buf)
                    if name ~= "" then
                        table.insert(names, vim.fs.basename(name))
                    end
                end
            end
            if prefix and prefix ~= "" then
                names = vim.fn.matchfuzzy(names, prefix)
            end
            return names
        end,
    })
    if selected then
        local target_buf = nil
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            local name = vim.api.nvim_buf_get_name(buf)
            if name:match(vim.pesc(selected) .. "$") then
                target_buf = buf
                break
            end
        end

        if target_buf then
            vim.api.nvim_win_set_buf(0, target_buf)
        end
    end
    print("")
end

local function find_candidate_dirs(input_str, prefix)
    local expanded = vim.fn.expand(input_str)

    local dir
    if expanded:sub(-1) == "/" then
        dir = expanded
    else
        dir = vim.fs.dirname(expanded) or "."
    end

    if dir ~= "/" and dir:sub(-1) ~= "/" then
        dir = dir .. "/"
    end

    if vim.fn.isdirectory(dir) == 0 then
        return {}
    end

    local entries = vim.fn.readdir(dir)
    local dirs = {}
    local files = {}
    local candidates = {}

    for _, entry in ipairs(entries) do
        local is_dir = vim.fn.isdirectory(dir .. entry) == 1

        if is_dir then
            table.insert(dirs, entry .. "/")
        else
            table.insert(files, entry)
        end
    end

    if not prefix or prefix == "" then
        for _, d in ipairs(dirs) do table.insert(candidates, d) end
        for _, f in ipairs(files) do table.insert(candidates, f) end
        return candidates
    end

    dirs = vim.fn.matchfuzzy(dirs, prefix)
    files = vim.fn.matchfuzzy(files, prefix)

    for _, d in ipairs(dirs) do table.insert(candidates, d) end
    for _, f in ipairs(files) do table.insert(candidates, f) end
    return candidates
end

function FindFile()
    local cwd = vim.fn.getcwd()
    if cwd:sub(-1) ~= "/" then cwd = cwd .. "/" end
    local selected = live_buffer_prompt({
        prompt = "Find File: ",
        initial_input = cwd,
        initial_cursor = #cwd + 1,
        get_candidates = find_candidate_dirs,
    })

    if selected and selected ~= "" and selected ~= cwd then
        local full_path = vim.fn.fnameescape(vim.fn.expand(selected))
        if vim.fn.isdirectory(full_path) == 1 then
            print("Path: " .. full_path)
            vim.cmd(string.format("cd %s", full_path))
            -- if vim.api.nvim_get_option_value("buftype", {buf = 0}) == "acwrite" or
            --    vim.api.nvim_get_option_value("filetype", {buf = 0}) == "dired"then
            if vim.bo.buftype == "acwrite" or vim.bo.filetype == "dired" then
                vim.cmd.Dired()
            end
        else
            print("file: " .. full_path)
            vim.cmd(string.format("edit %s", full_path))
        end
    else
        print("")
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
