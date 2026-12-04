# Xcode

macOS only. In a project detected as `*.xcodeproj` or `*.xcworkspace` (see
[Getting started](../getting-started.md#open-a-project)), swift.nvim builds
schemes with `xcodebuild` and opens the project in Xcode. Requires Xcode or
its command line tools.

## Build a scheme

```vim
:SwiftXcodeSchemes          " list the schemes (xcodebuild -list)
:SwiftXcodeBuild MyApp      " xcodebuild -project ... -scheme MyApp clean build
:SwiftXcodeBuild            " uses default_scheme, the only scheme, or asks
```

A workspace is built with `-workspace`, a project with `-project`. Output
streams into a split, as with the [build runner](build-and-run.md), and a
notification reports the result. `:SwiftTelescopeSchemes` picks a scheme with
Telescope and builds it.

Set a default scheme to skip the prompt:

```lua
require("swift").setup({
  features = { xcode = { default_scheme = "MyApp" } },
})
```

## Open in Xcode

`:SwiftXcodeOpen` opens the workspace or project with `open`.

## Limits

- Builds always run `clean build`; there is no run, test or simulator
  command for Xcode projects.
- `:SwiftBuild`, `:SwiftRun`, `:SwiftTest` and target selection are for
  Swift packages only.
- The commands are also created on Linux, where `xcodebuild` and Xcode are
  not available. Disable them with `features.xcode.enabled = false`.

Options: [Configuration](../configuration.md#xcode).
