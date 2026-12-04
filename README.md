# swift.nvim

A comprehensive, modular Neovim plugin for Swift development with LSP, build tools, formatting, linting, and **integrated LLDB debugger** (no nvim-dap required).

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## 📚 Documentation

- **📘 [Complete Documentation](DOCUMENTATION.md)** - Deep reference: configuration, workflows, FAQ and more
- **⚡ [Swift Snippets](SNIPPETS.md)** - 50 snippets in VSCode format, for any snippet engine
- **📖 Vim Help** - `:h swift` (native vimhelp in [doc/swift.txt](doc/swift.txt))
- **⚡ [Minimal Config](examples/MINIMAL_CONFIG.lua)** - Simple setup (30 lines)
- **🔧 [Full Config](examples/FULL_CONFIG.lua)** - All options (450 lines)

---

## 📋 Table of Contents

- [Features](#-features)
- [Requirements](#-requirements)
- [Installation](#-installation)
- [Quick Start](#-quick-start)
- [Configuration](#-configuration)
- [Examples](#-examples)
- [Health Check](#-health-check)
- [Contributing](#-contributing)
- [Support](#-support)
- [License](#-license)
- [Links](#-links)

---

## ✨ Features

- **🔍 Smart Project Detection** - Auto-detects SPM, Xcode projects, and workspaces
- **🧠 LSP Integration** - Automatic sourcekit-lsp configuration with nvim-lspconfig
- **🎯 Target Management** - List, select, and display Swift targets in your statusline
- **🔨 Build System** - Build, run, and test Swift packages with live output
- **🐛 Debugger** - Full debugging support with LLDB (no dependencies required)
- **🍎 Xcode Integration** - Build schemes, list targets, open in Xcode.app
- **💅 Code Formatting** - Support for swift-format and swiftformat
- **🔍 Linting** - SwiftLint integration with auto-fix
- **✅ Version Validation** - Validate Swift versions and tool compatibility
- **📊 Health Checks** - Comprehensive :checkhealth integration

---

## 📦 Requirements

### Required

- **Neovim >= 0.8.0**
- **Swift toolchain** - For development, building, and LSP
- **nvim-lspconfig** - For LSP support

### Recommended

- **swiftly** - Swift version manager (highly recommended)
- **sourcekit-lsp** - Comes with Swift toolchain or Xcode

### Optional

- **Xcode Command Line Tools** - For Xcode project support (macOS)
- **swift-format** - Official Swift formatter from Apple
- **swiftformat** - Alternative Swift formatter
- **SwiftLint** - Swift linter for code quality
- **nvim-cmp** - For better code completions
- **Any statusline** - lualine, mini.statusline or native, via `require("swift").status()`

### Quick Setup

```bash
# 1. Install swiftly (Swift version manager)
curl -L https://swift-server.github.io/swiftly/swiftly-install.sh | bash

# 2. Install Swift toolchain
swiftly install latest

# 3. Install formatters and linter (macOS)
brew install swift-format swiftformat swiftlint

# 4. Verify
swift --version
sourcekit-lsp --version
```

For detailed dependency installation (Xcode toolchains, formatter/linter configuration, version troubleshooting), see the **[Requirements section of DOCUMENTATION.md](DOCUMENTATION.md#-requirements)**.

---

## 🚀 Installation

### Using [lazy.nvim](https://github.com/folke/lazy.nvim) (Recommended)

**For LazyVim users**, create `~/.config/nvim/lua/plugins/swift.lua`:

```lua
return {
  {
    "devswiftzone/swift.nvim",
    ft = "swift",
    opts = {
      -- Your configuration here
    },
  },
}
```

**For other lazy.nvim setups:**

```lua
{
  "devswiftzone/swift.nvim",
  ft = "swift",
  config = function()
    require("swift").setup({
      -- Your configuration here
    })
  end,
}
```

### Using [packer.nvim](https://github.com/wbthomason/packer.nvim)

```lua
use {
  "devswiftzone/swift.nvim",
  ft = "swift",
  config = function()
    require("swift").setup()
  end,
}
```

### Using [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug 'devswiftzone/swift.nvim'

lua << EOF
require("swift").setup()
EOF
```

### Local Development

```lua
{
  dir = "~/projects/nvim/swift.nvim",
  ft = "swift",
  config = function()
    require("swift").setup()
  end,
}
```

To uninstall, remove your plugin configuration file (for example `~/.config/nvim/lua/plugins/swift.lua`).

---

## 🎯 Quick Start

### 1. Install the plugin

Create `~/.config/nvim/lua/plugins/swift.lua`:

```lua
return {
  {
    "devswiftzone/swift.nvim",
    ft = "swift",
    opts = {},  -- Uses default configuration
  },
}
```

### 2. Reload Neovim

Restart Neovim, or run:

```vim
:Lazy sync
```

### 3. Open a Swift project

```bash
cd your-swift-project
nvim Package.swift
# or
nvim Sources/main.swift
```

### 4. Verify installation

```vim
:checkhealth swift
```

You should see ✓ marks for loaded features.

### Try the Debugger (30 seconds)

```vim
" 1. Open a Swift file
nvim main.swift

" 2. Set a breakpoint
:10        " Go to line 10
<F9>       " Toggle breakpoint (you'll see ●)

" 3. Build and debug
:SwiftBuildAndDebug

" 4. Navigate
<F10>      " Step over
<F11>      " Step into
<F5>       " Continue
```

### Essential Keybindings

- `F5` Continue/Run · `F9` Toggle Breakpoint · `F10` Step Over · `F11` Step Into
- `<leader>bb` Build · `<leader>br` Run · `<leader>bt` Test · `<leader>sf` Format · `<leader>sl` Lint

For the full debugger workflow and all other workflows, see the **[Workflows section of DOCUMENTATION.md](DOCUMENTATION.md#-workflows)**.

---

## ⚙️ Configuration

swift.nvim works out of the box with sensible defaults:

```lua
require("swift").setup()  -- Uses all defaults
```

Every option is documented with a full annotated default configuration in the **[Configuration section of DOCUMENTATION.md](DOCUMENTATION.md#-configuration)**. Ready-to-use starting points live in `examples/`:

- **[minimal-config.lua](./examples/minimal-config.lua)** - Bare minimum setup
- **[lazyvim-config.lua](./examples/lazyvim-config.lua)** - Full LazyVim integration
- **[local-dev-config.lua](./examples/local-dev-config.lua)** - Plugin development setup
- **[advanced-config.lua](./examples/advanced-config.lua)** - Advanced usage with custom commands

Common quick recipes:

```lua
-- Format on save
require("swift").setup({
  features = {
    formatter = { format_on_save = true, tool = "swift-format" },
  },
})

-- Custom LSP keybindings (see the full Configuration section for all options)
require("swift").setup({
  features = {
    lsp = {
      on_attach = function(client, bufnr)
        vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = bufnr })
      end,
    },
  },
})
```

---

## 📊 Statusline & Commands Reference

`require("swift").status()` returns plain data — project, selected target,
last build state with error/warning counts, and LSP diagnostic counts — so
you can build any statusline (lualine, mini.statusline, native) your way.
`User SwiftStatusChanged` fires when it changes.

- **[Statusline examples](./examples/statusline.lua)** - lualine, mini.statusline, native, keymaps
- **[Status API](doc/swift.txt)** - `:h swift-status`
- **[Commands Reference](DOCUMENTATION.md#-commands-reference)** - Every `:SwiftXxx` command
- **[Keybindings](DOCUMENTATION.md#-keybindings)** - Default keybindings and recipes

---

## 🏥 Health Check

Run `:checkhealth swift` to verify the plugin is working correctly.

**Checks:**
- Plugin and configuration loaded, all features status (enabled/disabled)
- Swift compiler, version and .swift-version file, swiftly installation
- sourcekit-lsp, swift-format/swiftformat compatibility and SwiftLint
- Xcode tools (macOS) and target detection

Something failing? Check `:messages`, retry with debug logging (`log_level = "debug"`), then see the **[Troubleshooting section of DOCUMENTATION.md](DOCUMENTATION.md#-troubleshooting)**.

---

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request. The full guide and review process live in [CONTRIBUTING.md](CONTRIBUTING.md).

### Development Setup

Clone the repository, install the dependencies listed in [Requirements](#-requirements), then load the local checkout directly with your plugin manager:

```lua
{
  dir = "~/projects/nvim/swift.nvim",
  ft = "swift",
  config = function()
    require("swift").setup()
  end,
}
```

Reload after changes with `:Lazy reload swift.nvim` and verify with `:checkhealth swift` and the examples in `examples/`.

### Adding a New Feature

1. Create feature file: `lua/swift/features/your_feature.lua`
2. Add configuration to `lua/swift/config.lua`
3. Load feature in `lua/swift/features/init.lua`
4. Add health check in `lua/swift/health.lua`
5. Update [DOCUMENTATION.md](DOCUMENTATION.md) and vimhelp (`doc/swift.txt`)

---

## ❓ Support

- **Questions / bugs**: Read [SUPPORT.md](SUPPORT.md), then [open an issue](https://github.com/devswiftzone/swift.nvim/issues)
- **Health diagnostics**: `:checkhealth swift` and `:messages`
- **Common failures**: See the [Troubleshooting section](DOCUMENTATION.md#-troubleshooting)
- **Security vulnerability**: Use a [private security advisory](https://github.com/devswiftzone/swift.nvim/security/advisories/new) — see [SECURITY.md](SECURITY.md)
- **Community standards**: [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)

---

## 📄 License

MIT License - see [LICENSE](./LICENSE) file for details.

---

## 🔗 Links

- **Documentation**: [DOCUMENTATION.md](./DOCUMENTATION.md) | [SNIPPETS.md](./SNIPPETS.md) | `:h swift` ([doc/swift.txt](./doc/swift.txt))
- **Repository**: https://github.com/devswiftzone/swift.nvim
- **Issues**: https://github.com/devswiftzone/swift.nvim/issues
- **Swift**: https://swift.org
- **swiftly**: https://github.com/swift-server/swiftly

---

**Made with ❤️ for the Swift community**
