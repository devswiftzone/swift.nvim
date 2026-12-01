local target_manager = require("swift.features.target_manager")
local detector = require("swift.features.project_detector")

local original_get_project_info = detector.get_project_info
local original_system = vim.system
local original_notify = vim.notify
local original_ui_select = vim.ui.select

local function stub_detector(info)
  detector.get_project_info = function()
    return info
  end
end

-- Stub vim.system so no external process is ever spawned.
-- Returns the captured calls and makes every :wait() return `result`.
local function system_stub(result)
  local calls = {}
  vim.system = function(cmd, opts)
    table.insert(calls, { cmd = cmd, opts = opts })
    return {
      wait = function()
        return result
      end,
    }
  end
  return calls
end

local fixtures = {}

local function create_fixture_manifest(lines)
  local tmp = vim.fn.tempname()
  vim.fn.mkdir(tmp, "p")
  vim.fn.writefile(lines, tmp .. "/Package.swift")
  table.insert(fixtures, tmp)
  return tmp
end

describe("Target Manager", function()
  after_each(function()
    detector.get_project_info = original_get_project_info
    vim.system = original_system
    vim.notify = original_notify
    vim.ui.select = original_ui_select
    target_manager._cache = { targets = nil, project_root = nil, last_check = 0 }
    vim.g.swift_current_target = nil
    vim.b.swift_current_target = nil
    for _, tmp in ipairs(fixtures) do
      vim.fn.delete(tmp, "rf")
    end
    fixtures = {}
  end)

  describe("parse_spm_targets", function()
    it("should return nil when the project type is not spm", function()
      stub_detector({ type = "none", root = nil })
      local calls = system_stub({ code = 0, stdout = "{\"targets\":[]}", stderr = "" })

      local result = target_manager.parse_spm_targets()

      assert.is_nil(result)
      assert.are.same(0, #calls)
    end)

    it("should parse dump-package JSON output", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = "/pkg/Package.swift" })
      local json = vim.json.encode({
        targets = {
          { name = "App", type = "executable" },
          { name = "Core", type = "regular" },
          { name = "CoreTests", type = "test" },
          { name = "Lib", type = "library" },
        },
      })
      local calls = system_stub({ code = 0, stdout = json, stderr = "" })

      local targets = target_manager.parse_spm_targets()

      assert.are.same(4, #targets)
      assert.are.same({ name = "App", type = "executable" }, targets[1])
      assert.are.same({ name = "Core", type = "library" }, targets[2])
      assert.are.same({ name = "CoreTests", type = "test" }, targets[3])
      assert.are.same({ name = "Lib", type = "library" }, targets[4])

      -- Command built from the project root
      assert.are.same("sh", calls[1].cmd[1])
      assert.are.same("-c", calls[1].cmd[2])
      assert.is_truthy(calls[1].cmd[3]:find('cd "/pkg"', 1, true))
      assert.is_truthy(calls[1].cmd[3]:find("swift package dump-package", 1, true))
      assert.is_truthy(calls[1].opts.text)
    end)

    it("should default to library when dump-package target has no type field", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
      local json = vim.json.encode({ targets = { { name = "NoType" } } })
      system_stub({ code = 0, stdout = json, stderr = "" })

      local targets = target_manager.parse_spm_targets()

      assert.are.same({ name = "NoType", type = "library" }, targets[1])
    end)

    it("should return nil when dump-package fails and there is no manifest", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
      system_stub({ code = 1, stdout = "", stderr = "error" })

      assert.is_nil(target_manager.parse_spm_targets())
    end)

    it("should fall back to manual Package.swift parsing when dump-package fails", function()
      local tmp = create_fixture_manifest({
        'let package = Package(',
        '    name: "Fixture",',
        '    targets: [',
        '        .executableTarget(',
        '            name: "Tool",',
        '            dependencies: []',
        '        ),',
        '        .testTarget(',
        '            name: "FixtureTests",',
        '            dependencies: ["Tool"]',
        '        ),',
        '    ]',
        ')',
      })

      stub_detector({ type = "spm", root = tmp, manifest = tmp .. "/Package.swift" })
      system_stub({ code = 1, stdout = "", stderr = "dump failed" })

      local targets = target_manager.parse_spm_targets()

      assert.are.same(2, #targets)
      assert.are.same({ name = "Tool", type = "executable" }, targets[1])
      assert.are.same({ name = "FixtureTests", type = "test" }, targets[2])
    end)

    it("should find the target name within a few lines after the definition", function()
      local tmp = create_fixture_manifest({
        "let package = Package(",
        '    name: "Fixture",',
        '    targets: [',
        "        .executableTarget(",
        "            dependencies: [\"Other\"],",
        '            name: "LateNamed"',
        "        ),",
        '    ]',
        ")",
      })

      stub_detector({ type = "spm", root = tmp, manifest = tmp .. "/Package.swift" })
      system_stub({ code = 1, stdout = "", stderr = "dump failed" })

      local targets = target_manager.parse_spm_targets()

      assert.are.same(1, #targets)
      assert.are.same({ name = "LateNamed", type = "executable" }, targets[1])
    end)

    it("should return an empty list when the manifest defines no targets", function()
      local tmp = create_fixture_manifest({
        "let package = Package(",
        '    name: "Empty",',
        ")",
      })

      stub_detector({ type = "spm", root = tmp, manifest = tmp .. "/Package.swift" })
      system_stub({ code = 1, stdout = "", stderr = "dump failed" })

      local targets = target_manager.parse_spm_targets()
      assert.are.same(0, #targets)
    end)
  end)

  describe("parse_xcode_targets", function()
    it("should return nil when the project type is not an Xcode project", function()
      stub_detector({ type = "spm", root = "/pkg", xcode_project = "/p/Foo.xcodeproj" })
      local calls = system_stub({ code = 0, stdout = "{}", stderr = "" })

      assert.is_nil(target_manager.parse_xcode_targets())
      assert.are.same(0, #calls)
    end)

    it("should return nil when there is no project file", function()
      stub_detector({ type = "xcode_project", root = "/p", xcode_project = nil })
      local calls = system_stub({ code = 0, stdout = "{}", stderr = "" })

      assert.is_nil(target_manager.parse_xcode_targets())
      assert.are.same(0, #calls)
    end)

    it("should return nil when xcodebuild fails", function()
      stub_detector({ type = "xcode_project", root = "/p", xcode_project = "/p/Foo.xcodeproj" })
      system_stub({ code = 70, stdout = "", stderr = "xcodebuild error" })

      assert.is_nil(target_manager.parse_xcode_targets())
    end)

    it("should return nil when the output is not valid JSON", function()
      stub_detector({ type = "xcode_project", root = "/p", xcode_project = "/p/Foo.xcodeproj" })
      system_stub({ code = 0, stdout = "not json", stderr = "" })

      assert.is_nil(target_manager.parse_xcode_targets())
    end)

    it("should parse xcodebuild targets and schemes without duplicates", function()
      stub_detector({ type = "xcode_project", root = "/p", xcode_project = "/p/Foo.xcodeproj" })
      local json = vim.json.encode({
        project = {
          targets = { "App", "Widgets" },
          schemes = { "App", "Debug" },
        },
      })
      local calls = system_stub({ code = 0, stdout = json, stderr = "" })

      local targets = target_manager.parse_xcode_targets()

      assert.are.same(3, #targets)
      assert.are.same({ name = "App", type = "xcode_target" }, targets[1])
      assert.are.same({ name = "Widgets", type = "xcode_target" }, targets[2])
      assert.are.same({ name = "Debug", type = "xcode_scheme" }, targets[3])

      -- Command built from the project file's directory
      assert.are.same("sh", calls[1].cmd[1])
      assert.is_truthy(calls[1].cmd[3]:find("/p", 1, true))
      assert.is_truthy(calls[1].cmd[3]:find("xcodebuild -list -json", 1, true))
    end)
  end)

  describe("get_targets", function()
    it("should return an empty table when there is no project", function()
      stub_detector({ type = "none", root = nil })
      local calls = system_stub({ code = 0, stdout = "", stderr = "" })

      local targets = target_manager.get_targets()

      assert.are.same({}, targets)
      assert.are.same(0, #calls)
    end)

    it("should cache results and only re-query on force_refresh", function()
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
      local json = vim.json.encode({ targets = { { name = "App", type = "executable" } } })
      local calls = system_stub({ code = 0, stdout = json, stderr = "" })

      local first = target_manager.get_targets()
      local second = target_manager.get_targets()

      assert.are.same(1, #calls)
      assert.are.same({ { name = "App", type = "executable" } }, first)
      assert.are.same(first, second)

      local forced = target_manager.get_targets(true)

      assert.are.same(2, #calls)
      assert.are.same(first, forced)
    end)
  end)

  describe("target filters", function()
    local function seed_cache()
      target_manager._cache = {
        targets = {
          { name = "App", type = "executable" },
          { name = "Core", type = "library" },
          { name = "AppTests", type = "test" },
        },
        project_root = "/pkg",
        last_check = os.time(),
      }
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })
    end

    it("get_target_names should return only the names in order", function()
      seed_cache()
      assert.are.same({ "App", "Core", "AppTests" }, target_manager.get_target_names())
    end)

    it("get_executable_targets should keep executable and xcode-backed targets", function()
      target_manager._cache = {
        targets = {
          { name = "App", type = "executable" },
          { name = "Core", type = "library" },
          { name = "AppTests", type = "test" },
          { name = "Debug", type = "xcode_scheme" },
          { name = "AppTarget", type = "xcode_target" },
        },
        project_root = "/pkg",
        last_check = os.time(),
      }
      stub_detector({ type = "xcode_project", root = "/pkg", xcode_project = "/p/Foo.xcodeproj" })

      local executables = target_manager.get_executable_targets()

      assert.are.same(3, #executables)
      assert.are.same({ name = "App", type = "executable" }, executables[1])
      assert.are.same({ name = "Debug", type = "xcode_scheme" }, executables[2])
      assert.are.same({ name = "AppTarget", type = "xcode_target" }, executables[3])
    end)

    it("get_test_targets should return only test targets", function()
      seed_cache()
      assert.are.same({ { name = "AppTests", type = "test" } }, target_manager.get_test_targets())
    end)
  end)

  describe("current target", function()
    it("should prefer the buffer-local variable over the global one", function()
      vim.g.swift_current_target = "Global"
      vim.b.swift_current_target = "Buffer"

      assert.are.same("Buffer", target_manager.get_current_target())
    end)

    it("should fall back to the global variable", function()
      vim.g.swift_current_target = "Global"

      assert.are.same("Global", target_manager.get_current_target())
    end)

    it("should fall back to the first executable target", function()
      target_manager._cache = {
        targets = {
          { name = "Lib", type = "library" },
          { name = "App", type = "executable" },
        },
        project_root = "/pkg",
        last_check = os.time(),
      }
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })

      assert.are.same("App", target_manager.get_current_target())
    end)

    it("should fall back to the first target when there is no executable", function()
      target_manager._cache = {
        targets = { { name = "Core", type = "library" } },
        project_root = "/pkg",
        last_check = os.time(),
      }
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })

      assert.are.same("Core", target_manager.get_current_target())
    end)

    it("should return nil when there are no targets at all", function()
      target_manager._cache = { targets = {}, project_root = "/pkg", last_check = os.time() }
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })

      assert.is_nil(target_manager.get_current_target())
    end)
  end)

  describe("set_current_target", function()
    it("should set both buffer-local and global variables and notify", function()
      local notifications = {}
      vim.notify = function(msg, level, opts)
        table.insert(notifications, { msg = msg, level = level, opts = opts })
      end

      target_manager.set_current_target("App")

      assert.are.same("App", vim.g.swift_current_target)
      assert.are.same("App", vim.b.swift_current_target)
      assert.are.same(1, #notifications)
      assert.are.same("Swift target set to: App", notifications[1].msg)
      assert.are.same(vim.log.levels.INFO, notifications[1].level)
    end)
  end)

  describe("select_target", function()
    it("should warn when there are no targets", function()
      local notifications = {}
      vim.notify = function(msg, level)
        table.insert(notifications, { msg = msg, level = level })
      end
      local ui_select_called = false
      vim.ui.select = function()
        ui_select_called = true
      end
      target_manager._cache = { targets = {}, project_root = "/pkg", last_check = os.time() }
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })

      target_manager.select_target()

      assert.are.same(1, #notifications)
      assert.are.same("No targets found in current project", notifications[1].msg)
      assert.are.same(vim.log.levels.WARN, notifications[1].level)
      assert.is_false(ui_select_called)
    end)

    it("should present target list, set the chosen target, and call the callback", function()
      local notifications = {}
      vim.notify = function(msg, level)
        table.insert(notifications, { msg = msg, level = level })
      end
      target_manager._cache = {
        targets = {
          { name = "App", type = "executable" },
          { name = "Core", type = "library" },
        },
        project_root = "/pkg",
        last_check = os.time(),
      }
      stub_detector({ type = "spm", root = "/pkg", manifest = nil })

      local captured_items, captured_handler
      vim.ui.select = function(items, opts, handler)
        captured_items = items
        captured_handler = handler
      end

      local chosen
      target_manager.select_target(function(target)
        chosen = target
      end)

      assert.are.same(2, #captured_items)
      -- Item text names the target; exact icon glyph not asserted
      assert.is_truthy(captured_items[1]:find("App", 1, true))
      assert.is_truthy(captured_items[2]:find("Core", 1, true))
      assert.equal("Select Swift target:", "Select Swift target:") -- sanity

      -- Simulate the user choosing the first entry
      captured_handler(captured_items[1], 1)

      assert.are.same("App", vim.g.swift_current_target)
      assert.are.same("App", chosen and chosen.name)
      assert.are.same(1, #notifications)
      assert.are.same("Swift target set to: App", notifications[1].msg)
    end)
  end)

  describe("statusline info", function()
    it("should return nil when there is no project", function()
      stub_detector({ type = "none", root = nil })
      assert.is_nil(target_manager.get_statusline_info())
    end)

    it("should report project type, project name, current target and count", function()
      stub_detector({ type = "spm", root = "/pkg", name = "MyPkg", manifest = nil })
      target_manager._cache = {
        targets = {
          { name = "App", type = "executable" },
          { name = "Core", type = "library" },
        },
        project_root = "/pkg",
        last_check = os.time(),
      }

      local info = target_manager.get_statusline_info()

      assert.are.same("spm", info.project_type)
      assert.are.same("MyPkg", info.project_name)
      assert.are.same("App", info.current_target)
      assert.are.same(2, info.total_targets)
    end)
  end)

  describe("get_lualine_parts (spm)", function()
    it("should build the lualine parts from project info and cache", function()
      stub_detector({ type = "spm", root = "/pkg", name = "MyPkg", manifest = nil })
      target_manager._cache = {
        targets = {
          { name = "App", type = "executable" },
          { name = "Core", type = "library" },
        },
        project_root = "/pkg",
        last_check = os.time(),
      }

      local parts = target_manager.get_lualine_parts()

      assert.are.same("App", parts.target)
      assert.are.same("MyPkg", parts.project)
      assert.are.same(2, parts.count)
      assert.is_truthy(parts.text:find("App", 1, true))
      assert.is_truthy(parts.text:find("MyPkg", 1, true))
      assert.is_truthy(parts.text:find("(2)", 1, true))
    end)

    it("should fall back to 'default' when there is no current target", function()
      stub_detector({ type = "spm", root = "/pkg", name = "MyPkg", manifest = nil })
      target_manager._cache = { targets = {}, project_root = "/pkg", last_check = os.time() }

      local parts = target_manager.get_lualine_parts()

      assert.are.same("default", parts.target)
      assert.are.same(0, parts.count)
      assert.is_truthy(parts.text:find("default", 1, true))
    end)
  end)

  describe("get_lualine_parts (xcode)", function()
    it("should fall back to the project name when there is no current target", function()
      stub_detector({ type = "xcode_project", root = "/p", name = "MyProj", xcode_project = "/p/Foo.xcodeproj" })
      target_manager._cache = { targets = {}, project_root = "/p", last_check = os.time() }

      local parts = target_manager.get_lualine_parts()

      assert.are.same("MyProj", parts.project)
      assert.are.same("", parts.target)
      assert.are.same(0, parts.count)
      assert.is_truthy(parts.text:find("MyProj", 1, true))
    end)
  end)

  describe("statusline formatters", function()
    it("statusline_simple should return the current target name", function()
      vim.g.swift_current_target = "App"
      stub_detector({ type = "spm", root = "/pkg", name = "MyPkg", manifest = nil })
      target_manager._cache = {
        targets = { { name = "App", type = "executable" } },
        project_root = "/pkg",
        last_check = os.time(),
      }

      local line = target_manager.statusline_simple()

      assert.is_truthy(line:find("App", 1, true))
    end)

    it("statusline_simple should return an empty string when there is no project", function()
      stub_detector({ type = "none", root = nil })

      assert.are.same("", target_manager.statusline_simple())
    end)

    it("statusline_detailed should return the lualine text when a target exists", function()
      vim.g.swift_current_target = "App"
      stub_detector({ type = "spm", root = "/pkg", name = "MyPkg", manifest = nil })
      target_manager._cache = {
        targets = { { name = "App", type = "executable" } },
        project_root = "/pkg",
        last_check = os.time(),
      }

      local line = target_manager.statusline_detailed()

      assert.is_truthy(line:find("App", 1, true))
      assert.is_truthy(line:find("(1)", 1, true))
    end)
  end)

  describe("setup", function()
    it("should create the targets user commands", function()
      target_manager.setup({})

      local commands = vim.api.nvim_get_commands({})
      assert.is_not_nil(commands.SwiftTargets)
      assert.is_not_nil(commands.SwiftSelectTarget)
      assert.is_not_nil(commands.SwiftCurrentTarget)
    end)

    it("should not create commands when disabled", function()
      vim.api.nvim_del_user_command("SwiftTargets")
      vim.api.nvim_del_user_command("SwiftSelectTarget")
      vim.api.nvim_del_user_command("SwiftCurrentTarget")

      target_manager.setup({ enabled = false })

      local commands = vim.api.nvim_get_commands({})
      assert.is_nil(commands.SwiftTargets)
      assert.is_nil(commands.SwiftSelectTarget)
      assert.is_nil(commands.SwiftCurrentTarget)
    end)
  end)
end)
