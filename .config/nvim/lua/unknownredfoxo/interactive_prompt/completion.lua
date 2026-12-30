local M = {}

--- Retrieve the display label from candidate's table
--- @param candidate table The candidate
--- @return string
function M.get_display(candidate)
    return type(candidate) == "table" and candidate.display or candidate
end

--- Retrieve the value from candidate's table
--- @param candidate string|table The candidate
--- @return string
function M.get_value(candidate)
    return type(candidate) == "table" and candidate.value or candidate
end

--- Filters candidates matching the query string
--- @param query string User input string
--- @param candidates string[] List of available items
--- @param use_display boolean Use display value for filtering rather than the value itself
--- @return string[]|nil # List of matching candidates
function M.filter(input, candidates, use_display)
    if not input or input == "" then
        return candidates
    end

    use_display = use_display or false
    local prefix_matches = {}
    local substring_matches = {}
    local lower_input = input:lower()

    for _, candidate in ipairs(candidates) do
        local value = (use_display == false and M.get_value(candidate)) or M.get_display(candidate)
        local lower_val = value:lower()
        if lower_val:sub(1, #input) == lower_input then
            table.insert(prefix_matches, candidate)
        elseif lower_val:find(lower_input, 1, true) then
            table.insert(substring_matches, candidate)
        end
    end

    -- Combines prefix matches followed by substring matches
    local result = {}
    for _, match in ipairs(prefix_matches) do table.insert(result, match) end
    for _, match in ipairs(substring_matches) do table.insert(result, match) end

    return result
end

--- Calculates the longest common prefix across a list of strings
--- @param candidates string[] Found list of candidates
--- @param input string[] User input
--- @return string
function M.common_prefix(candidates, input, use_display)
    use_display = use_display or false
    if #candidates == 0 then return "" end
    if #candidates == 1 then return (use_display == false and M.get_value(candidates[1])) or M.get_display(candidates[1]) end

    local prefix_candidates = {}

    -- Filter by input first, if given
    if input and #input > 0 then
        local lower_input = input:lower()
        for _, match in ipairs(candidates) do
            local val = (use_display == false and M.get_value(match)) or M.get_display(match)
            if val:lower():sub(1, #input) == lower_input then
                table.insert(prefix_candidates, val)
            end
        end
    else
        prefix_candidates = candidates
    end

    -- If neither candidate nor prefix gave any candidates, return nothing
    if #prefix_candidates == 0 then
        return ""
    end

    -- Otherwirse, return the common prefix amongst all candidates
    local prefix = M.get_value(prefix_candidates[1])
    for i = 2, #prefix_candidates do
        local str = (use_display == false and M.get_value(prefix_candidates[i])) or M.get_display(prefix_candidates[i])
        local j = 1
        while j <= #prefix and j <= #str and prefix:sub(j, j):lower() == str:sub(j, j):lower() do
            j = j + 1
        end
        prefix = prefix:sub(1, j - 1)
        if prefix == "" then break end
    end

    return prefix
end

return M
