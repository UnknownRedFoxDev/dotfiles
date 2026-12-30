local M = {}

function M.displayScratch()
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

function M.switchSplitToMain()
    local current_win = vim.api.nvim_get_current_win()
    for _, win in ipairs(vim.api.nvim_list_wins()) do
        if win ~= current_win then
            vim.api.nvim_win_close(win, true)
        end
    end
end

function M.renameBuffer()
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

return M
