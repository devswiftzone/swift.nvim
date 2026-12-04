local runner = require("swift.features.build_runner")
local tm = require("swift.features.target_manager")

local function stub_targets(targets)
  local orig = tm.get_targets
  tm.get_targets = function()
    return targets
  end
  return function()
    tm.get_targets = orig
  end
end

describe("build_runner", function()
  local restore

  before_each(function()
    vim.g.swift_current_target = nil
    vim.b.swift_current_target = nil
    restore = stub_targets({
      { name = "App", type = "executable" },
      { name = "Core", type = "library" },
      { name = "CoreTests", type = "test" },
    })
    runner.setup({ show_output = false })
  end)

  after_each(function()
    restore()
    vim.g.swift_current_target = nil
    vim.b.swift_current_target = nil
  end)

  describe("count_diagnostics", function()
    it("counts compiler errors and warnings, ignoring duplicates", function()
      local counts = runner.count_diagnostics({
        "/p/Sources/App/main.swift:3:5: error: cannot find 'x' in scope",
        "/p/Sources/App/main.swift:3:5: error: cannot find 'x' in scope",
        "/p/Sources/Core/a.swift:1:1: warning: unused variable",
        "error: link command failed with exit code 1",
        "error: Build failed",
        "Compiling App main.swift",
        "",
      })
      assert.are.same({ errors = 2, warnings = 1 }, counts)
    end)
  end)

  describe("collect_output", function()
    it("joins job chunks that split a line", function()
      local lines = {}
      -- jobstart delivers chunks; the first item continues the previous last one
      runner.collect_output(lines, { "a.swift:1:2: err" })
      runner.collect_output(lines, { "or: boom", "b.swift:3:4: warning: hmm", "" })
      assert.are.same({ "a.swift:1:2: error: boom", "b.swift:3:4: warning: hmm", "" }, lines)
      assert.are.same({ errors = 1, warnings = 1 }, runner.count_diagnostics(lines))
    end)
  end)

  describe("build_command", function()
    it("builds the whole package when no target was selected", function()
      assert.are.equal("swift build -c debug", runner.build_command())
    end)

    it("ignores a selected target that is not in the current project", function()
      vim.g.swift_current_target = "OtherProjectTarget"
      assert.is_nil(tm.get_selected_target())
      assert.are.equal("App", tm.get_current_target())
      assert.are.equal("swift build -c debug", runner.build_command())
    end)

    it("builds only the selected target", function()
      vim.g.swift_current_target = "Core"
      assert.are.equal("swift build -c release --target Core", runner.build_command("release"))
    end)
  end)

  describe("run_command", function()
    it("runs the selected executable target with arguments", function()
      vim.g.swift_current_target = "App"
      assert.are.equal("swift run App --verbose", runner.run_command("--verbose"))
    end)

    it("falls back to the default product when the target is not executable", function()
      vim.g.swift_current_target = "Core"
      assert.are.equal("swift run", runner.run_command())
    end)
  end)

  describe("state", function()
    it("starts idle", function()
      runner.reset_state()
      local state = runner.get_state()
      assert.are.equal("idle", state.status)
      assert.are.equal(0, state.errors)
      assert.are.equal(0, state.warnings)
    end)

    it("tracks a failing command and emits User SwiftStatusChanged", function()
      runner.reset_state()
      local events = {}
      local id = vim.api.nvim_create_autocmd("User", {
        pattern = "SwiftStatusChanged",
        callback = function()
          table.insert(events, runner.get_state().status)
        end,
      })

      runner.execute_command(
        "printf 'a.swift:1:2: error: boom\\nb.swift:3:4: warning: hmm\\n'; exit 1",
        vim.fn.getcwd(),
        nil,
        nil,
        { kind = "build", target = "Core" }
      )
      assert.are.equal("running", runner.get_state().status)
      vim.wait(5000, function()
        return runner.get_state().status ~= "running"
      end)
      vim.api.nvim_del_autocmd(id)

      local state = runner.get_state()
      assert.are.equal("failed", state.status)
      assert.are.equal("build", state.kind)
      assert.are.equal("Core", state.target)
      assert.are.equal(1, state.exit_code)
      assert.are.equal(1, state.errors)
      assert.are.equal(1, state.warnings)
      assert.is_number(state.duration)
      assert.are.same({ "running", "failed" }, events)
    end)

    it("marks the command failed when the job cannot start", function()
      runner.reset_state()
      local orig = vim.fn.jobstart
      vim.fn.jobstart = function()
        return -1
      end
      local failed_with
      local ok, err = pcall(runner.execute_command, "nope", vim.fn.getcwd(), nil, function(code)
        failed_with = code
      end, { kind = "build" })
      vim.fn.jobstart = orig

      assert.is_true(ok, err)
      local state = runner.get_state()
      assert.are.equal("failed", state.status)
      assert.are.equal(-1, state.exit_code)
      assert.are.equal(-1, failed_with)
    end)

    it("keeps the newest command's state when an older one finishes later", function()
      runner.execute_command("sleep 0.4; exit 1", vim.fn.getcwd(), nil, nil, { kind = "run", target = "App" })
      runner.execute_command("true", vim.fn.getcwd(), nil, nil, { kind = "build" })
      vim.wait(3000, function()
        return false
      end, 100) -- let both jobs exit (the run exits last)
      local state = runner.get_state()
      assert.are.equal("build", state.kind)
      assert.are.equal("success", state.status)
    end)

    it("finishes the command when a SwiftStatusChanged listener errors", function()
      local id = vim.api.nvim_create_autocmd("User", {
        pattern = "SwiftStatusChanged",
        callback = function()
          error("listener boom")
        end,
      })
      local orig_notify = vim.notify
      vim.notify = function() end
      local ok, err = pcall(runner.execute_command, "true", vim.fn.getcwd(), nil, nil, { kind = "build" })
      vim.wait(5000, function()
        return runner.get_state().status ~= "running"
      end)
      vim.api.nvim_del_autocmd(id)
      vim.notify = orig_notify

      assert.is_true(ok, err)
      assert.are.equal("success", runner.get_state().status)
    end)

    it("tracks a successful command", function()
      runner.execute_command("true", vim.fn.getcwd(), nil, nil, { kind = "clean" })
      vim.wait(5000, function()
        return runner.get_state().status ~= "running"
      end)
      local state = runner.get_state()
      assert.are.equal("success", state.status)
      assert.are.equal("clean", state.kind)
      assert.are.equal(0, state.errors)
    end)
  end)
end)
