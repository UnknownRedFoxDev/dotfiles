local M = {}

function M.findTaskByHUID()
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

function M.isTasksDirPresent()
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

function M.copyHuidToClipboard()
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

function M.newTask()
    local status, title = pcall(function()
        return vim.fn.input("task title: ")
    end)

    if not status or title == "" or title == nil then
        return
    end

    if M.isTasksDirPresent() then
        createAndOpenTask(title)
    end
end

function M.createAndOpenTask(title)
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

-- TASK(): aaaaaaaaaaaaaaaaaa
function M.createTaskFromComment()
    local curr_line = vim.api.nvim_get_current_line()
    local huid_pattern = "%w+%(%): (%w+)"
    local match = string.match(curr_line, huid_pattern)
    if not match then
        vim.notify("No task match found on line", vim.log.levels.WARN)
        return
    end

    if isTasksDirPresent() then
        createAndOpenTask(match)
    end
end

return M
