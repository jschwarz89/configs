local gh = require("conductor.gh")

local M = {}

M.state = {
  timer = nil,
  pr_number = nil,
  pr_title = nil,
  interval = 5000,
  seen_comment_ids = {},
  threads = {},
  paused = false,
  on_update = function() end,
  on_error = function() end,
}

local function collect_comment_ids(threads)
  local ids = {}
  for _, thread in ipairs(threads) do
    for _, comment in ipairs(thread.comments) do
      ids[comment.id] = true
    end
  end
  return ids
end

function M.poll_once()
  if M.state.paused or not M.state.pr_number then
    return
  end

  gh.fetch_review_threads(M.state.pr_number, function(err, threads)
    if err then
      M.state.on_error(err)
      return
    end
    if not threads then
      return
    end

    local current_ids = collect_comment_ids(threads)

    local new_ids = {}
    for id, _ in pairs(current_ids) do
      if not M.state.seen_comment_ids[id] then
        table.insert(new_ids, id)
      end
    end

    M.state.threads = threads
    M.state.seen_comment_ids = current_ids
    M.state.on_update(threads, new_ids)
  end)
end

function M.start(pr_number, pr_title, opts)
  M.stop()

  M.state.pr_number = pr_number
  M.state.pr_title = pr_title
  M.state.interval = opts.interval or 5000
  M.state.on_update = opts.on_update or function() end
  M.state.on_error = opts.on_error or function() end
  M.state.seen_comment_ids = {}
  M.state.threads = {}
  M.state.paused = false

  M.poll_once()

  local timer = vim.uv.new_timer()
  M.state.timer = timer
  timer:start(M.state.interval, M.state.interval, vim.schedule_wrap(function()
    M.poll_once()
  end))
end

function M.stop()
  if M.state.timer then
    M.state.timer:stop()
    M.state.timer:close()
    M.state.timer = nil
  end
  M.state.pr_number = nil
  M.state.pr_title = nil
  M.state.paused = false
  M.state.seen_comment_ids = {}
  M.state.threads = {}
end

function M.toggle_pause()
  M.state.paused = not M.state.paused
  return M.state.paused
end

function M.is_active()
  return M.state.timer ~= nil
end

return M
