# Tukagu for C and C++

Use CMake to link Tukagu Core into a macOS or Windows x64 MSVC desktop app.
The SDK provides the `Tukagu::Core` target. The verified Core installation
supplies `tukagu.h`, the static library and the C ABI reference. You can build
a consuming application without Cargo or the Rust SDK.

## Quick start

1. Install [Tukagu CLI](https://tukagu.com/developers/cli.md), GnuPG and
   CMake 3.20 or later.
2. Run `tukagu setup .` at the application root. If there are multiple
   executable targets, add `--cmake-target NAME`.
3. Run `tukagu verify .` and review the changes to `CMakeLists.txt`. Setup
   links the selected executable after its target definition.

```cmake
include(.tukagu/Tukagu.cmake)
target_link_libraries(my_app PRIVATE Tukagu::Core)
```

Include `<tukagu.h>` in the application. After verification, follow `.tukagu/AGENTS.md` for key embedding, activation,
license checks and build registration. Setup installs the guide and CMake hook
from the same signed archive on [Tukagu releases](https://github.com/bukdu-group/tukagu-releases/releases).

Commit `tukagu.json`, both public keys, the CMake changes and the updated
`.gitignore`. Keep the generated hook under `.tukagu/` local. On each build
machine run `tukagu setup . --non-interactive` to restore the pinned versions
before configuring CMake.

## Versions

[VERSION](VERSION) tracks this SDK independently of Core. Run `tukagu update sdk`
to update the C/C++ SDK in a project, or `tukagu use sdk X.Y.Z` to pin it.
Use `tukagu update core` to update the native library separately.
