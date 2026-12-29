return {
    "nvim-tree/nvim-tree.lua",
    keys = {
        {
            "<leader>f",
            function()
                vim.api.nvim_cmd({ cmd = "NvimTreeToggle" }, {})
            end,
            desc = "File Explorer",
        }
    },
    dependencies = {
        "nvim-tree/nvim-web-devicons",
        opts = {
            color_icons = true,
            default = true,
            strict = true, -- without this icons are not appearing
        },
    },
    opts = {
        filters = {
            dotfiles = false,
            custom = {
                ".git",
                "node_modules",
                ".cache",
            },
            git_ignored = false,
        },
        disable_netrw = true,
        hijack_netrw = true,
        actions = {
            open_file = {
                quit_on_open = false,
                resize_window = true,
            },
        },
        tab = {
            sync = {
                open = false,
            },
        },
        hijack_cursor = true,
        sync_root_with_cwd = true,
        update_focused_file = {
            enable = true,
            update_root = false,
            ignore_list = {},
        },
        diagnostics = {
            enable = false,
            icons = {
                hint = "",
                info = "",
                warning = "",
                error = "",
            },
        },
        view = {
            width = 30,
            side = "left",
            number = false,
            relativenumber = false,
            signcolumn = "yes",
        },
        git = {
            enable = true,
            timeout = 500,
        },
        renderer = {
            indent_markers = {
                enable = true,
            },
            icons = {
                glyphs = {
                    default = "",
                    symlink = "",
                    git = {
                        deleted = "",
                        ignored = "◌",
                        renamed = "➜",
                        staged = "✓",
                        unmerged = "",
                        unstaged = "✗",
                        untracked = "★",
                    },
                    folder = {
                        default = "",
                        empty = "",
                        empty_open = "",
                        open = "",
                        symlink = "",
                        symlink_open = "",
                    },
                },
            },
            root_folder_label = false,
        },
    },
    cmd = { "NvimTreeToggle", "NvimTreeFocus" },
}
