return {
  dir = vim.fn.stdpath("config") .. "/lua/conductor",
  name = "conductor.nvim",
  dependencies = { "coder/claudecode.nvim" },
  config = function()
    require("conductor").setup({
      interval = 5000,
    })
  end,
  cmd = { "ConductorStart", "ConductorStop", "ConductorToggle" },
  keys = {
    { "<leader>p", nil, desc = "PR/Conductor" },
    { "<leader>pc", "<cmd>ConductorToggle<cr>", desc = "Toggle Conductor" },
    { "<leader>ps", "<cmd>ConductorStart<cr>", desc = "Start Conductor" },
    { "<leader>px", "<cmd>ConductorStop<cr>", desc = "Stop Conductor" },
  },
}
