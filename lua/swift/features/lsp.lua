local M = {}

local config = {}
local lsp_setup_done = false

function M.setup(opts)
  config = vim.tbl_deep_extend("force", {
    auto_setup = true, -- Automatically setup LSP
    sourcekit_path = nil, -- Auto-detect if nil
    inlay_hints = true, -- Enable inlay hints
    semantic_tokens = true, -- Enable semantic tokens
    on_attach = nil, -- Custom on_attach function
    capabilities = nil, -- Custom capabilities
    cmd = nil, -- Custom command (auto-detected if nil)
    root_dir = nil, -- Custom root_dir function
    filetypes = { "swift" },
    settings = {},
  }, opts or {})

  if config.auto_setup then
    M.setup_lsp()
  end
end

-- Find sourcekit-lsp executable
function M.find_sourcekit_lsp()
  if config.sourcekit_path then
    return config.sourcekit_path
  end

  -- Try common locations
  local possible_paths = {
    vim.fn.exepath("sourcekit-lsp"),
    "/usr/bin/sourcekit-lsp",
    "/usr/local/bin/sourcekit-lsp",
    "/opt/homebrew/bin/sourcekit-lsp",
  }

  -- Try Xcode toolchain
  if vim.fn.has("mac") == 1 then
    local xcrun_path = vim.system({ "xcrun", "--find", "sourcekit-lsp" }, { text = true, timeout = 3000 }):wait().stdout
      or ""
    xcrun_path = xcrun_path:gsub("\n", "")
    if xcrun_path ~= "" and vim.fn.executable(xcrun_path) == 1 then
      table.insert(possible_paths, 1, xcrun_path)
    end
  end

  for _, path in ipairs(possible_paths) do
    if path ~= "" and vim.fn.executable(path) == 1 then
      return path
    end
  end

  return nil
end

-- Check if sourcekit-lsp is available
function M.is_available()
  return M.find_sourcekit_lsp() ~= nil
end

local function is_project_marker(name)
  return name == "Package.swift" or name:match("%.xcodeproj$") ~= nil or name:match("%.xcworkspace$") ~= nil
end

-- Nearest directory at or above `path` holding an entry for which
-- `predicate(name)` is true. vim.fs.root needs Neovim 0.10; this works on 0.8.
local function find_upward(path, predicate)
  if not path or path == "" then
    return nil
  end
  local dir = vim.fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)
  local dirs = { dir }
  for parent in vim.fs.parents(dir) do
    table.insert(dirs, parent)
  end
  for _, d in ipairs(dirs) do
    local handle = vim.loop.fs_scandir(d)
    while handle do
      local name = vim.loop.fs_scandir_next(handle)
      if not name then
        break
      end
      if predicate(name) then
        return d
      end
    end
  end
  return nil
end

-- Project root for a file path: nearest Package.swift / .xcodeproj /
-- .xcworkspace, then the project detector's root, then the nearest .git.
-- Returns nil when nothing matches.
function M.find_root(path)
  local root = find_upward(path, is_project_marker)
  if root then
    return root
  end

  local detector_ok, detector = pcall(require, "swift.features.project_detector")
  if detector_ok then
    root = detector.get_project_root()
    if root then
      return root
    end
  end

  return find_upward(path, function(name)
    return name == ".git"
  end)
end

-- root_dir in the shape the active LSP API expects. A user-provided
-- `root_dir` is passed through untouched.
--   Neovim 0.11+ (vim.lsp.config): root_dir(bufnr, on_dir)
--   nvim-lspconfig fallback:        root_dir(fname) -> string|nil
function M.get_root_dir()
  if config.root_dir then
    return config.root_dir
  end

  if vim.fn.has("nvim-0.11") == 1 then
    return function(bufnr, on_dir)
      local fname = vim.api.nvim_buf_get_name(bufnr)
      on_dir(M.find_root(fname) or vim.fs.dirname(fname))
    end
  end

  return function(fname)
    return M.find_root(fname)
  end
end

