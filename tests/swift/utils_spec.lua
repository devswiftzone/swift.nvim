local utils = require("swift.core.utils")
local detector = require("swift.features.project_detector")

-- Fail instead of hanging when a walk up the tree never ends
local function with_step_limit(fn)
  local orig = vim.fn.fnamemodify
  local calls = 0
  vim.fn.fnamemodify = function(...)
    calls = calls + 1
    if calls > 1000 then
      error("walked up the tree more than 1000 times")
    end
    return orig(...)
  end
  local ok, res = pcall(fn)
  vim.fn.fnamemodify = orig
  return ok, res
end

describe("walking up from non-file paths", function()
  it("find_file_upwards ends for a relative path", function()
    local ok, res = with_step_limit(function()
      return utils.find_file_upwards("Package.swift", "no/such/dir")
    end)
    assert.is_true(ok, res)
    assert.is_nil(res)
  end)

  it("find_file_upwards ends for a term:// buffer name", function()
    local ok, res = with_step_limit(function()
      return utils.find_file_upwards("Package.swift", "term://~/repos//123:tv files")
    end)
    assert.is_true(ok, res)
    assert.is_nil(res)
  end)

  it("still finds a file in a parent directory", function()
    local root = vim.fn.resolve(vim.fn.tempname())
    vim.fn.mkdir(root .. "/Sources/App", "p")
    vim.fn.writefile({ "// swift-tools-version:5.9" }, root .. "/Package.swift")
    assert.are.equal(root .. "/Package.swift", utils.find_file_upwards("Package.swift", root .. "/Sources/App"))
    vim.fn.delete(root, "rf")
  end)

  it("uses the cwd for a terminal buffer", function()
    local bufnr = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_name(bufnr, "term://~/repos//123:tv files")
    vim.api.nvim_set_current_buf(bufnr)
    assert.are.equal(vim.fn.getcwd(), utils.get_buffer_dir())
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("detects no project from a terminal window without hanging", function()
    local bufnr = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_name(bufnr, "term://~/repos//124:tv files")
    vim.api.nvim_set_current_buf(bufnr)
    detector.clear_cache()
    local ok, res = with_step_limit(function()
      return detector.get_project_info()
    end)
    vim.api.nvim_buf_delete(bufnr, { force = true })
    assert.is_true(ok, res)
  end)
end)
