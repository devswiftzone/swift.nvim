local M = {}

local config = {}
-- absolute path -> true when .swiftlint.yml excludes it (declared before
-- setup(), which resets it)
local excluded = {}

function M.setup(opts)
  config = vim.tbl_deep_extend("force", {
    enabled = true,
    swiftlint_path = nil, -- Auto-detect
    lint_on_save = true,
    lint_on_change = true, -- Lint the unsaved buffer on InsertLeave / TextChanged
    debounce_ms = 500, -- Wait this long after the last edit before linting
    config_file = nil, -- Auto-detect .swiftlint.yml
    auto_fix = false, -- Auto-fix on save
  }, opts or {})

  excluded = {}
  M.setup_autocmds()

  M.setup_commands()
end

-- Find swiftlint executable
function M.find_swiftlint()
  if config.swiftlint_path then
    return config.swiftlint_path
  end

  local possible_paths = {
    vim.fn.exepath("swiftlint"),
    "/usr/local/bin/swiftlint",
    "/opt/homebrew/bin/swiftlint",
  }

  for _, path in ipairs(possible_paths) do
    if path ~= "" and vim.fn.executable(path) == 1 then
      return path
    end
  end

  return nil
end

-- Find swiftlint config file
function M.find_config_file()
  if config.config_file then
    return config.config_file
  end

  local utils = require("swift.core.utils")

  -- Look for .swiftlint.yml or .swiftlint.yaml
  local yml = utils.find_file_upwards(".swiftlint.yml")
  if yml then
    return yml
  end

  local yaml = utils.find_file_upwards(".swiftlint.yaml")
  if yaml then
    return yaml
  end

  return nil
end

-- Check if swiftlint is available
function M.is_available()
  return M.find_swiftlint() ~= nil
end

-- Parse swiftlint output
function M.parse_swiftlint_output(output)
  local diagnostics = {}

  for line in output:gmatch("[^\r\n]+") do
    -- Format: file:line:column: severity: message (rule_id)
    local file, lnum, col, severity, message = line:match("([^:]+):(%d+):(%d+):%s*(%w+):%s*(.+)")

    if file and lnum and col and severity and message then
      local diag_severity = vim.diagnostic.severity.INFO

      if severity:lower() == "error" then
        diag_severity = vim.diagnostic.severity.ERROR
      elseif severity:lower() == "warning" then
        diag_severity = vim.diagnostic.severity.WARN
      end

      table.insert(diagnostics, {
        filename = file,
        lnum = tonumber(lnum) - 1, -- 0-indexed
        col = tonumber(col) - 1, -- 0-indexed
        severity = diag_severity,
        message = message,
        source = "swiftlint",
      })
    end
  end

  return diagnostics
end

-- Lint file
function M.lint_file(filename)
  local swiftlint = M.find_swiftlint()
  if not swiftlint then
    vim.notify("swiftlint not found", vim.log.levels.WARN, { title = "swift.nvim" })
    return {}
  end

  filename = filename or vim.api.nvim_buf_get_name(0)

  local cmd = { swiftlint, "lint", "--force-exclude", filename }

  -- Add config file if found
  local config_file = M.find_config_file()
  if config_file then
    table.insert(cmd, "--config")
    table.insert(cmd, config_file)
  end

  local obj = vim.system(cmd, { text = true, timeout = 5000 }):wait()
  return M.parse_swiftlint_output(obj.stdout or "")
end

-- "No SwiftLint issues found" or "SwiftLint: N error(s), M warning(s)"
function M.notify_summary(diagnostics)
  if #diagnostics == 0 then
    vim.notify("No SwiftLint issues found", vim.log.levels.INFO, { title = "swift.nvim" })
    return
  end
  local errors = 0
  local warnings = 0
  for _, diag in ipairs(diagnostics) do
    if diag.severity == vim.diagnostic.severity.ERROR then
      errors = errors + 1
    elseif diag.severity == vim.diagnostic.severity.WARN then
      warnings = warnings + 1
    end
  end
  vim.notify(
    string.format("SwiftLint: %d error(s), %d warning(s)", errors, warnings),
    vim.log.levels.INFO,
    { title = "swift.nvim" }
  )
end

