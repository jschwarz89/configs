local M = {}

M.state = {
  bufnr = nil,
  winnr = nil,
  show_resolved = false,
  show_help = false,
  thread_line_map = {},
  inline_ns = vim.api.nvim_create_namespace("conductor_inline"),
  inline_extmarks = {},
}

local function relative_time(iso_str)
  local year, month, day, hour, min, sec = iso_str:match("(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)")
  if not year then
    return iso_str
  end

  local ts = os.time({
    year = tonumber(year),
    month = tonumber(month),
    day = tonumber(day),
    hour = tonumber(hour),
    min = tonumber(min),
    sec = tonumber(sec),
  })

  local now = os.time(os.date("!*t"))
  local diff = now - ts

  if diff < 60 then
    return "just now"
  elseif diff < 3600 then
    local m = math.floor(diff / 60)
    return m .. "m ago"
  elseif diff < 86400 then
    local h = math.floor(diff / 3600)
    return h .. "h ago"
  else
    local d = math.floor(diff / 86400)
    return d .. "d ago"
  end
end

function M.render_lines(threads, pr_number, pr_title, paused)
  local lines = {}
  local line_map = {}

  local unresolved_count = 0
  local filtered_threads = {}
  for _, t in ipairs(threads) do
    if M.state.show_resolved or not t.is_resolved then
      table.insert(filtered_threads, t)
    end
    if not t.is_resolved then
      unresolved_count = unresolved_count + 1
    end
  end

  table.insert(lines, string.format("Conductor: PR #%d — %d unresolved comments", pr_number, unresolved_count))
  local status = paused and "paused" or "active (5s)"
  table.insert(lines, string.format("Polling: %s | [?] help | [q] quit", status))

  if M.state.show_help then
    table.insert(lines, "")
    table.insert(lines, "Keybinds:")
    table.insert(lines, "  <CR>  Jump to file and show inline comment")
    table.insert(lines, "  r     Toggle showing resolved comments")
    table.insert(lines, "  s     Send comment under cursor to Claude")
    table.insert(lines, "  S     Send all visible comments to Claude")
    table.insert(lines, "  p     Pause/resume polling")
    table.insert(lines, "  q     Close Conductor")
    table.insert(lines, "  ?     Toggle this help")
  end

  table.insert(lines, string.rep("─", 50))

  if #filtered_threads == 0 then
    table.insert(lines, "")
    table.insert(lines, "  No comments to display.")
    return lines, line_map
  end

  for _, thread in ipairs(filtered_threads) do
    table.insert(lines, "")
    local first_comment = thread.comments[1]
    local resolved_marker = thread.is_resolved and " [resolved]" or ""
    local header = string.format(
      "▸ %s:%s  @%s  %s%s",
      thread.path or "unknown",
      thread.line or "?",
      first_comment and first_comment.author or "unknown",
      first_comment and relative_time(first_comment.created_at) or "",
      resolved_marker
    )
    table.insert(lines, header)
    line_map[#lines] = { thread = thread, comment = first_comment }

    if first_comment then
      local body_lines = vim.split(first_comment.body, "\n")
      for i, bl in ipairs(body_lines) do
        if i > 3 then
          table.insert(lines, '  ...')
          break
        end
        table.insert(lines, "  " .. bl)
      end
    end

    for i = 2, #thread.comments do
      local reply = thread.comments[i]
      local reply_header = string.format(
        "  └─ @%s: %s",
        reply.author,
        relative_time(reply.created_at)
      )
      table.insert(lines, reply_header)
      local reply_lines = vim.split(reply.body, "\n")
      for j, rl in ipairs(reply_lines) do
        if j > 2 then
          table.insert(lines, "     ...")
          break
        end
        table.insert(lines, "     " .. rl)
      end
      line_map[#lines] = { thread = thread, comment = reply }
    end
  end

  return lines, line_map
end

function M.open()
  if M.state.bufnr and vim.api.nvim_buf_is_valid(M.state.bufnr) then
    if not M.state.winnr or not vim.api.nvim_win_is_valid(M.state.winnr) then
      vim.cmd("vsplit")
      M.state.winnr = vim.api.nvim_get_current_win()
      vim.api.nvim_win_set_buf(M.state.winnr, M.state.bufnr)
      vim.api.nvim_win_set_width(M.state.winnr, 60)
      vim.cmd("wincmd p")
    end
    return M.state.bufnr
  end

  local buf = vim.api.nvim_create_buf(false, true)
  M.state.bufnr = buf

  vim.api.nvim_set_option_value("buftype", "nofile", { buf = buf })
  vim.api.nvim_set_option_value("bufhidden", "hide", { buf = buf })
  vim.api.nvim_set_option_value("swapfile", false, { buf = buf })
  vim.api.nvim_set_option_value("filetype", "conductor", { buf = buf })
  vim.api.nvim_buf_set_name(buf, "Conductor")

  -- Highlight group for inline virtual text
  vim.api.nvim_set_hl(0, "ConductorInline", { link = "DiagnosticInfo", default = true })

  vim.cmd("vsplit")
  M.state.winnr = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(M.state.winnr, buf)
  vim.api.nvim_win_set_width(M.state.winnr, 60)

  vim.cmd("wincmd p")

  return buf
end

function M.update(threads, pr_number, pr_title, paused)
  if not M.state.bufnr or not vim.api.nvim_buf_is_valid(M.state.bufnr) then
    return
  end

  local lines, line_map = M.render_lines(threads, pr_number, pr_title, paused)
  M.state.thread_line_map = line_map

  vim.api.nvim_set_option_value("modifiable", true, { buf = M.state.bufnr })
  vim.api.nvim_buf_set_lines(M.state.bufnr, 0, -1, false, lines)
  vim.api.nvim_set_option_value("modifiable", false, { buf = M.state.bufnr })
end

function M.get_item_at_cursor()
  if not M.state.bufnr or not vim.api.nvim_buf_is_valid(M.state.bufnr) then
    return nil
  end
  local cursor = vim.api.nvim_win_get_cursor(0)
  local line = cursor[1]

  for l = line, 1, -1 do
    if M.state.thread_line_map[l] then
      return M.state.thread_line_map[l]
    end
  end
  return nil
end

function M.get_visible_threads(threads)
  local result = {}
  for _, t in ipairs(threads) do
    if M.state.show_resolved or not t.is_resolved then
      table.insert(result, t)
    end
  end
  return result
end

function M.jump_to_comment(item)
  local thread = item.thread
  if not thread.path then
    vim.notify("No file location for this comment", vim.log.levels.WARN)
    return
  end

  M.clear_inline()

  local target_win = nil
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local buf = vim.api.nvim_win_get_buf(win)
    if buf ~= M.state.bufnr then
      target_win = win
      break
    end
  end

  if not target_win then
    return
  end

  vim.api.nvim_set_current_win(target_win)

  local filepath = thread.path
  if not filepath:match("^/") then
    local git_root = vim.fn.systemlist("git rev-parse --show-toplevel")[1]
    if git_root and git_root ~= "" then
      filepath = git_root .. "/" .. filepath
    end
  end

  vim.cmd("edit " .. vim.fn.fnameescape(filepath))

  local target_line = tonumber(thread.line) or 1
  pcall(vim.api.nvim_win_set_cursor, target_win, { target_line, 0 })

  local target_buf = vim.api.nvim_win_get_buf(target_win)
  local virt_lines = {}
  for _, comment in ipairs(thread.comments) do
    table.insert(virt_lines, { { string.format("  @%s: %s", comment.author, comment.body:gsub("\n", " ")), "ConductorInline" } })
  end

  local extmark_id = vim.api.nvim_buf_set_extmark(target_buf, M.state.inline_ns, target_line - 1, 0, {
    virt_lines = virt_lines,
    virt_lines_above = false,
  })

  table.insert(M.state.inline_extmarks, { bufnr = target_buf, id = extmark_id })

  -- Clear when cursor moves to a different line or leaves the buffer
  local placed_line = target_line
  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = target_buf,
    callback = function(ev)
      local cur_line = vim.api.nvim_win_get_cursor(0)[1]
      if cur_line ~= placed_line then
        M.clear_inline()
        vim.api.nvim_del_autocmd(ev.id)
      end
    end,
  })
  vim.api.nvim_create_autocmd("BufLeave", {
    buffer = target_buf,
    once = true,
    callback = function()
      M.clear_inline()
    end,
  })
end

function M.clear_inline()
  for _, mark in ipairs(M.state.inline_extmarks) do
    if vim.api.nvim_buf_is_valid(mark.bufnr) then
      vim.api.nvim_buf_del_extmark(mark.bufnr, M.state.inline_ns, mark.id)
    end
  end
  M.state.inline_extmarks = {}
end

function M.close()
  M.clear_inline()
  if M.state.winnr and vim.api.nvim_win_is_valid(M.state.winnr) then
    vim.api.nvim_win_close(M.state.winnr, true)
  end
  if M.state.bufnr and vim.api.nvim_buf_is_valid(M.state.bufnr) then
    vim.api.nvim_buf_delete(M.state.bufnr, { force = true })
  end
  M.state.winnr = nil
  M.state.bufnr = nil
  M.state.thread_line_map = {}
end

return M
