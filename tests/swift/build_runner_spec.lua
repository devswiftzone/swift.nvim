local build_runner = require("swift.features.build_runner")
local detector = require("swift.features.project_detector")

local original_get_project_info = detector.get_project_info
local original_build = build_runner.build
local original_notify = vim.notify
local original_cmd = vim.cmd
local original_jobstart = vim.fn.jobstart

local function stub_detector(info)
  detector.get_project_info = function()
    return info
  end
end

-- Stub job control so no external process is ever spawned.
-- Returns the captured calls; devour each callback manually in the test.
local function jobstart_stub()
  local calls = {}
  vim.fn.jobstart = function(cmd, opts)
    table.insert(calls, { cmd = cmd, opts = opts })
    return 1
  end
  return calls
end

describe("Build Runner", function()
  before_each(function()
    vim.notify = function(msg, level, opts)
      return msg, level, opts
    end
    -- Keep tests hermetic: no window management, no implicit saves, no auto-close
    build_runner.setup({
      auto_save = false,
      show_output = false,
      close_on_success = false,
    })
    build_runner.clear_output()
  end)

  after_each(function()
    detector.get_project_info = original_get_project_info
    vim.notify = original_notify
    vim.cmd = original_cmd
    vim.fn.jobstart = original_jobstart
    build_runner.build = original_build
  end)

  describe("setup", function()
    it("should create the build user commands", function()
      build_runner.setup({})

      local commands = vim.api.nvim_get_commands({})
      assert.is_not_nil(commands.SwiftBuild)
      assert.is_not_nil(commands.SwiftRun)
      assert.is_not_nil(commands.SwiftTest)
      assert.is_not_nil(commands.SwiftClean)
      assert.is_not_nil(commands.SwiftBuildClose)
    end)
  end)

  describe("project checks", function()
    it("is_swift_package should be true for spm projects", function()
      stub_detector({ type = "spm", root = "/pkg" })
      assert.is_true(build_runner.is_swift_package())
    end)

    it("is_swift_package should be false for other project types", function()
      stub_detector({ type = "xcode_project", root = "/p" })
      assert.is_false(build_runner.is_swift_package())
    end)

    it("get_package_root should return the spm root", function()
      stub_detector({ type = "spm", root = "/pkg" })
      assert.are.same("/pkg", build_runner.get_package_root())
    end)

    it("get_package_root should return nil for other project types", function()
      stub_detector({ type = "none", root = nil })
      assert.is_nil(build_runner.get_package_root())
    end)

    it("save_all should run :wall when auto_save is enabled", function()
      build_runner.setup({ auto_save = true, show_output = false, close_on_success = false })
      local cmds = {}
      vim.cmd = function(command)
        table.insert(cmds, command)
      end

      build_runner.save_all()

      assert.are.same(1, #cmds)
      assert.are.same("silent! wall", cmds[1])
    end)

    it("save_all should not save when auto_save is disabled", function()
      build_runner.setup({ auto_save = false, show_output = false, close_on_success = false })
      local cmds = {}
      vim.cmd = function(command)
        table.insert(cmds, command)
      end

      build_runner.save_all()

      assert.are.same(0, #cmds)
    end)
  end)

  describe("build", function()
    it("should run swift build with debug by default", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
      local calls = jobstart_stub()

      build_runner.build(nil)

      assert.are.same(1, #calls)
      assert.are.same("swift build -c debug", calls[1].cmd)
      assert.are.same("/pkg", calls[1].opts.cwd)
    end)

    it("should run swift build with release when given the release configuration", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
      local calls = jobstart_stub()

      build_runner.build("release")

      assert.are.same(1, #calls)
      assert.are.same("swift build -c release", calls[1].cmd)
    end)

    it("should pass through other configuration strings as extra arguments", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
      local calls = jobstart_stub()

      build_runner.build("-j 4")

      assert.are.same(1, #calls)
      assert.are.same("swift build -j 4", calls[1].cmd)
    end)

    it("should warn and skip the build when not in a Swift Package", function()
      stub_detector({ type = "xcode_project", root = "/p", xcode_project = "/p/Foo.xcodeproj" })
      local calls = jobstart_stub()
      local notifications = {}
      vim.notify = function(msg, level, opts)
        table.insert(notifications, { msg = msg, level = level, opts = opts })
      end

      build_runner.build("release")

      assert.are.same(0, #calls)
      assert.are.same(1, #notifications)
      assert.are.same("Not in a Swift Package project", notifications[1].msg)
      assert.are.same(vim.log.levels.WARN, notifications[1].level)
      assert.are.same("swift.nvim", notifications[1].opts.title)
    end)

    it("should error and skip the build when the package root cannot be found", function()
      stub_detector({ type = "spm", root = nil, manifest = nil })
      local calls = jobstart_stub()
      local notifications = {}
      vim.notify = function(msg, level, opts)
        table.insert(notifications, { msg = msg, level = level, opts = opts })
      end

      build_runner.build(nil)

      assert.are.same(0, #calls)
      assert.are.same(1, #notifications)
      assert.are.same("Could not find Swift Package root", notifications[1].msg)
      assert.are.same(vim.log.levels.ERROR, notifications[1].level)
      assert.are.same("swift.nvim", notifications[1].opts.title)
    end)
  end)

  describe("run", function()
    it("should run swift run without args", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
      local calls = jobstart_stub()

      build_runner.run(nil)

      assert.are.same(1, #calls)
      assert.are.same("swift run", calls[1].cmd)
      assert.are.same("/pkg", calls[1].opts.cwd)
    end)

    it("should run swift run with the given args", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
      local calls = jobstart_stub()

      build_runner.run("MyTool --flag")

      assert.are.same(1, #calls)
      assert.are.same("swift run MyTool --flag", calls[1].cmd)
    end)

    it("should run swift run when args are an empty string", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
      local calls = jobstart_stub()

      build_runner.run("")

      assert.are.same(1, #calls)
      assert.are.same("swift run", calls[1].cmd)
    end)

    it("should warn and skip when not in a Swift Package", function()
      stub_detector({ type = "none", root = nil, manifest = nil })
      local calls = jobstart_stub()
      local notifications = {}
      vim.notify = function(msg, level)
        table.insert(notifications, { msg = msg, level = level })
      end

      build_runner.run(nil)

      assert.are.same(0, #calls)
      assert.are.same(1, #notifications)
      assert.are.same("Not in a Swift Package project", notifications[1].msg)
      assert.are.same(vim.log.levels.WARN, notifications[1].level)
    end)
  end)

  describe("test", function()
    it("should run swift test with the given args", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
      local calls = jobstart_stub()

      build_runner.test("MySpec")

      assert.are.same(1, #calls)
      assert.are.same("swift test MySpec", calls[1].cmd)
      assert.are.same("/pkg", calls[1].opts.cwd)
    end)

    it("should notify success and failure through the exit callbacks", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
      local calls = jobstart_stub()
      local notifications = {}
      vim.notify = function(msg, level)
        table.insert(notifications, { msg = msg, level = level })
      end

      build_runner.test(nil)
      calls[1].opts.on_exit(1, 0)

      assert.are.same(1, #notifications)
      assert.are.same("Tests passed", notifications[1].msg)
      assert.are.same(vim.log.levels.INFO, notifications[1].level)

      build_runner.test(nil)
      calls[2].opts.on_exit(2, 3)

      assert.are.same(2, #notifications)
      assert.are.same("Tests failed with exit code: 3", notifications[2].msg)
      assert.are.same(vim.log.levels.ERROR, notifications[2].level)
    end)

    it("should warn and skip when not in a Swift Package", function()
      stub_detector({ type = "none", root = nil, manifest = nil })
      local calls = jobstart_stub()
      local notifications = {}
      vim.notify = function(msg, level)
        table.insert(notifications, { msg = msg, level = level })
      end

      build_runner.test(nil)

      assert.are.same(0, #calls)
      assert.are.same(1, #notifications)
      assert.are.same("Not in a Swift Package project", notifications[1].msg)
      assert.are.same(vim.log.levels.WARN, notifications[1].level)
    end)
  end)

  describe("clean", function()
    it("should run swift package clean in the package root", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
      local calls = jobstart_stub()

      build_runner.clean()

      assert.are.same(1, #calls)
      assert.are.same("swift package clean", calls[1].cmd)
      assert.are.same("/pkg", calls[1].opts.cwd)
    end)

    it("should warn and skip when not in a Swift Package", function()
      stub_detector({ type = "none", root = nil, manifest = nil })
      local calls = jobstart_stub()
      local notifications = {}
      vim.notify = function(msg, level)
        table.insert(notifications, { msg = msg, level = level })
      end

      build_runner.clean()

      assert.are.same(0, #calls)
      assert.are.same(1, #notifications)
      assert.are.same("Not in a Swift Package project", notifications[1].msg)
      assert.are.same(vim.log.levels.WARN, notifications[1].level)
    end)
  end)

  describe("execute_command", function()
    it("should start the job in the given cwd", function()
      local calls = jobstart_stub()

      build_runner.execute_command("swift --version", "/pkg", nil, nil)

      assert.are.same(1, #calls)
      assert.are.same("swift --version", calls[1].cmd)
      assert.are.same("/pkg", calls[1].opts.cwd)
    end)

    it("should write the command header, streamed output and success summary to the output buffer", function()
      local calls = jobstart_stub()
      local on_success_called = false
      local on_error_called = false

      build_runner.execute_command("echo hi", "/proj", function()
        on_success_called = true
      end, function()
        on_error_called = true
      end)

      local job = calls[1]
      local bufnr = build_runner.get_output_buffer()

      job.opts.on_stdout(1, { "hi", "" })
      job.opts.on_stderr(1, { "" })
      job.opts.on_exit(1, 0)

      assert.is_true(on_success_called)
      assert.is_false(on_error_called)

      local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
      local joined = table.concat(lines, "\n")
      assert.is_truthy(joined:find("$ echo hi", 1, true))
      assert.is_truthy(joined:find("Running in: /proj", 1, true))
      assert.is_truthy(joined:find("hi", 1, true))
      assert.is_truthy(joined:find("✓ Command completed successfully", 1, true))
      -- Elapsed time is reported with two decimals (job callbacks finish synchronously)
      assert.is_truthy(joined:find("Time: 0.00s", 1, true))
    end)

    it("should report the failure through the error callback and the buffer", function()
      local calls = jobstart_stub()
      local error_code = nil
      local on_success_called = false

      build_runner.execute_command("false", "/proj", function()
        on_success_called = true
      end, function(code)
        error_code = code
      end)

      calls[1].opts.on_exit(1, 2)

      assert.are.same(2, error_code)
      assert.is_false(on_success_called)

      local lines = vim.api.nvim_buf_get_lines(build_runner.get_output_buffer(), 0, -1, false)
      local joined = table.concat(lines, "\n")
      assert.is_truthy(joined:find("✗ Command failed with exit code: 2", 1, true))
      assert.is_truthy(joined:find("false", 1, true))
      assert.is_falsy(joined:find("✓ Command completed successfully", 1, true))
    end)

    it("should call on_error even when on_success is not provided", function()
      local calls = jobstart_stub()
      local on_error_code = nil

      build_runner.execute_command("false", "/proj", nil, function(code)
        on_error_code = code
      end)

      calls[1].opts.on_exit(1, 1)

      assert.are.same(1, on_error_code)
    end)
  end)

  describe("append_output and clear_output", function()
    it("append_output should split a string into buffer lines", function()
      build_runner.clear_output()
      build_runner.append_output("one\ntwo")

      local bufnr = build_runner.get_output_buffer()
      local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
      local joined = table.concat(lines, "\n")

      assert.is_truthy(joined:find("one", 1, true))
      assert.is_truthy(joined:find("two", 1, true))
    end)

    it("append_output should append table lines after existing content", function()
      build_runner.clear_output()
      build_runner.append_output({ "first" })
      build_runner.append_output({ "second" })

      local bufnr = build_runner.get_output_buffer()
      local joined = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), "\n")
      local first_pos = joined:find("first", 1, true)
      local second_pos = joined:find("second", 1, true)

      assert.is_truthy(first_pos)
      assert.is_truthy(second_pos)
      assert.is_true(first_pos < second_pos)
    end)

    it("clear_output should empty the output buffer", function()
      build_runner.clear_output()
      build_runner.append_output({ "leftover" })
      build_runner.clear_output()

      local bufnr = build_runner.get_output_buffer()
      assert.are.same(1, vim.api.nvim_buf_line_count(bufnr))
      assert.are.same("", vim.api.nvim_buf_get_lines(bufnr, 0, 1, false)[1])
    end)
  end)

  describe("user command callbacks", function()
    it("SwiftBuild should call build with optional args", function()
      local original_build = build_runner.build
      local built_with = {}
      build_runner.build = function(configuration)
        built_with[#built_with + 1] = configuration or "<nil>"
      end

      vim.cmd("SwiftBuild")
      vim.cmd("SwiftBuild release")
      build_runner.build = original_build

      assert.are.same(2, #built_with)
      assert.are.same("<nil>", built_with[1])
      assert.are.same("release", built_with[2])
    end)
  end)
end)