-- Lint current buffer
function M.lint()
  local filename = vim.api.nvim_buf_get_name(0)

  if filename == "" then
    vim.notify("Buffer has no filename", vim.log.levels.WARN, { title = "swift.nvim" })
    return
  end

  -- Save buffer first
  vim.cmd("silent! write")

  local diagnostics = M.lint_file(filename)

  -- Set diagnostics for current buffer
  local bufnr = vim.api.nvim_get_current_buf()
  local namespace = vim.api.nvim_create_namespace("swiftlint")

  -- Filter diagnostics for current file
  local buf_diagnostics = {}
  for _, diag in ipairs(diagnostics) do
    if diag.filename == filename then
      table.insert(buf_diagnostics, {
        lnum = diag.lnum,
        col = diag.col,
        severity = diag.severity,
        message = diag.message,
        source = diag.source,
      })
    end
  end

  vim.diagnostic.set(namespace, bufnr, buf_diagnostics, {})
  M.notify_summary(buf_diagnostics)
end

-- Auto-fix lint issues
function M.fix(filename)
  local swiftlint = M.find_swiftlint()
  if not swiftlint then
    vim.notify("swiftlint not found", vim.log.levels.WARN, { title = "swift.nvim" })
    return
  end

  filename = filename or vim.api.nvim_buf_get_name(0)

  if filename == "" then
    vim.notify("Buffer has no filename", vim.log.levels.WARN, { title = "swift.nvim" })
    return
  end

  -- Save buffer first
  vim.cmd("silent! write")

  local cmd = { swiftlint, "lint", "--fix", filename }

  -- Add config file if found
  local config_file = M.find_config_file()
  if config_file then
    table.insert(cmd, "--config")
    table.insert(cmd, config_file)
  end

  local obj = vim.system(cmd, { text = true, timeout = 5000 }):wait()
  local result = obj.stdout or ""
  local exit_code = obj.code

  -- Reload buffer to see changes
  vim.cmd("silent! edit!")

  if exit_code == 0 then
    vim.notify("SwiftLint auto-fix completed", vim.log.levels.INFO, { title = "swift.nvim" })
  else
    vim.notify("SwiftLint auto-fix failed: " .. result, vim.log.levels.ERROR, { title = "swift.nvim" })
  end

  -- Re-lint to show remaining issues
  M.lint()
end

local namespace = vim.api.nvim_create_namespace("swiftlint")
local running = {} -- bufnr -> { handle = vim.SystemObj } of the lint in flight
local timers = {} -- bufnr -> uv timer for debounced lints
local failure_warned = {} -- bufnr -> true after warning that swiftlint failed

-- Lint the buffer's current (possibly unsaved) text through `--use-stdin`,
-- without blocking. A result for text that changed meanwhile is dropped, and
-- a new lint cancels the one in flight for the same buffer.
-- opts.notify: report the summary with vim.notify once published.
function M.lint_buffer_async(bufnr, opts)
  opts = opts or {}
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  local swiftlint = M.find_swiftlint()
  if not swiftlint then
    return
  end

  local cmd = { swiftlint, "lint", "--use-stdin", "--quiet" }
  local config_file = M.find_config_file()
  if config_file then
    table.insert(cmd, "--config")
    table.insert(cmd, config_file)
  end

  if running[bufnr] and running[bufnr].handle then
    pcall(function()
      running[bufnr].handle:kill(15)
    end)
  end
  -- identifies this run: a superseded run's callback must not publish
  local run = {}
  running[bufnr] = run

  local tick = vim.api.nvim_buf_get_changedtick(bufnr)
  local text = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), "\n") .. "\n"
  local name = vim.api.nvim_buf_get_name(bufnr)
  local cwd = name ~= "" and vim.fs.dirname(name) or nil

  local function publish(obj)
    if running[bufnr] ~= run or not vim.api.nvim_buf_is_valid(bufnr) then
      return false -- superseded by a newer lint, or the buffer is gone
    end
    if vim.api.nvim_buf_get_changedtick(bufnr) ~= tick then
      return false -- stale: the buffer changed while linting
    end
    running[bufnr] = nil
    -- swiftlint exits 0 (clean/warnings) or 2 (errors); anything else is a
    -- crash (signal), a bad config or a timeout: keep the last good diagnostics
    if (obj.signal or 0) ~= 0 or (obj.code ~= 0 and obj.code ~= 2) then
      if not failure_warned[bufnr] then
        failure_warned[bufnr] = true
        local reason = vim.trim(obj.stderr or "")
        reason = reason ~= "" and reason:match("[^\n]*$") or ("exit code " .. tostring(obj.code))
        vim.notify("SwiftLint failed: " .. reason, vim.log.levels.WARN, { title = "swift.nvim" })
      end
      return true
    end
    failure_warned[bufnr] = nil
    local diagnostics = {}
    for _, diag in ipairs(M.parse_swiftlint_output(obj.stdout or "")) do
      table.insert(diagnostics, {
        lnum = diag.lnum,
        col = diag.col,
        severity = diag.severity,
        message = diag.message,
        source = diag.source,
      })
    end
    vim.diagnostic.set(namespace, bufnr, diagnostics, {})
    if opts.notify then
      M.notify_summary(diagnostics)
    end
    return true
  end

  local function start(argv, sys_opts, on_exit)
    local ok, handle = pcall(vim.system, argv, sys_opts, function(obj)
      vim.schedule(function()
        on_exit(obj)
      end)
    end)
    if ok then
      run.handle = handle
    elseif running[bufnr] == run then
      running[bufnr] = nil
    end
  end

  local function lint_stdin()
    start(cmd, { stdin = text, text = true, cwd = cwd, timeout = 10000 }, publish)
  end

  -- stdin mode ignores paths, so `excluded:` in .swiftlint.yml never applies.
  -- Ask swiftlint once per file whether it excludes it (--force-exclude on the
  -- path on disk); files not written yet cannot be probed and are linted.
  if name == "" or vim.fn.filereadable(name) == 0 or excluded[name] == false then
    lint_stdin()
    return
  end
  if excluded[name] then
    running[bufnr] = nil
    vim.diagnostic.reset(namespace, bufnr)
    return
  end
  local probe = { swiftlint, "lint", "--quiet", "--force-exclude" }
  if config_file then
    vim.list_extend(probe, { "--config", config_file })
  end
  table.insert(probe, name)
  start(probe, { text = true, cwd = cwd, timeout = 10000 }, function(obj)
    if running[bufnr] ~= run then
      return
    end
    local output = (obj.stdout or "") .. (obj.stderr or "")
    excluded[name] = output:find("No lintable files found", 1, true) ~= nil
    if excluded[name] then
      running[bufnr] = nil
      if vim.api.nvim_buf_is_valid(bufnr) then
        vim.diagnostic.reset(namespace, bufnr)
      end
    else
      lint_stdin()
    end
  end)
