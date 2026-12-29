return {
    "zbirenbaum/copilot.lua",
    opts = {
        suggestion = {
            enabled = true,
            auto_trigger = true,
            keymap = {
                accept = "<C-z>",
            },
        },
        panel = { enabled = false }
    },
    event = { "InsertEnter" },
    cmd = { "Copilot" },
}
