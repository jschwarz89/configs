return {
    "olimorris/codecompanion.nvim",
    dependencies = {
        "nvim-lua/plenary.nvim",
        "nvim-treesitter/nvim-treesitter",
        "ravitemer/codecompanion-history.nvim", -- Save and load conversation history
        --{
            --"ravitemer/mcphub.nvim", -- Manage MCP servers
            --cmd = "MCPHub",
            ----build = "npm install -g mcp-hub@latest",
            --config = true,
        --},
    },
    opts = {
        log_level = "TRACE",

        show_result_in_chat = true,  -- Show mcp tool results in chat
        make_vars = true,            -- Convert resources to #variables
        make_slash_commands = true,  -- Add prompts as /slash commands

        display = {
            chat = {
                window = {
                    width = 0.9,  -- Width of the chat window
                    height = 0.9, -- Height of the chat window
                    border = "rounded", -- Border style for the chat window
                    layout = "float", -- Layout of the chat window
                },
            },
        },

        strategies = {
            chat = {
                tools = {
                    opts = {
                        auto_submit_success = true,
                        auto_submit_errors = true,
                    }
                }
            }
        },

        extensions = {
            history = {
                enabled = true,
                opts = {
                    keymap = "gh",
                    auto_generate_title = true,
                    continue_last_chat = false,
                    delete_on_clearing_chat = false,
                    enable_logging = false,
                    dir_to_save = vim.fn.stdpath("data") .. "/codecompanion-history",
                },
            },
            --mcphub = {
                --callback = "mcphub.extensions.codecompanion",
                --opts = {
                    --make_vars = true,
                    --make_slash_commands = true,
                    --show_result_in_chat = true,
                --},
            --},
        },
        adapters = {
            copilot = function()
                return require("codecompanion.adapters").extend("copilot", {
                    schema = {
                        model = {
                            --default = "gemini-2.5-pro",
                            default = "claude-3.7-sonnet",
                        },
                    },
                })
            end,
        },
    },
}
