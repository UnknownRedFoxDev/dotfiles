return {
    {
        "EdenEast/nightfox.nvim",
        lazy = false,
        priority = 1000,
        config = function()
            vim.api.nvim_create_autocmd("ColorScheme", {
                pattern = "duskfox",
                callback = function()
                    local plain = {
                        -- functions: user (blue) and builtin (red)
                        "Function",
                        "@function",
                        "@function.call",
                        "@function.builtin",
                        "@function.macro",
                        "@method",
                        "@constructor",

                        -- numbers, booleans, constants
                        "Number",
                        "Float",
                        --"Boolean",
                        --"Constant",
                        --"@number",
                        --"@float",
                        --"@boolean",
                        --"@constant",
                        --"@constant.builtin",

                        -- variables, parameters, arguments (the cyan)
                        "Identifier",
                        "@parameter",
                        "@variable",
                        "@variable.builtin",
                        "@variable.parameter",
                        "@variable.parameter.builtin",
                        "@variable.member",
                        "@property",

                        -- operators, punctuation, misc
                        "Operator",
                        "Delimiter",
                        -- "Special",
                        -- "SpecialChar",
                        "Underlined",
                        "Label",
                        "Debug",
                        "@operator",
                        "@punctuation.bracket",
                        "@punctuation.delimiter",
                        "@punctuation.special",
                        "@label",

                        -- preprocessor / macros (the pink) and #include lines
                        "PreProc",
                        "Include",
                        "Define",
                        "Macro",
                        "PreCondit",
                        "@preproc",
                        "@include",
                        "@macro",
                        "@constant.macro",
                        "@attribute",
                        "@keyword.directive",
                        "@lsp.type.type",
                        "@lsp.type.class",
                        "@lsp.type.enum",
                        "@lsp.type.enumMember",
                        "cErrInParen",
                        -- the <string.h> part of includes (legacy regex syntax group)
                        -- "cString",
                    }
                    for _, group in ipairs(plain) do
                        vim.api.nvim_set_hl(0, group, { link = "Normal" })
                    end

                    -- uniform strings: escape sequences, format specifiers (%s, %d), special strings
                    for _, group in ipairs({ "@string.escape", "@string.special", "@string.special.symbol", "@format", "SpecialChar"}) do
                        vim.api.nvim_set_hl(0, group, { link = "String" })
                    end

                    -- unify types
                    for _, group in ipairs({ "Structure", "@type", "@type.builtin", "@type.definition" }) do
                        vim.api.nvim_set_hl(0, group, { link = "Type" })
                    end

                    -- typedef/struct/static/const are keywords
                    -- for _, group in ipairs({ "Typedef", "StorageClass", "@type.qualifier", "cTypedef", "cStructure", "@lsp.type.type", "@lsp.type.class", "@lsp.type.enum", }) do
                    for _, group in ipairs({ "Typedef", "StorageClass", "@type.qualifier", "cTypedef", "cStructure" }) do
                        vim.api.nvim_set_hl(0, group, { link = "Keyword" })
                    end
                end,
            })

            vim.cmd("colorscheme duskfox")
            -- vim.cmd([[colorscheme duskfox]])
        end,
    }
}
