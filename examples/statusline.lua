-- Statusline and keymap examples for swift.nvim
--
-- require("swift").status() returns plain data (no formatting, no icons) or
-- nil outside a Swift project:
--
-- {
--   project = { name = "Demo", type = "spm", root = "/path/to/Demo" },
--   target = { name = "App", type = "executable", selected = true, count = 3 },
--   build = { status = "failed", kind = "build", target = "App", command = "...",
--             exit_code = 1, errors = 2, warnings = 1, duration = 4.2 },
--   diagnostics = { errors = 1, warnings = 0 }, -- LSP, open Swift buffers
-- }
--
-- project.type: spm | xcode_project | xcode_workspace
-- target.type: executable | library | test | xcode_scheme | xcode_target | unknown
-- target.selected: false when the target is the default (first executable)
-- build.status: idle | running | success | failed
-- build.kind: build | run | test | clean
--
-- `build` counts come from the last command's output and cover the whole
-- project; `diagnostics` come from the LSP and only cover open buffers.
-- Redraw on `User SwiftStatusChanged` and `DiagnosticChanged`.

-- ============================================================================
-- lualine
-- ============================================================================

local function swift_lualine()
  local s = require("swift").status()
  if not s then
    return ""
  end
  local parts = { s.project.name or "Swift" }
  if s.target then
    table.insert(parts, s.target.name)
  end
  if s.build.status == "running" then
    table.insert(parts, s.build.kind .. "…")
  elseif s.build.errors > 0 then
    table.insert(parts, "E" .. s.build.errors)
  end
  return table.concat(parts, "  ")
end

-- require("lualine").setup({
--   sections = { lualine_x = { swift_lualine, "filetype" } },
-- })

-- lualine refreshes on a timer; force a redraw when the status changes:
vim.api.nvim_create_autocmd("User", {
  pattern = "SwiftStatusChanged",
  callback = function()
    pcall(function()
      require("lualine").refresh()
    end)
  end,
})

-- ============================================================================
-- mini.statusline
-- ============================================================================

local function swift_section()
  local s = require("swift").status()
  if not s or not s.target then
    return ""
  end
  local errors = s.diagnostics.errors + s.build.errors
  return errors > 0 and string.format("%s E%d", s.target.name, errors) or s.target.name
end

-- require("mini.statusline").setup({
--   content = {
--     active = function()
--       local mode, mode_hl = MiniStatusline.section_mode({ trunc_width = 120 })
--       return MiniStatusline.combine_groups({
--         { hl = mode_hl, strings = { mode } },
--         "%=",
--         { hl = "MiniStatuslineFileinfo", strings = { swift_section() } },
--       })
--     end,
--   },
-- })

-- ============================================================================
-- Native 'statusline'
-- ============================================================================

function _G.swift_statusline()
  local s = require("swift").status()
  if not s or not s.target then
    return ""
  end
  return string.format("%s [%s] %d/%d", s.target.name, s.build.status, s.build.errors, s.diagnostics.errors)
end

-- vim.o.statusline = "%f %m%=%{v:lua.swift_statusline()} %l:%c"

vim.api.nvim_create_autocmd("User", {
  pattern = "SwiftStatusChanged",
  command = "redrawstatus",
})
vim.api.nvim_create_autocmd("DiagnosticChanged", { command = "redrawstatus" })

-- ============================================================================
-- Keymaps that act on the selected target
-- ============================================================================
-- :SwiftSelectTarget picks the target. :SwiftBuild builds only that target
-- (the whole package when none is selected), :SwiftRun runs it when it is
-- executable, :SwiftClean cleans the build artifacts.

vim.keymap.set("n", "<leader>st", "<cmd>SwiftSelectTarget<cr>", { desc = "Swift: select target" })
vim.keymap.set("n", "<leader>sb", "<cmd>SwiftBuild<cr>", { desc = "Swift: build target" })
vim.keymap.set("n", "<leader>sr", "<cmd>SwiftRun<cr>", { desc = "Swift: run target" })
vim.keymap.set("n", "<leader>sc", "<cmd>SwiftClean<cr>", { desc = "Swift: clean" })

-- Use the data directly, e.g. to build and run only when the build passes:
vim.keymap.set("n", "<leader>sR", function()
  local s = require("swift").status()
  -- :SwiftBuild only runs in Swift packages; otherwise no event would come
  if not s or s.project.type ~= "spm" or not s.target or s.target.type ~= "executable" then
    vim.notify("Select an executable target of a Swift package first", vim.log.levels.WARN)
    return
  end
  vim.cmd("SwiftBuild")
  local id
  id = vim.api.nvim_create_autocmd("User", {
    pattern = "SwiftStatusChanged",
    callback = function()
      local st = require("swift").status() -- nil if the cwd changed meanwhile
      local b = st and st.build
      if b and b.kind == "build" and b.status ~= "running" then
        vim.api.nvim_del_autocmd(id)
        if b.status == "success" then
          vim.cmd("SwiftRun")
        end
      end
    end,
  })
end, { desc = "Swift: build and run target" })
