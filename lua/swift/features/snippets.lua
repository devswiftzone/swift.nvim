-- Swift snippets.
--
-- Snippets live in `snippets/swift.json` (VSCode snippet format) and are
-- declared in the plugin's `package.json`. Engines that load VSCode-format
-- snippets from the runtimepath pick them up without plugin-specific code:
-- mini.snippets (`gen_loader.from_lang()`) and LuaSnip
-- (`require("luasnip.loaders.from_vscode").lazy_load()`).
-- To add a snippet, add an entry to that file.
local M = {}

local function plugin_root()
  local source = debug.getinfo(1, "S").source:sub(2)
  -- <root>/lua/swift/features/snippets.lua
  return vim.fn.fnamemodify(source, ":p:h:h:h:h")
end

-- Absolute path of the bundled snippet file.
function M.get_snippet_file()
  return plugin_root() .. "/snippets/swift.json"
end

local cache

-- Returns every bundled snippet as plain data, sorted by prefix:
-- { name = string, prefix = string, body = string, description = string }
-- `body` joins multi-line bodies with "\n" and keeps LSP placeholders ($1, ${1:x}, $0).
function M.get_snippets()
  if cache then
    return cache
  end

  local fd = io.open(M.get_snippet_file(), "r")
  if not fd then
    return {}
  end
  local ok, data = pcall(vim.json.decode, fd:read("*a"))
  fd:close()
  if not ok or type(data) ~= "table" then
    return {}
  end

  local list = {}
  for name, snip in pairs(data) do
    local body = type(snip.body) == "table" and table.concat(snip.body, "\n") or snip.body
    table.insert(list, {
      name = name,
      prefix = snip.prefix,
      body = body,
      description = snip.description or name,
    })
  end
  table.sort(list, function(a, b)
    return a.prefix < b.prefix
  end)

  cache = list
  return list
end

local categories = {
  { "Structures", { "^struct", "^class", "^enum", "^protocol", "^extension", "^actor" } },
  { "Functions", { "^func", "^init", "^deinit" } },
  { "Properties", { "^let", "^var", "^lazy", "^computed", "set$", "^@" } },
  { "Control Flow", { "^if", "^guard", "^switch", "^for", "^while" } },
  { "Error Handling", { "^try", "^dotry", "^throw" } },
  { "Async/Await", { "^async", "^await", "^task" } },
  { "SwiftUI", { "^view", "^preview" } },
  { "Testing", { "^test" } },
}

local function category_of(snip)
  for _, cat in ipairs(categories) do
    for _, pattern in ipairs(cat[2]) do
      if snip.prefix:match(pattern) then
        return cat[1]
      end
    end
  end
  if snip.name:match("SwiftUI") then
    return "SwiftUI"
  end
  return "Other"
end

-- Print the bundled snippets grouped by category.
function M.list_snippets()
  local snippets = M.get_snippets()
  local grouped = {}
  for _, snip in ipairs(snippets) do
    local cat = category_of(snip)
    grouped[cat] = grouped[cat] or {}
    table.insert(grouped[cat], snip)
  end

  local lines = { "Swift Snippets:" }
  local order = vim.tbl_map(function(c)
    return c[1]
  end, categories)
  table.insert(order, "Other")
  for _, cat in ipairs(order) do
    if grouped[cat] then
      table.insert(lines, "")
      table.insert(lines, cat .. ":")
      for _, snip in ipairs(grouped[cat]) do
        table.insert(lines, string.format("  %-20s - %s", snip.prefix, snip.description))
      end
    end
  end
  table.insert(lines, "")
  table.insert(lines, string.format("Total: %d snippets (%s)", #snippets, M.get_snippet_file()))
  print(table.concat(lines, "\n"))
end

function M.setup_commands()
  vim.api.nvim_create_user_command("SwiftSnippets", function()
    M.list_snippets()
  end, { desc = "List Swift snippets" })
end

function M.setup(opts)
  opts = opts or {}
  if opts.enabled == false then
    return
  end
  M.setup_commands()
end

return M
