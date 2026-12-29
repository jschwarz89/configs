local M = {}

local poller = require("conductor.poller")
local buffer = require("conductor.buffer")
local sender = require("conductor.sender")
local gh = require("conductor.gh")

M.config = {
  interval = 5000,
}

local function setup_keymaps(bufnr)
  local opts = { buffer = bufnr, nowait = true, silent = true }

  vim.keymap.set("n", "<CR>", function()
    local item = buffer.get_item_at_cursor()
    if item then
      buffer.jump_to_comment(item)
    end
  end, vim.tbl_extend("force", opts, { desc = "Jump to comment location" }))

  vim.keymap.set("n", "r", function()
    buffer.state.show_resolved = not buffer.state.show_resolved
    local label = buffer.state.show_resolved and "showing" or "hiding"
    vim.notify("Conductor: " .. label .. " resolved comments")
    buffer.update(poller.state.threads, poller.state.pr_number, poller.state.pr_title, poller.state.paused)
  end, vim.tbl_extend("force", opts, { desc = "Toggle resolved comments" }))

  vim.keymap.set("n", "s", function()
    local item = buffer.get_item_at_cursor()
    if item then
      sender.send_thread(item.thread, poller.state.pr_number)
    else
      vim.notify("No comment under cursor", vim.log.levels.WARN)
    end
  end, vim.tbl_extend("force", opts, { desc = "Send comment to Claude" }))

  vim.keymap.set("n", "S", function()
    local visible = buffer.get_visible_threads(poller.state.threads)
    sender.send_threads(visible, poller.state.pr_number)
  end, vim.tbl_extend("force", opts, { desc = "Send all comments to Claude" }))

  vim.keymap.set("n", "p", function()
    local paused = poller.toggle_pause()
    local label = paused and "paused" or "resumed"
    vim.notify("Conductor: polling " .. label)
    buffer.update(poller.state.threads, poller.state.pr_number, poller.state.pr_title, paused)
  end, vim.tbl_extend("force", opts, { desc = "Pause/resume polling" }))

  vim.keymap.set("n", "q", function()
    M.stop()
  end, vim.tbl_extend("force", opts, { desc = "Close Conductor" }))

  vim.keymap.set("n", "?", function()
    buffer.state.show_help = not buffer.state.show_help
    buffer.update(poller.state.threads, poller.state.pr_number, poller.state.pr_title, poller.state.paused)
  end, vim.tbl_extend("force", opts, { desc = "Toggle help" }))
end

function M.start()
  if poller.is_active() then
    vim.notify("Conductor is already running", vim.log.levels.WARN)
    return
  end

  vim.notify("Conductor: detecting PR...")

  gh.detect_pr(function(err, pr_number, pr_title)
    if err then
      vim.notify("Conductor: " .. err, vim.log.levels.ERROR)
      return
    end

    vim.notify(string.format("Conductor: found PR #%d — %s", pr_number, pr_title))

    local bufnr = buffer.open()
    setup_keymaps(bufnr)

    buffer.update({}, pr_number, pr_title, false)

    poller.start(pr_number, pr_title, {
      interval = M.config.interval,
      on_update = function(threads, new_ids)
        buffer.update(threads, pr_number, pr_title, poller.state.paused)
        if #new_ids > 0 then
          vim.notify(string.format("Conductor: %d new comment(s) on PR #%d", #new_ids, pr_number))
        end
      end,
      on_error = function(poll_err)
        vim.notify("Conductor poll error: " .. poll_err, vim.log.levels.ERROR)
      end,
    })
  end)
end

function M.stop()
  poller.stop()
  buffer.close()
  vim.notify("Conductor: stopped")
end

function M.toggle()
  if poller.is_active() then
    M.stop()
  else
    M.start()
  end
end

function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})

  vim.api.nvim_create_user_command("ConductorStart", function()
    M.start()
  end, { desc = "Start Conductor PR comment polling" })

  vim.api.nvim_create_user_command("ConductorStop", function()
    M.stop()
  end, { desc = "Stop Conductor" })

  vim.api.nvim_create_user_command("ConductorToggle", function()
    M.toggle()
  end, { desc = "Toggle Conductor" })
end

return M
