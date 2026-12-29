local M = {}

function M.format_thread(thread)
  local lines = {}
  table.insert(lines, string.format("## %s:%s", thread.path or "unknown", thread.line or "?"))
  table.insert(lines, "")

  for i, comment in ipairs(thread.comments) do
    if i == 1 then
      table.insert(lines, string.format("**@%s** (review comment):", comment.author))
    else
      table.insert(lines, string.format("**@%s** (reply):", comment.author))
    end
    table.insert(lines, "")
    table.insert(lines, comment.body)
    table.insert(lines, "")
  end

  return table.concat(lines, "\n")
end

function M.format_batch(threads, pr_number)
  local lines = {}
  table.insert(lines, string.format("# PR #%d — Review Comments", pr_number))
  table.insert(lines, "")
  table.insert(lines, "The following PR review comments need attention:")
  table.insert(lines, "")

  for _, thread in ipairs(threads) do
    table.insert(lines, M.format_thread(thread))
    table.insert(lines, "---")
    table.insert(lines, "")
  end

  return table.concat(lines, "\n")
end

function M.send_to_claude(content, callback)
  callback = callback or function() end

  local tmpfile = os.tmpname() .. ".md"
  local f = io.open(tmpfile, "w")
  if not f then
    callback("Failed to create temp file")
    return
  end
  f:write(content)
  f:close()

  local ok, claudecode = pcall(require, "claudecode")
  if not ok then
    callback("claudecode.nvim not available")
    return
  end

  local success, err = claudecode.send_at_mention(tmpfile, nil, nil, "conductor")
  if success then
    vim.notify("Sent to Claude Code", vim.log.levels.INFO)
    callback(nil)
  else
    vim.notify("Claude Code: " .. (err or "failed to send"), vim.log.levels.WARN)
    callback(err or "Failed to send to Claude Code")
  end
end

function M.send_thread(thread, pr_number)
  local content = M.format_batch({ thread }, pr_number)
  M.send_to_claude(content)
end

function M.send_threads(threads, pr_number)
  if #threads == 0 then
    vim.notify("No comments to send", vim.log.levels.WARN)
    return
  end
  local content = M.format_batch(threads, pr_number)
  M.send_to_claude(content)
end

return M