-- Default on_attach function
function M.default_on_attach(client, bufnr)
  -- Enable completion triggered by <c-x><c-o>
  vim.api.nvim_set_option_value("omnifunc", "v:lua.vim.lsp.omnifunc", { buf = bufnr })

  -- Mappings
  local opts = { noremap = true, silent = true, buffer = bufnr }

  -- Go to definition/declaration
  vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
  vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)

  -- Hover documentation
  vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)

  -- Implementation/references
  vim.keymap.set("n", "gi", vim.lsp.buf.implementation, opts)
  vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)

  -- Signature help
  vim.keymap.set("n", "<C-k>", vim.lsp.buf.signature_help, opts)

  -- Code actions
  vim.keymap.set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, opts)

  -- Rename
  vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)

  -- Format
  vim.keymap.set("n", "<leader>f", function()
    vim.lsp.buf.format({ async = true })
  end, opts)

  -- Diagnostics (vim.diagnostic.jump requires 0.11+, goto_prev/goto_next deprecated there)
  if vim.fn.has("nvim-0.11") == 1 then
    vim.keymap.set("n", "[d", function()
      vim.diagnostic.jump({ count = -1, float = true })
    end, opts)
    vim.keymap.set("n", "]d", function()
      vim.diagnostic.jump({ count = 1, float = true })
    end, opts)
  else
    vim.keymap.set("n", "[d", vim.diagnostic.goto_prev, opts)
    vim.keymap.set("n", "]d", vim.diagnostic.goto_next, opts)
  end
  vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, opts)
  vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, opts)

  -- Inlay hints (requires Neovim 0.10+)
  if config.inlay_hints and client.server_capabilities.inlayHintProvider then
    if vim.fn.has("nvim-0.10") == 1 and vim.lsp.inlay_hint then
      vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
    end
  end

  -- Semantic tokens (enabled by default in Neovim 0.9+)
  if config.semantic_tokens and client.server_capabilities.semanticTokensProvider then
    -- Semantic tokens are handled automatically by Neovim
  end

  -- Toggle inlay hints command (buffer-local)
  vim.api.nvim_buf_create_user_command(bufnr, "SwiftToggleInlayHints", function()
    M.toggle_inlay_hints(bufnr)
  end, { desc = "Toggle Swift inlay hints" })

  -- Call user's on_attach if provided
  if config.on_attach then
    config.on_attach(client, bufnr)
  end
end

-- Get capabilities
function M.get_capabilities()
  if config.capabilities then
    return config.capabilities
  end

  local capabilities = vim.lsp.protocol.make_client_capabilities()

  -- Add completion capabilities if nvim-cmp is available
  local cmp_ok, cmp_lsp = pcall(require, "cmp_nvim_lsp")
  if cmp_ok then
    capabilities = cmp_lsp.default_capabilities(capabilities)
  end

  return capabilities
end

-- Setup LSP with lspconfig
function M.setup_lsp()
  if lsp_setup_done then
    return
  end

  local sourcekit_path = M.find_sourcekit_lsp()
  if not sourcekit_path then
    vim.notify(
      "sourcekit-lsp not found. Please install Swift toolchain.",
      vim.log.levels.WARN,
      { title = "swift.nvim" }
    )
    return
  end

  local cmd = config.cmd or { sourcekit_path }

  local lsp_config = {
    cmd = cmd,
    filetypes = config.filetypes,
    root_dir = M.get_root_dir(),
    on_attach = M.default_on_attach,
    capabilities = M.get_capabilities(),
    settings = config.settings,
  }

  -- Neovim 0.11+ has native LSP configuration (lspconfig framework is deprecated)
  if vim.fn.has("nvim-0.11") == 1 then
    vim.lsp.config["sourcekit"] = lsp_config
    vim.lsp.enable("sourcekit")
  else
    -- Fallback: nvim-lspconfig (deprecated on 0.11+)
    local lspconfig_ok, lspconfig = pcall(require, "lspconfig")
    if not lspconfig_ok then
      vim.notify(
        "nvim-lspconfig not found. Please install it for LSP support.",
        vim.log.levels.WARN,
        { title = "swift.nvim" }
      )
      return
    end

    lspconfig.sourcekit.setup(lsp_config)
  end

  lsp_setup_done = true

  vim.notify("sourcekit-lsp configured successfully", vim.log.levels.INFO, { title = "swift.nvim" })
end

-- Manual LSP setup (if auto_setup is disabled)
function M.get_lsp_config()
  return {
    cmd = config.cmd or { M.find_sourcekit_lsp() },
    filetypes = config.filetypes,
    root_dir = M.get_root_dir(),
    on_attach = M.default_on_attach,
    capabilities = M.get_capabilities(),
    settings = config.settings,
  }
end

-- Toggle inlay hints for a buffer
function M.toggle_inlay_hints(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()

  if vim.fn.has("nvim-0.10") == 0 or not vim.lsp.inlay_hint then
    vim.notify("Inlay hints require Neovim 0.10+", vim.log.levels.WARN, { title = "swift.nvim" })
    return
  end

  local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
  vim.lsp.inlay_hint.enable(not enabled, { bufnr = bufnr })

  local state = not enabled and "enabled" or "disabled"
  vim.notify("Inlay hints " .. state, vim.log.levels.INFO, { title = "swift.nvim" })
end

-- Restart LSP server
function M.restart()
  vim.cmd("LspRestart sourcekit")
end

-- Get LSP client info
function M.get_client()
  local get_clients = vim.lsp.get_clients or vim.lsp.get_active_clients
  local clients = get_clients({ name = "sourcekit" })
  return clients[1]
end

-- Check LSP status
function M.status()
  local client = M.get_client()
  if client then
    return {
      active = true,
      name = client.name,
      cmd = client.config.cmd,
      root_dir = client.config.root_dir,
      capabilities = client.server_capabilities,
    }
  else
    return {
      active = false,
      sourcekit_available = M.is_available(),
      sourcekit_path = M.find_sourcekit_lsp(),
    }
  end
end

return M
