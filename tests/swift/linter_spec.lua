local linter = require("swift.features.linter")

local function fake_swiftlint(script_body)
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")
  local path = dir .. "/swiftlint"
  -- writefile() turns "\n" inside an item into NUL: one item per line
  vim.fn.writefile(vim.list_extend({ "#!/bin/sh" }, vim.split(script_body, "\n")), path)
  vim.fn.setfperm(path, "rwxr-xr-x")
  return path, dir
end

local function swift_buffer(lines)
  local bufnr = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_buf_set_name(bufnr, vim.fn.tempname() .. ".swift")
  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
  vim.api.nvim_set_option_value("filetype", "swift", { buf = bufnr })
  return bufnr
end

local function lint_diagnostics(bufnr)
  return vim.diagnostic.get(bufnr, { namespace = vim.api.nvim_create_namespace("swiftlint") })
end

describe("linter", function()
  local dir

  after_each(function()
    if dir then
      vim.fn.delete(dir, "rf")
      dir = nil
    end
  end)

  it("setup() resets its own exclusion cache without leaking a global", function()
    _G.excluded = nil
    linter.setup({ lint_on_save = false, lint_on_change = false })
    assert.is_nil(rawget(_G, "excluded"))
  end)

  it("parses stdin output that reports <nopath>", function()
    local diags = linter.parse_swiftlint_output("<nopath>:2:5: error: Bad name (identifier_name)\n")
    assert.are.equal(1, #diags)
    assert.are.equal("<nopath>", diags[1].filename)
    assert.are.equal(1, diags[1].lnum)
    assert.are.equal(4, diags[1].col)
    assert.are.equal(vim.diagnostic.severity.ERROR, diags[1].severity)
  end)

  it("lints the unsaved buffer through stdin without blocking", function()
    local path
    -- echo stdin's first line back so the test proves the buffer text was sent
    path, dir = fake_swiftlint('read first; echo "<nopath>:1:1: warning: got $first (rule)"')
    linter.setup({ swiftlint_path = path, lint_on_save = false, lint_on_change = false })
    local bufnr = swift_buffer({ "unsaved_text", "x" })

    local start = vim.uv.hrtime()
    linter.lint_buffer_async(bufnr)
    assert.is_true((vim.uv.hrtime() - start) / 1e6 < 100, "lint_buffer_async blocked")

    vim.wait(5000, function()
      return #lint_diagnostics(bufnr) > 0
    end, 20)
    local diags = lint_diagnostics(bufnr)
    assert.are.equal(1, #diags)
    assert.are.equal("got unsaved_text (rule)", diags[1].message)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("drops a result when the buffer changed while linting", function()
    local path
    path, dir = fake_swiftlint('cat >/dev/null; sleep 0.3; echo "<nopath>:1:1: error: stale (rule)"')
    linter.setup({ swiftlint_path = path, lint_on_save = false, lint_on_change = false })
    local bufnr = swift_buffer({ "let a = 1" })

    linter.lint_buffer_async(bufnr)
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "let a = 2" })
    vim.wait(1500, function()
      return false
    end, 50)

    assert.are.equal(0, #lint_diagnostics(bufnr))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("ignores a superseded lint of the same text", function()
    local path
    -- the superseded first run ends first with no output; the second answers
    -- later with one issue, so a stale callback would publish/clear first
    path, dir = fake_swiftlint(
      'cat >/dev/null; if [ -e "$0.ran" ]; then sleep 0.6; echo "<nopath>:1:1: warning: fresh (rule)"; else touch "$0.ran"; sleep 0.2; fi'
    )
    linter.setup({ swiftlint_path = path, lint_on_save = false, lint_on_change = false })
    local bufnr = swift_buffer({ "let a = 1" })

    linter.lint_buffer_async(bufnr)
    -- let the first run mark itself before starting the second
    vim.wait(2000, function()
      return vim.uv.fs_stat(path .. ".ran") ~= nil
    end, 10)
    linter.lint_buffer_async(bufnr)
    vim.wait(2500, function()
      return false
    end, 50)

    local diags = lint_diagnostics(bufnr)
    assert.are.equal(1, #diags)
    assert.are.equal("fresh (rule)", diags[1].message)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("notifies the lint summary after :write, as before", function()
    local path
    path, dir = fake_swiftlint('cat >/dev/null; echo "<nopath>:1:1: error: bad (rule)"')
    linter.setup({ swiftlint_path = path, lint_on_save = true, lint_on_change = false })
    local file = vim.fn.tempname() .. ".swift"
    vim.cmd.edit(file)
    local bufnr = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "let a = 1" })

    local messages = {}
    local orig = vim.notify
    vim.notify = function(msg)
      table.insert(messages, msg)
    end
    vim.cmd("silent write")
    vim.wait(3000, function()
      return #messages > 0
    end, 20)
    vim.notify = orig

    assert.are.same({ "SwiftLint: 1 error(s), 0 warning(s)" }, messages)
    vim.api.nvim_buf_delete(bufnr, { force = true })
    vim.fn.delete(file)
  end)

  it("keeps previous diagnostics and warns once when swiftlint fails", function()
    local path
    path, dir = fake_swiftlint('cat >/dev/null; echo "Error: bad config" >&2; exit 64')
    linter.setup({ swiftlint_path = path, lint_on_save = false, lint_on_change = false })
    local bufnr = swift_buffer({ "let a = 1" })
    local ns = vim.api.nvim_create_namespace("swiftlint")
    vim.diagnostic.set(ns, bufnr, { { lnum = 0, col = 0, message = "previous", severity = 1 } })

    local warnings = {}
    local orig = vim.notify
    vim.notify = function(msg, level)
      if level == vim.log.levels.WARN then
        table.insert(warnings, msg)
      end
    end
    linter.lint_buffer_async(bufnr)
    vim.wait(2000, function()
      return #warnings > 0
    end, 20)
    linter.lint_buffer_async(bufnr)
    vim.wait(500, function()
      return false
    end, 20)
    vim.notify = orig

    assert.are.equal(1, #warnings)
    assert.is_truthy(warnings[1]:find("bad config", 1, true))
    local diags = lint_diagnostics(bufnr)
    assert.are.equal(1, #diags)
    assert.are.equal("previous", diags[1].message)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("treats a swiftlint killed by a signal as a failure", function()
    local path
    -- swiftlint aborts (SIGABRT) when --config points to unparsable YAML
    path, dir = fake_swiftlint('cat >/dev/null; echo "Could not read configuration" >&2; kill -ABRT $$')
    linter.setup({ swiftlint_path = path, lint_on_save = false, lint_on_change = false })
    local bufnr = swift_buffer({ "let a = 1" })
    local ns = vim.api.nvim_create_namespace("swiftlint")
    vim.diagnostic.set(ns, bufnr, { { lnum = 0, col = 0, message = "previous", severity = 1 } })

    local warnings = {}
    local orig = vim.notify
    vim.notify = function(msg, level)
      if level == vim.log.levels.WARN then
        table.insert(warnings, msg)
      end
    end
    linter.lint_buffer_async(bufnr)
    vim.wait(2000, function()
      return #warnings > 0
    end, 20)
    vim.notify = orig

    assert.are.same({ "SwiftLint failed: Could not read configuration" }, warnings)
    assert.are.equal(1, #lint_diagnostics(bufnr))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  describe("exclusions", function()
    -- fake swiftlint: --force-exclude probe reports files under /Gen/ as excluded;
    -- every stdin lint is logged and reports one issue
    local function excluding_swiftlint()
      return fake_swiftlint(table.concat({
        'case "$*" in',
        '  *--force-exclude*/Gen/*) echo "Error: No lintable files found at paths: x"; exit 1 ;;',
        "  *--force-exclude*) exit 0 ;;",
        "esac",
        'cat >/dev/null; echo stdin >> "$0.log"',
        'echo "<nopath>:1:1: warning: issue (rule)"',
      }, "\n"))
    end

    local function file_buffer(rel)
      local root = vim.fn.tempname()
      vim.fn.mkdir(vim.fs.dirname(root .. "/" .. rel), "p")
      vim.fn.writefile({ "let a = 1" }, root .. "/" .. rel)
      vim.cmd.edit(root .. "/" .. rel)
      return vim.api.nvim_get_current_buf(), root
    end

    it("skips files that .swiftlint.yml excludes", function()
      local path
      path, dir = excluding_swiftlint()
      linter.setup({ swiftlint_path = path, lint_on_save = false, lint_on_change = false })
      local bufnr, root = file_buffer("Gen/a.swift")
      vim.diagnostic.set(vim.api.nvim_create_namespace("swiftlint"), bufnr, {
        { lnum = 0, col = 0, message = "old", severity = 2 },
      })

      linter.lint_buffer_async(bufnr)
      vim.wait(1500, function()
        return false
      end, 50)

      assert.are.equal(0, #lint_diagnostics(bufnr))
      assert.are.equal(0, vim.fn.filereadable(path .. ".log"))
      vim.api.nvim_buf_delete(bufnr, { force = true })
      vim.fn.delete(root, "rf")
    end)

    it("lints included files and files not yet on disk", function()
      local path
      path, dir = excluding_swiftlint()
      linter.setup({ swiftlint_path = path, lint_on_save = false, lint_on_change = false })
      local bufnr, root = file_buffer("Src/b.swift")
      linter.lint_buffer_async(bufnr)
      vim.wait(2000, function()
        return #lint_diagnostics(bufnr) > 0
      end, 20)
      assert.are.equal(1, #lint_diagnostics(bufnr))

      local unsaved = swift_buffer({ "let a = 1" }) -- name only, never written
      linter.lint_buffer_async(unsaved)
      vim.wait(2000, function()
        return #lint_diagnostics(unsaved) > 0
      end, 20)
      assert.are.equal(1, #lint_diagnostics(unsaved))

      vim.api.nvim_buf_delete(bufnr, { force = true })
      vim.api.nvim_buf_delete(unsaved, { force = true })
      vim.fn.delete(root, "rf")
    end)

    it("asks again after .swiftlint.yml is saved", function()
      local path
      path, dir = excluding_swiftlint()
      linter.setup({ swiftlint_path = path, lint_on_save = false, lint_on_change = false })
      local bufnr, root = file_buffer("Gen/a.swift")
      linter.lint_buffer_async(bufnr)
      vim.wait(1000, function()
        return false
      end, 50)
      assert.are.equal(0, #lint_diagnostics(bufnr))

      -- the config no longer excludes Gen/
      vim.fn.writefile({
        "#!/bin/sh",
        'case "$*" in *--force-exclude*) exit 0 ;; esac',
        'cat >/dev/null; echo "<nopath>:1:1: warning: issue (rule)"',
      }, path)
      vim.cmd.edit(root .. "/.swiftlint.yml")
      vim.cmd("silent write")
      vim.api.nvim_set_current_buf(bufnr)
      linter.lint_buffer_async(bufnr)
      vim.wait(2000, function()
        return #lint_diagnostics(bufnr) > 0
      end, 20)

      assert.are.equal(1, #lint_diagnostics(bufnr))
      vim.cmd("silent! %bwipeout!")
      vim.fn.delete(root, "rf")
    end)

    it("passes --force-exclude to the on-disk lint", function()
      local path
      path, dir = fake_swiftlint('echo "$*" > "$0.args"')
      linter.setup({ swiftlint_path = path, lint_on_save = false, lint_on_change = false })
      linter.lint_file("/tmp/x.swift")
      local args = table.concat(vim.fn.readfile(path .. ".args"), " ")
      assert.is_truthy(args:find("--force-exclude", 1, true))
    end)
  end)

  it("debounces lint requests from edits into one run", function()
    linter.setup({ lint_on_save = false, lint_on_change = false, debounce_ms = 100 })
    local bufnr = swift_buffer({ "let a = 1" })
    local orig = linter.lint_buffer_async
    local calls = 0
    linter.lint_buffer_async = function()
      calls = calls + 1
    end

    linter.schedule_lint(bufnr)
    linter.schedule_lint(bufnr)
    linter.schedule_lint(bufnr)
    vim.wait(400, function()
      return false
    end, 20)
    linter.lint_buffer_async = orig

    assert.are.equal(1, calls)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("schedules a lint on InsertLeave and TextChanged when lint_on_change is on", function()
    linter.setup({ lint_on_save = false, lint_on_change = true, debounce_ms = 10 })
    local bufnr = swift_buffer({ "let a = 1" })
    vim.api.nvim_set_current_buf(bufnr)
    local orig = linter.schedule_lint
    local events = 0
    linter.schedule_lint = function()
      events = events + 1
    end

    vim.api.nvim_exec_autocmds("InsertLeave", { buffer = bufnr })
    vim.api.nvim_exec_autocmds("TextChanged", { buffer = bufnr })
    linter.schedule_lint = orig

    assert.are.equal(2, events)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)
end)
