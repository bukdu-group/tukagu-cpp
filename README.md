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

## Test licensing locally

In the configured project, run `tukagu dev status` first. Use `tukagu dev on`
and rebuild to link the offline simulator. This works with debug and optimized
builds. A missing `tukagu-dev.json` selects Production Core. The file lives
beside `tukagu.json`. Your team decides whether to commit it. It holds only
simulated settings. Never put credentials in it.

```sh
tukagu dev on
tukagu dev reset
tukagu verify --verbose
```

Launch the rebuilt app. For first run, accept the test agreement if present,
then enter `tester@example.test` and one of these Dev Core keys.

| Test activation key | Expected result |
| --- | --- |
| `TUKAGU-TEST-SUCCESS` | Activate and allow licensed work |
| `TUKAGU-TEST-EXPIRED` | Expire the license and deny access |
| `TUKAGU-TEST-REVOKED` | Revoke the license and deny access |
| `TUKAGU-TEST-LIMIT` | Offer to replace a test laptop and activate only after confirmation |
| `TUKAGU-TEST-ERROR` | Simulate a network error without changing the license |

Use any other dummy value to test an invalid key. Never enter a real key.
For browser testing, select `tukagu dev auth sso` with an unlicensed state
and open sign-in. The temporary loopback page offers test outcomes, including
cancellation. It requires no credentials and expires after two minutes.

| Command | Values | Initial setting |
| --- | --- | --- |
| `tukagu dev license` | `licensed`, `unlicensed`, `expired`, `revoked` | `unlicensed` |
| `tukagu dev auth` | `activation-key`, `sso` | `activation-key` |
| `tukagu dev eula` | `unaccepted`, `accepted` | `unaccepted` |
| `tukagu dev network` | `online`, `offline` | `online` |
| `tukagu dev features` | A comma-separated list such as `core,export`, or `--clear` | `core` |

Use `tukagu dev status` to inspect the settings. `tukagu dev reset` restores
the initial settings and keeps the current build selection. Acceptance and
activation persist across launches. CLI changes apply to the running Dev
Core on the next read and through its change listener. Use the app's
normal reload flow for screens that read consent or activation method once.
Try `tukagu dev license revoked` during a licensed operation and verify
that the next protected action is denied. Simulated offline operation keeps
an existing grant and prevents new activation. No test operation consumes
a seat or contacts the production service.

**Before distribution**, run `tukagu dev off`, rebuild, perform platform
signing and run `tukagu register --auto --dry-run` on the final package's
executable or release folder. Registration checks the actual binary. Changing
the setting leaves existing binaries unchanged. Never ship a Dev Core build.
