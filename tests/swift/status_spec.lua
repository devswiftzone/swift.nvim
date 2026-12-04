local swift = require("swift")
local detector = require("swift.features.project_detector")
local tm = require("swift.features.target_manager")
local runner = require("swift.features.build_runner")
-- load before specs change the cwd: the test runtimepath entry is relative
require("swift.status")

describe("require('swift').status()", function()
  local old_cwd, root, orig_get_targets

  before_each(function()
    old_cwd = vim.fn.getcwd()
    root = vim.fn.resolve(vim.fn.tempname())
    vim.fn.mkdir(root, "p")
    vim.g.swift_current_target = nil
    vim.b.swift_current_target = nil
    detector.clear_cache()
    runner.reset_state()
    orig_get_targets = tm.get_targets
    tm.get_targets = function()
      return {
        { name = "App", type = "executable" },
        { name = "Core", type = "library" },
      }
    end
  end)

  after_each(function()
    tm.get_targets = orig_get_targets
    vim.g.swift_current_target = nil
    vim.cmd("silent! %bwipeout!")
    vim.api.nvim_set_current_dir(old_cwd)
    detector.clear_cache()
    vim.fn.delete(root, "rf")
  end)

  it("returns nil outside a Swift project", function()
    vim.api.nvim_set_current_dir(root)
    assert.is_nil(swift.status())
  end)

  it("returns project, target, build and diagnostics data", function()
    vim.fn.writefile({ "// swift-tools-version:5.9", 'let package = Package(name: "Demo")' }, root .. "/Package.swift")
    vim.api.nvim_set_current_dir(root)
    vim.g.swift_current_target = "Core"

    local bufnr = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_set_option_value("filetype", "swift", { buf = bufnr })
    local ns = vim.api.nvim_create_namespace("swift-status-spec")
    vim.diagnostic.set(ns, bufnr, {
      { lnum = 0, col = 0, message = "e1", severity = vim.diagnostic.severity.ERROR },
      { lnum = 0, col = 0, message = "e2", severity = vim.diagnostic.severity.ERROR },
      { lnum = 0, col = 0, message = "w1", severity = vim.diagnostic.severity.WARN },
    })

    local status = swift.status()

    assert.are.same({ name = "Demo", type = "spm", root = root }, status.project)
    assert.are.same({ name = "Core", type = "library", selected = true, count = 2 }, status.target)
    assert.are.equal("idle", status.build.status)
    assert.are.equal(0, status.build.errors)
    assert.are.same({ errors = 2, warnings = 1 }, status.diagnostics)
  end)

  it("reports the default target as not selected", function()
    vim.fn.writefile({ 'let package = Package(name: "Demo")' }, root .. "/Package.swift")
    vim.api.nvim_set_current_dir(root)
    local status = swift.status()
    assert.are.same({ name = "App", type = "executable", selected = false, count = 2 }, status.target)
  end)

  it("fires User SwiftStatusChanged when the target changes", function()
    local fired = 0
    local id = vim.api.nvim_create_autocmd("User", {
      pattern = "SwiftStatusChanged",
      callback = function()
        fired = fired + 1
      end,
    })
    tm.set_current_target("Core")
    vim.api.nvim_del_autocmd(id)
    assert.are.equal(1, fired)
  end)

  it("removes the old formatted statusline helpers", function()
    assert.is_nil(tm.get_statusline_info)
    assert.is_nil(tm.get_lualine_parts)
    assert.is_nil(tm.statusline_simple)
    assert.is_nil(tm.statusline_detailed)
  end)
end)
