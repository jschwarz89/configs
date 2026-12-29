local M = {}

--- Run a gh command asynchronously and call callback with parsed JSON result
---@param args string[] gh CLI arguments
---@param callback fun(err: string|nil, result: any)
function M.run(args, callback)
  local stdout_chunks = {}
  local stderr_chunks = {}

  local cmd = vim.list_extend({ "gh" }, args)

  vim.fn.jobstart(cmd, {
    stdout_buffered = true,
    stderr_buffered = true,
    on_stdout = function(_, data)
      if data then
        vim.list_extend(stdout_chunks, data)
      end
    end,
    on_stderr = function(_, data)
      if data then
        vim.list_extend(stderr_chunks, data)
      end
    end,
    on_exit = function(_, exit_code)
      vim.schedule(function()
        if exit_code ~= 0 then
          local err = table.concat(stderr_chunks, "\n")
          callback(err ~= "" and err or "gh exited with code " .. exit_code, nil)
          return
        end
        local raw = table.concat(stdout_chunks, "\n")
        if raw == "" then
          callback(nil, nil)
          return
        end
        local ok, parsed = pcall(vim.json.decode, raw)
        if not ok then
          callback("Failed to parse JSON: " .. raw, nil)
          return
        end
        callback(nil, parsed)
      end)
    end,
  })
end

--- Detect the PR number for the current branch
---@param callback fun(err: string|nil, pr_number: number|nil, pr_title: string|nil)
function M.detect_pr(callback)
  M.run({ "pr", "view", "--json", "number,title" }, function(err, result)
    if err then
      callback("No PR found for current branch: " .. err, nil, nil)
      return
    end
    if result and result.number then
      callback(nil, result.number, result.title or "")
    else
      callback("No PR found for current branch", nil, nil)
    end
  end)
end

local cached_repo = nil

local REVIEW_THREADS_QUERY = [[
query($owner: String!, $name: String!, $prNumber: Int!) {
  repository(owner: $owner, name: $name) {
    pullRequest(number: $prNumber) {
      reviewThreads(first: 100) {
        nodes {
          id
          isResolved
          path
          line
          originalLine
          startLine
          originalStartLine
          comments(first: 50) {
            nodes {
              id
              body
              author { login }
              createdAt
              url
              line
              originalLine
            }
          }
        }
      }
    }
  }
}]]

--- Extract a non-nil number from a value that may be vim.NIL
---@param val any
---@return number|nil
local function num(val)
  if val == nil or val == vim.NIL then
    return nil
  end
  return tonumber(val)
end

--- Parse GraphQL thread nodes into normalized Lua tables
---@param result table raw GraphQL response
---@return table[] threads
local function parse_threads(result)
  local threads = {}
  local ok2, thread_nodes = pcall(function()
    return result.data.repository.pullRequest.reviewThreads.nodes
  end)
  if not ok2 or not thread_nodes then
    return {}
  end

  for _, node in ipairs(thread_nodes) do
    local comments = {}
    local first_comment_line = nil
    for _, c in ipairs(node.comments.nodes) do
      local c_line = num(c.line) or num(c.originalLine)
      if not first_comment_line and c_line then
        first_comment_line = c_line
      end
      table.insert(comments, {
        id = c.id,
        body = c.body,
        author = c.author and c.author.login or "unknown",
        created_at = c.createdAt,
        url = c.url,
      })
    end
    local line = num(node.line) or num(node.originalLine) or first_comment_line
    table.insert(threads, {
      id = node.id,
      is_resolved = node.isResolved,
      path = node.path ~= vim.NIL and node.path or nil,
      line = line,
      start_line = num(node.startLine) or num(node.originalStartLine),
      comments = comments,
    })
  end

  return threads
end

--- Fetch all review threads for a PR via GraphQL
---@param pr_number number
---@param callback fun(err: string|nil, threads: table[]|nil)
function M.fetch_review_threads(pr_number, callback)
  local function do_query(owner, name)
    M.run({
      "api", "graphql",
      "-f", "query=" .. REVIEW_THREADS_QUERY,
      "-F", "owner=" .. owner,
      "-F", "name=" .. name,
      "-F", "prNumber=" .. tostring(pr_number),
    }, function(gql_err, result)
      if gql_err then
        callback("GraphQL error: " .. gql_err, nil)
        return
      end
      callback(nil, parse_threads(result))
    end)
  end

  if cached_repo then
    do_query(cached_repo.owner, cached_repo.name)
    return
  end

  M.run({ "repo", "view", "--json", "owner,name" }, function(err, repo)
    if err then
      callback("Failed to detect repo: " .. err, nil)
      return
    end
    if not repo or not repo.owner or not repo.owner.login or not repo.name then
      callback("Unexpected repo format from gh", nil)
      return
    end
    cached_repo = { owner = repo.owner.login, name = repo.name }
    do_query(cached_repo.owner, cached_repo.name)
  end)
end

return M
