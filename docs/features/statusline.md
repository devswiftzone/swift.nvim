# Statusline

`require("swift").status()` returns plain data, with no formatting or icons,
so any statusline (lualine, mini.statusline, heirline, the native
`'statusline'`) or keymap can use it. It returns `nil` outside a Swift
project.

## Data

```lua
{
  project = { name = "Demo", type = "spm", root = "/path/to/Demo" },
  target = { name = "App", type = "executable", selected = true, count = 3 },
  build = {
    status = "failed", kind = "build", target = "App", command = "swift build -c debug --target App",
    exit_code = 1, errors = 2, warnings = 1, duration = 4.2,
  },
  diagnostics = { errors = 1, warnings = 0 },
}
```

| Field | Values |
|-------|--------|
| `project.type` | `spm`, `xcode_project` or `xcode_workspace` |
| `target` | `nil` when the project has no targets |
| `target.type` | `executable`, `library`, `test`, `xcode_scheme`, `xcode_target` or `unknown` |
| `target.selected` | `true` when picked with `:SwiftSelectTarget`; `false` for the default target |
| `target.count` | Number of targets in the project |
| `build.status` | `idle`, `running`, `success` or `failed` |
| `build.kind` | `build`, `run`, `test` or `clean`; `nil` before the first command |
| `build.target` | Target the command acted on; `nil` for the whole package |
| `build.errors`, `build.warnings` | Unique errors and warnings in the last command's output (whole project) |
| `build.duration` | Seconds; `nil` while running |
| `diagnostics` | LSP errors and warnings in open Swift buffers only |

## When to redraw

`User SwiftStatusChanged` fires when a target is selected, when the target
list is refreshed, and when a build, run, test or clean starts or finishes.
LSP counts change with `DiagnosticChanged`. Redraw on both:

```lua
vim.api.nvim_create_autocmd("User", { pattern = "SwiftStatusChanged", command = "redrawstatus" })
vim.api.nvim_create_autocmd("DiagnosticChanged", { command = "redrawstatus" })
```

In Swift packages `status()` does not wait on `swift package dump-package`
(targets refresh in the background), so it can be called on every redraw.

## Examples

### mini.statusline

```lua
local function swift_section()
  local s = require("swift").status()
  if not s or not s.target then
    return ""
  end
  local errors = s.diagnostics.errors + s.build.errors
  return errors > 0 and string.format("%s E%d", s.target.name, errors) or s.target.name
end

require("mini.statusline").setup({
  content = {
    active = function()
      local mode, mode_hl = MiniStatusline.section_mode({ trunc_width = 120 })
      return MiniStatusline.combine_groups({
        { hl = mode_hl, strings = { mode } },
        "%=",
        { hl = "MiniStatuslineFileinfo", strings = { swift_section() } },
      })
    end,
  },
})
```

### lualine

```lua
local function swift_lualine()
  local s = require("swift").status()
  if not s then
    return ""
  end
  local parts = { s.project.name }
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

require("lualine").setup({
  sections = { lualine_x = { swift_lualine, "filetype" } },
})

-- lualine refreshes on a timer; refresh it when the status changes
vim.api.nvim_create_autocmd("User", {
  pattern = "SwiftStatusChanged",
  callback = function()
    require("lualine").refresh()
  end,
})
```

### Native statusline

```lua
function _G.swift_statusline()
  local s = require("swift").status()
  if not s or not s.target then
    return ""
  end
  return string.format("%s [%s] %d/%d", s.target.name, s.build.status, s.build.errors, s.diagnostics.errors)
end

vim.o.statusline = "%f %m%=%{v:lua.swift_statusline()} %l:%c"
```

More recipes, including a keymap that runs the target only when its build
passes, are in
[`examples/statusline.lua`](https://github.com/devswiftzone/swift.nvim/blob/main/examples/statusline.lua).
