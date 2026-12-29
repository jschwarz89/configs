return {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
        "hrsh7th/nvim-cmp",
        "hrsh7th/cmp-buffer",
        "hrsh7th/cmp-path",
        "hrsh7th/cmp-nvim-lsp",
        "onsails/lspkind.nvim",
        "L3MON4D3/LuaSnip",
    },
    config = function()
        -- Setup nvim-cmp (autocompletion engine)
        local cmp = require'cmp'

        local lspkind_status_ok, lspkind = pcall(require, "lspkind")

        cmp.setup({
            snippet = {
                expand = function(args)
                    require('luasnip').lsp_expand(args.body)
                end,
            },
            formatting = {
                fields = { "kind", "abbr", "menu" },
                format = lspkind_status_ok and lspkind.cmp_format({
                    mode = 'symbol',       -- show only symbol annotations
                    maxwidth = 50,         --prevent the popup from showing more than provided characters (e.g 50 will not show more than 50 characters)
                    ellipsis_char = "...", -- when popup menu exceed maxwidth, the truncated part would show ellipsis_char instead (must define maxwidth first)
                    -- The function below will be called before any actual modifications from lspkind
                    -- so that you can provide more controls on popup customization. (See [#30](https://github.com/onsails/lspkind-nvim/pull/30))
                    before = function(_, vim_item) -- entry, vim_item
                        return vim_item
                    end,
                    symbol_map = { Copilot = "" },
                }) or nil,
            },
            window = {
                documentation = {
                    border = { "╭", "─", "╮", "│", "╯", "─", "╰", "│" },
                },
            },
            mapping = {
                ['<C-b>'] = cmp.mapping.scroll_docs(-4),
                ['<C-f>'] = cmp.mapping.scroll_docs(4),
                ['<C-Space>'] = cmp.mapping.complete(),
                ['<C-e>'] = cmp.mapping.close(),
                --['<CR>'] = cmp.mapping.confirm({ behavior = cmp.ConfirmBehavior.Insert, select = true }),  -- Accept currently selected item

                -- C-n and C-p for navigating completion suggestions
                ['<C-n>'] = cmp.mapping.select_next_item(),
                ['<C-p>'] = cmp.mapping.select_prev_item(),

                -- Accept currently selected item
                ['<CR>'] = cmp.mapping(function(fallback)
                    print("CR pressed, cmp.visible() = ", cmp.visible())
                    if cmp.visible() then
                        cmp.confirm({ select = true })
                    else
                        fallback()
                    end
                end, { "i", "s" }),
                -- Tab for completion or spaces
                ['<Tab>'] = function(fallback)
                    if cmp.visible() then
                        cmp.select_next_item()  -- Navigate suggestions
                    else
                        fallback()
                    end
                end,

                -- Shift-Tab for going backward in the suggestion list
                ['<S-Tab>'] = function(fallback)
                    if cmp.visible() then
                        cmp.select_prev_item()
                    else
                        fallback()
                    end
                end,
            },
            sources = cmp.config.sources({
                { name = 'copilot' },   -- Copilot completions
                { name = 'nvim_lsp' },  -- LSP completions
                { name = 'buffer' },    -- Buffer completions
                { name = 'path' },      -- Path completions
            })
        })

        -- LSP keybindings via LspAttach autocmd (replaces on_attach)
        vim.api.nvim_create_autocmd('LspAttach', {
            callback = function(args)
                local opts = { buffer = args.buf, silent = true }
                vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
                vim.keymap.set('n', 'K', vim.lsp.buf.hover, opts)
                vim.keymap.set('n', '<leader>rn', vim.lsp.buf.rename, opts)
                vim.keymap.set('n', '<leader>ca', vim.lsp.buf.code_action, opts)
            end,
        })

        -- Capabilities (for nvim-cmp)
        local capabilities = require('cmp_nvim_lsp').default_capabilities()

        -- LSP servers via vim.lsp.config (Neovim 0.11+)
        vim.lsp.config('ccls', {
            capabilities = capabilities,
            init_options = {
                index = {
                    threads = 0,
                    initialBlacklist = {"."},
                    initialWhitelist = {"hcl", "synapse", "specs", "specs_external", "hl-thunk"},
                },
                clang = {
                    excludeArgs = {"-frounding-math"},
                },
                cache = {
                    directory = "/tmp/ccls"
                },
                highlight = {
                    lsRanges = true,
                },
            },
        })

        vim.lsp.config('pyright', {
            capabilities = capabilities,
            settings = {
                python = {
                    analysis = {
                        autoSearchPaths = false,
                        useLibraryCodeForTypes = false,
                        diagnosticMode = "openFilesOnly",
                        typeCheckingMode = "basic",
                        autoImportCompletions = false,
                    }
                }
            },
        })

        vim.lsp.config('ts_ls', {
            capabilities = capabilities,
        })

        vim.cmd([[
            let g:go_def_mode = 'gopls'
            let g:go_info_mode = 'gopls'
            let g:go_echo_command_info = 0
        ]])

        vim.lsp.config('gopls', {
            capabilities = capabilities,
            settings = {
                gopls = {
                    expandWorkspaceToModule = false,
                    buildFlags = {"-tags="},
                    env = {
                        GOPROXY = "direct",
                    },
                    completionBudget = "100ms",
                },
            },
        })

        vim.lsp.enable({'ccls', 'pyright', 'ts_ls', 'gopls'})

        vim.keymap.set("n", "ge", function()
            local float_opts = {
                focusable = false,
                close_events = { "BufLeave", "CursorMoved", "InsertEnter", "FocusLost" },
                border = "rounded",
                source = "always",
                prefix = " ",
                format = function(diagnostic)
                    return diagnostic.message
                end,
            }
            local win = vim.diagnostic.open_float(nil, float_opts)
            if win and vim.api.nvim_win_is_valid(win) then
                vim.wo[win].wrap = true
            end
        end, { desc = "Show line-wrapped diagnostic" })

        vim.diagnostic.config({virtual_lines = { current_line = true }})
    end,
}
