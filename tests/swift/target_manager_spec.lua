local tm = require("swift.features.target_manager")
local detector = require("swift.features.project_detector")
-- load before specs change the cwd: the test runtimepath entry is relative
require("swift.status")

describe("target_manager.get_targets", function()
  local old_cwd, root

  before_each(function()
    old_cwd = vim.fn.getcwd()
    root = vim.fn.resolve(vim.fn.tempname())
    vim.fn.mkdir(root .. "/Sources/Fresh", "p")
    vim.fn.writefile({
      "// swift-tools-version:5.9",
      "import PackageDescription",
      'let package = Package(name: "Demo", targets: [',
      '    .executableTarget(name: "Fresh"),',
      "])",
    }, root .. "/Package.swift")
    vim.fn.writefile({ "print(1)" }, root .. "/Sources/Fresh/main.swift")
    vim.api.nvim_set_current_dir(root)
    detector.clear_cache()
  end)

  after_each(function()
    vim.api.nvim_set_current_dir(old_cwd)
    detector.clear_cache()
    tm._cache = { targets = nil, project_root = nil, last_check = 0 }
    vim.fn.delete(root, "rf")
  end)

  it("parses swift package dump-package JSON", function()
    local targets = tm.parse_dump_package(vim.json.encode({
      targets = {
        { name = "App", type = "executable" },
        { name = "Core", type = "regular" },
        { name = "CoreTests", type = "test" },
      },
    }))
    assert.are.same({
      { name = "App", type = "executable" },
      { name = "Core", type = "library" },
      { name = "CoreTests", type = "test" },
    }, targets)
    assert.is_nil(tm.parse_dump_package("not json"))
  end)

  it("answers from Package.swift without waiting on a slow swift on the first call", function()
    -- a swift that hangs, like dump-package waiting on a .build lock held by
    -- a running build or sourcekit-lsp's index build
    local bin = vim.fn.tempname()
    vim.fn.mkdir(bin, "p")
    vim.fn.writefile({ "#!/bin/sh", "sleep 3" }, bin .. "/swift")
    vim.fn.setfperm(bin .. "/swift", "rwxr-xr-x")
    local old_path = vim.env.PATH
    vim.env.PATH = bin .. ":" .. old_path

    local start = vim.uv.hrtime()
    local ok, got = pcall(tm.get_targets)
    local elapsed_ms = (vim.uv.hrtime() - start) / 1e6
    vim.env.PATH = old_path
    vim.fn.delete(bin, "rf")

    assert.is_true(ok, got)
    assert.is_true(elapsed_ms < 500, "get_targets blocked for " .. elapsed_ms .. " ms")
    assert.are.same({ { name = "Fresh", type = "executable" } }, got)
  end)

  it("returns stale targets without blocking and refreshes them in the background", function()
    local stale = { { name = "Old", type = "library" } }
    tm._cache = { targets = stale, project_root = root, last_check = 0 }

    local fired = false
    local id = vim.api.nvim_create_autocmd("User", {
      pattern = "SwiftStatusChanged",
      callback = function()
        fired = true
      end,
    })

    local start = vim.uv.hrtime()
    local got = tm.get_targets()
    local elapsed_ms = (vim.uv.hrtime() - start) / 1e6

    assert.are.equal(stale, got)
    assert.is_true(elapsed_ms < 100, "get_targets blocked for " .. elapsed_ms .. " ms")

    vim.wait(15000, function()
      return fired
    end, 50)
    vim.api.nvim_del_autocmd(id)

    assert.is_true(fired)
    assert.are.same({ { name = "Fresh", type = "executable" } }, tm.get_targets())
  end)
end)
