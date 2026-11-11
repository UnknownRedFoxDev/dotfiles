local M = {}

--- Converts an absolute path to ~ notation if it's under the home directory
--- @param path string The absolute path
--- @return string The path with ~ prefix if under home, otherwise the original path
local function to_tilde_path(path)
    local home = vim.env.HOME or vim.fn.expand("~")
    if path:sub(1, #home) == home then
        local relative = path:sub(#home + 1)
        if relative == "" then
            return "~"
        end
        return "~" .. relative
    end
    return path
end

local function to_full_path(path)
    if path:sub(-2, -1) == "//" then return "/" end
    local is_tilde_path = path:sub(1, 2) == "~/"

    if is_tilde_path then
        local home = vim.env.HOME or vim.fn.expand("~")
        return home .. path:sub(2)
    end
end

--- Resolves files and directories dynamically based on the current input path
--- @param input string User prompt input
--- @return table # Array of relative paths/filenames
function M.get_candidates(input)
    input = input or ""

    local full_input = to_full_path(input)
    if full_input == "" then
        full_input = input
    end
    local expanded_input = vim.fn.expand(full_input)

    local search_dir = "."
    local input_prefix = ""

     -- Go my hardcoded value
     if input:sub(1, 1) == "/" then
         search_dir = input:match("^(.*/)") or "/"
         input_prefix = search_dir
     elseif expanded_input:find("/") then
        local tmp_expanded = vim.fn.fnamemodify(expanded_input, ":h")
        search_dir = (expanded_input:sub(-1) ~= "/" and tmp_expanded .. "/") or tmp_expanded
        local last_slash = full_input:match("^(.*/)")
        if last_slash then
            input_prefix = last_slash
        else
            local parent = full_input:match("^(.*/)([^/]+)$")
            input_prefix = parent or ""
        end
    end

    local handle = vim.uv.fs_scandir(search_dir)
    if not handle then return {} end

    local directories = {}
    local files = {}
    while true do
        local name, type_ = vim.uv.fs_scandir_next(handle)
        if not name then break end

        local display_name = name
        local item_path = input_prefix .. name
        if input:sub(1, 1) ~= "/" then
            item_path = to_tilde_path(item_path)
        end

        local is_dir = type_ == "directory"
        if not is_dir then
            local full_path = search_dir:sub(-1) == "/" and (search_dir .. name) or (search_dir .. "/" .. name)
            local ok, stat = pcall(vim.uv.fs_stat, full_path)
            if ok and stat and stat.type == "directory" then
                is_dir = true
            end
        end

        if is_dir then
            display_name = display_name .. "/"
            item_path = item_path .. "/"
        end

        table.insert(is_dir and directories or files, {
            display = display_name,
            value = item_path,
        })
    end

    -- Directories followed by files
    local entries = {}
    for _, entry in ipairs(directories) do table.insert(entries, entry) end
    for _, entry in ipairs(files) do table.insert(entries, entry) end

    return entries
end

return M
