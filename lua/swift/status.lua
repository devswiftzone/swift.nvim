-- Plain data for statuslines and keymaps. No formatting, no icons: build any
-- statusline (lualine, mini.statusline, heirline, 'statusline') from it.
--
-- Redraw on `User SwiftStatusChanged` (target selected, build/run/test/clean
-- started or finished) and on `DiagnosticChanged` (LSP counts).
local M = {}

M.EVENT = "SwiftStatusChanged"

-- Fire `User SwiftStatusChanged`. A failing listener is reported, never
-- allowed to abort the build/run/selection that fired the event.
function M.changed()
  local ok, err = pcall(vim.api.nvim_exec_autocmds, "User", { pattern = M.EVENT, modeline = false })
  if not ok then
    vim.notify("SwiftStatusChanged listener failed: " .. tostring(err), vim.log.levels.WARN, { title = "swift.nvim" })
  end
end

local function require_feature(name)
  local ok, mod = pcall(require, "swift.features." .. name)
  return ok and mod or nil
end

-- LSP diagnostic counts over every loaded Swift buffer (open files only).
local function diagnostic_counts()
  local counts = { errors = 0, warnings = 0 }
  for _, d in ipairs(vim.diagnostic.get(nil)) do
    if vim.api.nvim_buf_is_valid(d.bufnr) and vim.bo[d.bufnr].filetype == "swift" then
      if d.severity == vim.diagnostic.severity.ERROR then
        counts.errors = counts.errors + 1
      elseif d.severity == vim.diagnostic.severity.WARN then
        counts.warnings = counts.warnings + 1
      end
    end
  end
  return counts
end

-- Returns nil outside a Swift project, otherwise:
-- {
--   project = { name, type, root },          -- type: spm | xcode_project | xcode_workspace
--   target = { name, type, selected, count } -- nil when the project has no targets;
--                                             -- selected = picked with :SwiftSelectTarget
--   build = { status, kind, target, command, exit_code, errors, warnings, duration },
--                                             -- last build/run/test/clean, whole project
--   diagnostics = { errors, warnings },       -- LSP, open Swift buffers
-- }
function M.get()
  local detector = require_feature("project_detector")
  if not detector then
    return nil
  end
  local info = detector.get_project_info()
  if not info or info.type == "none" then
    return nil
  end

  local target
  local tm = require_feature("target_manager")
  if tm then
    local current = tm.get_current_target_info()
    if current then
      target = {
        name = current.name,
        type = current.type,
        selected = current.selected,
        count = #tm.get_targets(),
      }
    end
  end

  local runner = require_feature("build_runner")

  return {
    project = { name = info.name, type = info.type, root = info.root },
    target = target,
    build = runner and runner.get_state() or nil,
    diagnostics = diagnostic_counts(),
  }
end

return M
