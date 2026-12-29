return {
    "coder/claudecode.nvim",
    dependencies = { "folke/snacks.nvim" },
    config = function()
        require("claudecode").setup()
        vim.keymap.set("t", "<Esc>", function()
            local ok, cc_term = pcall(require, "claudecode.terminal")
            if ok and cc_term.get_active_terminal_bufnr() == vim.api.nvim_get_current_buf() then
                return [[<C-\><C-n>]]
            end
            return "<Esc>"
        end, { expr = true, silent = true, noremap = true })
    end,
    cmd = {
        "ClaudeCode",
    },
    opts = {
        terminal = {
            split_side = "left", -- "left" or "right"
        },

        diff_opts = {
            keep_terminal_focus = true, -- If true, moves focus back to terminal after diff opens (including floating terminals)
        },
    },
    keys = {
        { "<leader>a", nil, desc = "AI/Claude Code" },
        { "<leader>ac", "<cmd>ClaudeCode<cr>", desc = "Toggle Claude" },
        { "<leader>af", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude" },
        { "<leader>ar", "<cmd>ClaudeCode --resume<cr>", desc = "Resume Claude" },
        { "<leader>aC", "<cmd>ClaudeCode --continue<cr>", desc = "Continue Claude" },
        { "<leader>am", "<cmd>ClaudeCodeSelectModel<cr>", desc = "Select Claude model" },
        { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add current buffer" },
        { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send to Claude" },
        {
            "<leader>as",
            "<cmd>ClaudeCodeTreeAdd<cr>",
            desc = "Add file",
            ft = { "NvimTree", "neo-tree", "oil", "minifiles", "netrw" },
        },
        -- Diff management
        { "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept diff" },
        { "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny diff" },
    },
}
