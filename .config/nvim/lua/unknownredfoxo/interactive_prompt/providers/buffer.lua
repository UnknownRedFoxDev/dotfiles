local M = {}

--- Retrieves a list of valid, named open buffer names
--- @return table # Array of buffer paths/names
function M.get_candidates()
    local v = vim.api
    local current_buf = vim.api.nvim_get_current_buf()
    local raw_buffers = {}

    for _, buf in ipairs(v.nvim_list_bufs()) do
        if v.nvim_buf_is_valid(buf) and vim.bo[buf].buflisted and buf ~= current_buf then
            local full_path = v.nvim_buf_get_name(buf)
            if full_path ~= "" then
                -- Retrieve full_path and its parts into a list of strings ('/' seperated)
                table.insert(raw_buffers, {
                    full_path = full_path,
                    parts = vim.split(full_path, "/"),
                })
            end
        end
    end

    -- Group by basename
    local by_basename = {}
    for _, item in ipairs(raw_buffers) do
        -- Retrieve the basename (aka the literal last string in the list of string of parts)
        local basename = item.parts[#item.parts]

        item.basename = basename
        if not by_basename[basename] then
            by_basename[basename] = {}
        end
        table.insert(by_basename[basename], item)
    end

    -- Resolve display names: shortest unique suffix
    for _, group in pairs(by_basename) do
        if #group == 1 then
            group[1].display_name = group[1].basename
        else
            -- For each item of similar basename group
            for _, item in ipairs(group) do

                -- Take their parts
                local parts = item.parts
                local suffix_len = 1

                -- For each part
                while suffix_len <= #parts do

                    -- Take a combined chunk of the parts that grows as suffix_len increases
                    -- From basename -> to/basename -> path/to/basename -> full/path/to/basename -> \/full/path/to/basename
                    -- Because parts is: {" ", "full", "path", "to", "basename"}
                    local candidate = table.concat(parts, "/", #parts - suffix_len + 1)
                    local count = 0
                    for _, other in ipairs(group) do
                        if #other.parts >= suffix_len then
                            -- Take the other candidate combined parts
                            local other_cand = table.concat(other.parts, "/", #other.parts - suffix_len + 1)

                            -- And compare them
                            if other_cand == candidate then
                                count = count + 1
                            end
                        end
                    end
                    if count == 1 then break end
                    suffix_len = suffix_len + 1
                end

                -- Final concat of the minimal suffix for the current item of group of basename
                -- item.display_name = table.concat(parts, "/", #parts - suffix_len + 1)
                item.display_name = parts[#parts - suffix_len + 1] .. "<" .. parts[#parts] .. ">"
            end
        end
    end

    local candidates = {}
    for _, item in ipairs(raw_buffers) do
        table.insert(candidates, {
            display = item.display_name,
            value = item.full_path,
        })
    end

    return candidates
end

return M
