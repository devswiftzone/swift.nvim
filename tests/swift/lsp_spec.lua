local lsp = require("swift.features.lsp")

local function make_project(with_package)
  local root = vim.fn.resolve(vim.fn.tempname())
  vim.fn.mkdir(root .. "/Sources/App", "p")
  if with_package then
    vim.fn.writefile({ "// swift-tools-version:5.9" }, root .. "/Package.swift")
  end
  local file = root .. "/Sources/App/main.swift"
  vim.fn.writefile({ "print(1)" }, file)
  return root, file
end

describe("LSP root_dir", function()
  local old_cwd

  before_each(function()
    old_cwd = vim.fn.getcwd()
    lsp.setup({ auto_setup = false })
  end)

  after_each(function()
    vim.api.nvim_set_current_dir(old_cwd)
  end)

  it("uses the (bufnr, on_dir) signature on Neovim 0.11+ and finds Package.swift", function()
    if vim.fn.has("nvim-0.11") == 0 then
      return
    end
    local root, file = make_project(true)
    vim.api.nvim_set_current_dir(vim.fn.tempname():match("(.*)/") or "/")
    local bufnr = vim.fn.bufadd(file)

    local got
    lsp.get_root_dir()(bufnr, function(dir)
      got = dir
    end)

    assert.are.equal(root, got)
    vim.api.nvim_buf_delete(bufnr, { force = true })
    vim.fn.delete(root, "rf")
  end)

  it("falls back to the file's directory when no project marker exists", function()
    if vim.fn.has("nvim-0.11") == 0 then
      return
    end
    local root, file = make_project(false)
    vim.api.nvim_set_current_dir(root)
    local bufnr = vim.fn.bufadd(file)

    local got
    lsp.get_root_dir()(bufnr, function(dir)
      got = dir
    end)

    assert.are.equal(root .. "/Sources/App", got)
    vim.api.nvim_buf_delete(bufnr, { force = true })
    vim.fn.delete(root, "rf")
  end)

  it("find_root resolves a path to its project root", function()
    local root, file = make_project(true)
    assert.are.equal(root, lsp.find_root(file))
    vim.fn.delete(root, "rf")
  end)

  it("find_root works without vim.fs.root (Neovim < 0.10)", function()
    local root, file = make_project(true)
    local orig = vim.fs.root
    vim.fs.root = nil
    local ok, got = pcall(lsp.find_root, file)
    vim.fs.root = orig
    assert.is_true(ok, got)
    assert.are.equal(root, got)
    vim.fn.delete(root, "rf")
  end)

  it("keeps a user-provided root_dir untouched", function()
    local custom = function() end
    lsp.setup({ auto_setup = false, root_dir = custom })
    assert.are.equal(custom, lsp.get_root_dir())
  end)
end)
