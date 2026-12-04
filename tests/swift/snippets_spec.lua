local function read_json(path)
  local fd = assert(io.open(path, "r"), "missing file: " .. path)
  local data = fd:read("*a")
  fd:close()
  return vim.json.decode(data)
end

describe("Snippets (engine-agnostic)", function()
  it("ships snippets/swift.json in VSCode format with unique prefixes", function()
    local data = read_json("snippets/swift.json")
    local seen, count = {}, 0
    for name, snip in pairs(data) do
      count = count + 1
      assert.is_string(snip.prefix, name .. " has no prefix")
      assert.is_truthy(type(snip.body) == "string" or type(snip.body) == "table", name .. " has no body")
      assert.is_string(snip.description, name .. " has no description")
      assert.is_nil(seen[snip.prefix], "duplicate prefix: " .. snip.prefix)
      seen[snip.prefix] = true
    end
    assert.are.equal(50, count)
  end)

  it("declares the snippet file in package.json contributes", function()
    local pkg = read_json("package.json")
    local entry = pkg.contributes.snippets[1]
    assert.are.same({ "swift" }, entry.language)
    assert.are.equal("./snippets/swift.json", entry.path)
  end)

  it("exposes the snippets as data through the feature module", function()
    local snippets = require("swift.features.snippets")
    local list = snippets.get_snippets()
    assert.are.equal(50, #list)
    local by_prefix = {}
    for _, s in ipairs(list) do
      by_prefix[s.prefix] = s
    end
    assert.are.equal("// TODO: ${1:Task}", by_prefix.todo.body)
    assert.are.equal("struct ${1:Name} {\n\t$0\n}", by_prefix.struct.body)
  end)

  it("has no LuaSnip integration left", function()
    local snippets = require("swift.features.snippets")
    assert.is_nil(snippets.is_luasnip_available)
    assert.is_nil(snippets.load_snippets)
    assert.is_false(pcall(require, "swift.snippets"))
  end)
end)
