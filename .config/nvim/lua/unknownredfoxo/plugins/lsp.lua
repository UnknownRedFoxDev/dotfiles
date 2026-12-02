return {
    {
        'folke/lazydev.nvim',
        ft = 'lua',
        opts = {
            library = {
                { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
            },
        },
    },
    {
        "saghen/blink.cmp",
        event = "VimEnter",
        version = "1.*",
        dependencies = {
            {
                "L3MON4D3/LuaSnip",
                version = "2.*",
                build = (function()
                    if vim.fn.has "win32" == 1 or vim.fn.executable "make" == 0 then return end
                    return "make install_jsregexp"
                end)(),
            },
        },
        opts = {
            keymap = {
                preset = "super-tab",
                -- Override specific keys to disable snippet jumping
                ["<Tab>"] = { "select_and_accept", "fallback" },
                ["<S-Tab>"] = { "select_prev", "fallback" },
            },
            appearance = { nerd_font_variant = "mono" },
            sources = {
                default = { "lsp", "path", "snippets", "lazydev" },
                providers = {
                    lazydev = { module = "lazydev.integrations.blink", score_offset = 100 },
                },
            },
            snippets = { preset = "luasnip" },
            signature = { enabled = true },
        },
    },
    -- { -- optional cmp completion source for require statements and module annotations
    --     "hrsh7th/nvim-cmp",
    --     opts = function(_, opts)
    --         opts.sources = opts.sources or {}
    --         table.insert(opts.sources, {
    --             name = "lazydev",
    --             group_index = 0, -- set group index to 0 to skip loading LuaLS completions
    --         })
    --     end,
    -- },
    {
        'neovim/nvim-lspconfig',
        dependencies = {
            {
                'mason-org/mason.nvim',
                opts = {
                    ui = {
                        icons = {
                            package_installed = "✓",
                            package_pending = "➜",
                            package_uninstalled = "✗"
                        }
                    }
                }
            },
            { 'mason-org/mason-lspconfig.nvim' },
            { 'WhoIsSethDaniel/mason-tool-installer.nvim' },
            -- { 'j-hui/fidget.nvim', },
            { 'saghen/blink.cmp' },
        },
        config = function()
            vim.diagnostic.config({
                virtual_text = false,
                signs = false,
                underline = false,
                update_in_insert = false,
                severity_sort = false,
            })

            vim.lsp.handlers["textDocument/publishDiagnostics"] = function() end

            local servers = {
                lua_ls = {
                    settings = {
                        Lua = {
                            completion = { callSnippet = 'Replace' },
                            diagnostics = { enable = false },
                        }
                    }
                },
                clangd = {
                    cmd = {
                        "clangd",
                        "--background-index",
                        "--header-insertion=never",
                        "--clang-tidy=false",
                    }
                }
            }
            -- Ensure tools are installed
            local ensure_installed = vim.tbl_keys(servers)
            vim.list_extend(ensure_installed, { 'stylua' })
            require('mason-tool-installer').setup({
                ensure_installed = ensure_installed
            })

            -- Setup servers
            require('mason-lspconfig').setup({
                ensure_installed = {},
                automatic_installation = false,
            })

            vim.api.nvim_create_autocmd("LspAttach", {
                callback = function(args)
                    local client = vim.lsp.get_client_by_id(args.data.client_id)
                    if client and client.name == "clangd" then
                        local st = client.server_capabilities.semanticTokensProvider
                        if st and st.legend then
                            for i, t in ipairs(st.legend.tokenTypes) do
                                if t == "macro" then
                                    st.legend.tokenTypes[i] = "_ignored_macro"
                                end
                            end
                        end
                        vim.lsp.semantic_tokens.enable(false)
                        vim.lsp.semantic_tokens.enable(true)
                        -- vim.lsp.semantic_tokens.stop(client.id, args.buf)
                        -- vim.lsp.semantic_tokens.start(args.buf, client.id)
                    end
                end,
            })
        end,
    },
}

