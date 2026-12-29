return {
    "catppuccin/nvim",
    lazy = false,
    config = function()
        require('catppuccin').setup({
            flavour = "mocha",
            color_overrides = {
                all = {
                    base = "#070707"
                }
            },
            no_bold = false,
            no_italic = false,
            default_integrations = true,
            transparent_background = true,
            --styles = {
                --types = { "bold" },
                --functions = { "bold" },
            --},
        })
        vim.cmd("colorscheme catppuccin-mocha")
    end,
}
