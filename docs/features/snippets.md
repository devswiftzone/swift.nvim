# Snippets

swift.nvim ships 50 Swift snippets in
[`snippets/swift.json`](../../snippets/swift.json), in the VSCode snippet
format, and declares them in the plugin's `package.json`. The plugin does not
depend on a snippet engine: any engine that loads VSCode-format snippets from
the runtimepath picks them up.

## Load the snippets

### mini.snippets

`gen_loader.from_lang()` reads `snippets/swift.json` from every runtimepath
entry, so no extra setup is needed:

```lua
local snippets = require("mini.snippets")
snippets.setup({
  snippets = { snippets.gen_loader.from_lang() },
})
```

### LuaSnip

The VSCode loader reads every `package.json` on the runtimepath:

```lua
require("luasnip.loaders.from_vscode").lazy_load()
```

### blink.cmp and nvim-cmp

Both complete snippets through an engine: use blink.cmp's `mini_snippets` or
`luasnip` preset, or nvim-cmp with the source of the engine you chose above.

## Use them

Type a prefix and expand it with your engine's key. For example `iflet`
expands to:

```swift
if let value = optional {
    // cursor ends here
}
```

and `view` to:

```swift
struct ViewName: View {
    var body: some View {
        Text("Hello, World!")
    }
}
```

`:SwiftSnippets` prints the list below, grouped by category.

## Read the snippets from Lua

`require("swift.features.snippets").get_snippets()` returns every snippet as
data (`name`, `prefix`, `body`, `description`), sorted by prefix. `body` keeps
the LSP placeholders (`$1`, `${1:name}`, `$0`), so you can pass it to any
engine or to `vim.snippet.expand()`.
`require("swift.features.snippets").get_snippet_file()` returns the file's
absolute path.

## Add a snippet

Add an entry to `snippets/swift.json`:

```json
"My snippet": {
  "prefix": "mysnip",
  "body": ["let ${1:name} = ${2:value}", "$0"],
  "description": "What it inserts"
}
```

## Available snippets

### Structures

| Prefix | Description |
|--------|-------------|
| `actor` | Create an actor |
| `class` | Create a class |
| `enum` | Create an enum |
| `extension` | Create an extension |
| `protocol` | Create a protocol |
| `struct` | Create a struct |

### Functions

| Prefix | Description |
|--------|-------------|
| `deinit` | Create a deinitializer |
| `func` | Create a function |
| `init` | Create an initializer |

### Properties

| Prefix | Description |
|--------|-------------|
| `@Binding` | SwiftUI Binding property wrapper |
| `@Environment` | SwiftUI Environment property wrapper |
| `@EnvironmentObject` | SwiftUI EnvironmentObject property wrapper |
| `@ObservedObject` | SwiftUI ObservedObject property wrapper |
| `@Published` | Combine Published property wrapper |
| `@State` | SwiftUI State property wrapper |
| `@StateObject` | SwiftUI StateObject property wrapper |
| `computed` | Create a computed property |
| `didset` | Create a property with didSet observer |
| `lazy` | Create a lazy variable |
| `let` | Create a constant |
| `var` | Create a variable |
| `willset` | Create a property with willSet observer |

### Control Flow

| Prefix | Description |
|--------|-------------|
| `for` | For-in loop |
| `guard` | Guard statement |
| `guardlet` | Optional binding with guard let |
| `if` | Create an if statement |
| `iflet` | Optional binding with if let |
| `switch` | Switch statement |
| `while` | While loop |

### Error Handling

| Prefix | Description |
|--------|-------------|
| `dotry` | Do-try-catch block |
| `throw` | Throw an error |
| `try` | Try expression |
| `try!` | Force try |
| `try?` | Optional try |

### Async/Await

| Prefix | Description |
|--------|-------------|
| `async` | Create an async function |
| `await` | Await expression |
| `task` | Create a Task |

### SwiftUI

| Prefix | Description |
|--------|-------------|
| `preview` | Create a SwiftUI Preview |
| `view` | Create a SwiftUI View |

### Testing

| Prefix | Description |
|--------|-------------|
| `test` | Create a test function |
| `testcase` | Create a test case class |

### Other

| Prefix | Description |
|--------|-------------|
| `codable` | Create a Codable struct |
| `dump` | Dump statement for debugging |
| `equatable` | Equatable conformance |
| `fixme` | FIXME comment |
| `hashable` | Hashable conformance |
| `mark` | MARK comment |
| `print` | Print statement |
| `singleton` | Singleton pattern |
| `todo` | TODO comment |
