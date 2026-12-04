# Swift Snippets

swift.nvim ships 50 Swift snippets in [`snippets/swift.json`](snippets/swift.json),
using the VSCode snippet format and declared in the plugin's `package.json`.
swift.nvim does not depend on any snippet engine: use the one you prefer and
point it at the runtimepath.

## Loading the snippets

### mini.snippets

`gen_loader.from_lang()` reads `snippets/swift.json` from every runtimepath
entry, so the plugin's snippets load with no extra setup:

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

### blink.cmp / nvim-cmp

Both complete snippets through an engine: use blink.cmp's `mini_snippets` or
`luasnip` preset, or nvim-cmp with the source of the engine you chose above.

## Usage

Type the prefix and expand it with your engine's key.

```swift
// Type: struct, expand
struct MyStruct {
    // cursor here
}

// Type: func, expand
func myFunction(params) -> ReturnType {
    // cursor here
}
```

## Commands

- `:SwiftSnippets` - List the bundled snippets by category

## Reading snippets from Lua

`require("swift.features.snippets").get_snippets()` returns every bundled
snippet as data (`name`, `prefix`, `body`, `description`), sorted by prefix.
`body` keeps the LSP placeholders (`$1`, `${1:name}`, `$0`), so you can feed it
to any engine or to `vim.snippet.expand()`.

## Available Snippets

### Structures

| Trigger | Description |
|---------|-------------|
| `struct` | Create a struct |
| `class` | Create a class |
| `enum` | Create an enum |
| `protocol` | Create a protocol |
| `extension` | Create an extension |
| `actor` | Create an actor |

### Functions

| Trigger | Description |
|---------|-------------|
| `func` | Create a function |
| `init` | Create an initializer |
| `deinit` | Create a deinitializer |
| `async` | Create an async function |

### Properties

| Trigger | Description |
|---------|-------------|
| `let` | Create a constant |
| `var` | Create a variable |
| `lazy` | Create a lazy variable |
| `computed` | Create a computed property |
| `didset` | Property with didSet observer |
| `willset` | Property with willSet observer |

### Control Flow

| Trigger | Description |
|---------|-------------|
| `if` | If statement |
| `iflet` | Optional binding with if let |
| `guard` | Guard statement |
| `guardlet` | Optional binding with guard let |
| `switch` | Switch statement |
| `for` | For-in loop |
| `while` | While loop |

### Error Handling

| Trigger | Description |
|---------|-------------|
| `try` | Try expression |
| `try?` | Optional try |
| `try!` | Force try |
| `dotry` | Do-try-catch block |
| `throw` | Throw an error |

### Async/Await

| Trigger | Description |
|---------|-------------|
| `async` | Async function |
| `await` | Await expression |
| `task` | Create a Task |
| `actor` | Create an actor |

### SwiftUI Property Wrappers

| Trigger | Description |
|---------|-------------|
| `@State` | @State property wrapper |
| `@Binding` | @Binding property wrapper |
| `@ObservedObject` | @ObservedObject property wrapper |
| `@StateObject` | @StateObject property wrapper |
| `@EnvironmentObject` | @EnvironmentObject property wrapper |
| `@Environment` | @Environment property wrapper |
| `@Published` | @Published property wrapper |

### SwiftUI Views

| Trigger | Description |
|---------|-------------|
| `view` | Create a SwiftUI View |
| `preview` | Create a SwiftUI Preview |

### Common Patterns

| Trigger | Description |
|---------|-------------|
| `singleton` | Singleton pattern |
| `codable` | Codable struct |
| `equatable` | Equatable conformance |
| `hashable` | Hashable conformance |

### Testing

| Trigger | Description |
|---------|-------------|
| `test` | Test function |
| `testcase` | XCTestCase class |

### Utilities

| Trigger | Description |
|---------|-------------|
| `print` | Print statement |
| `dump` | Dump statement for debugging |
| `mark` | MARK comment |
| `todo` | TODO comment |
| `fixme` | FIXME comment |

## Examples

### Create a struct

```swift
// Type: struct<Tab>
struct User {
    // cursor here
}
```

### Optional binding

```swift
// Type: iflet<Tab>
if let user = optionalUser {
    // cursor here
}

// Type: guardlet<Tab>
guard let user = optionalUser else {
    return
}
// cursor here
```

### SwiftUI View

```swift
// Type: view<Tab>
struct MyView: View {
    var body: some View {
        Text("Hello, World!")
    }
}
```

### Async function

```swift
// Type: async<Tab>
func fetchData() async -> Data {
    // cursor here
}
```

### Error handling

```swift
// Type: dotry<Tab>
do {
    try somethingThatThrows()
} catch {
    // cursor here
}
```

## Configuration

```lua
require("swift").setup({
  features = {
    snippets = {
      enabled = true, -- registers :SwiftSnippets
    },
  },
})
```

The snippet file loads through your engine whether this feature is enabled or
not; `enabled` only controls the `:SwiftSnippets` command.

## Adding Snippets

### To swift.nvim

Add an entry to [`snippets/swift.json`](snippets/swift.json). The prefix must
be unique; `body` is a string or a list of lines:

```json
"MainActor Task": {
  "prefix": "mainactor",
  "body": ["Task { @MainActor in", "\t$0", "}"],
  "description": "Task isolated to the main actor"
}
```

The test suite checks that every entry has a prefix, body and description and
that prefixes are unique.

### In your own config

Create `~/.config/nvim/snippets/swift.json` with the same format. Engines that
read the runtimepath (mini.snippets `from_lang()`, LuaSnip `from_vscode`)
load it next to the bundled file.

## Troubleshooting

1. **List the bundled snippets:** `:SwiftSnippets`
2. **Run the health check:** `:checkhealth swift` reports how many snippets
   were read and from which file.
3. **Nothing expands:** check that your engine loads VSCode-format snippets
   from the runtimepath (see [Loading the snippets](#loading-the-snippets)).

## Resources

- [mini.snippets](https://github.com/echasnovski/mini.nvim/blob/main/readmes/mini-snippets.md)
- [LuaSnip VSCode loader](https://github.com/L3MON4D3/LuaSnip/blob/master/DOC.md#vs-code)
- [Swift Language Guide](https://docs.swift.org/swift-book/)