end

-- Debounced lint_buffer_async: edits within `debounce_ms` share one run.
function M.schedule_lint(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local timer = timers[bufnr]
  if not timer then
    timer = vim.loop.new_timer()
    timers[bufnr] = timer
  end
  timer:stop()
  timer:start(config.debounce_ms or 500, 0, function()
    vim.schedule(function()
      M.lint_buffer_async(bufnr)
    end)
  end)
end

-- Autocmds for lint_on_save / lint_on_change
function M.setup_autocmds()
  local augroup = vim.api.nvim_create_augroup("SwiftLint", { clear = true })

  if config.lint_on_save then
    vim.api.nvim_create_autocmd("BufWritePost", {
      group = augroup,
      pattern = "*.swift",
      callback = function(args)
        if config.auto_fix then
          M.fix()
        else
          M.lint_buffer_async(args.buf, { notify = true })
        end
      end,
      desc = "Lint Swift file on save",
    })
  end

  if config.lint_on_change then
    vim.api.nvim_create_autocmd({ "BufReadPost", "InsertLeave", "TextChanged" }, {
      group = augroup,
      pattern = "*.swift",
      callback = function(args)
        M.schedule_lint(args.buf)
      end,
      desc = "Lint unsaved Swift buffer after edits",
    })
  end

  -- exclusions are cached per file: forget them when the config changes
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = augroup,
    pattern = { ".swiftlint.yml", ".swiftlint.yaml" },
    callback = function()
      excluded = {}
    end,
    desc = "Re-check SwiftLint exclusions after editing its config",
  })

  vim.api.nvim_create_autocmd("BufWipeout", {
    group = augroup,
    pattern = "*.swift",
    callback = function(args)
      if timers[args.buf] then
        timers[args.buf]:stop()
        timers[args.buf]:close()
        timers[args.buf] = nil
      end
      running[args.buf] = nil
      failure_warned[args.buf] = nil
    end,
  })
end

-- Setup commands
function M.setup_commands()
  vim.api.nvim_create_user_command("SwiftLint", function()
    M.lint()
  end, { desc = "Lint Swift file with SwiftLint" })

  vim.api.nvim_create_user_command("SwiftLintFix", function()
    M.fix()
  end, { desc = "Auto-fix SwiftLint issues" })
end

-- Get linter info
function M.get_info()
  return {
    available = M.is_available(),
    swiftlint_path = M.find_swiftlint(),
    config_file = M.find_config_file(),
    lint_on_save = config.lint_on_save,
    auto_fix = config.auto_fix,
  }
end

return M
