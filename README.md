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

## Device replacement

When activation returns `replacement_required`, list the offered devices and
their `offline_until` values in local time (Unix seconds, unknown if absent or
null). After the user chooses a device and confirms the move, send its full
`device_id` and the `replacement_token` with `confirm_replacement`.

Use the [default licensing layouts](AGENTS.md#default-licensing-layouts)
to implement the screens in your application. Choose the view using the
activation status, license code and structured error fields.

## Test licensing locally

Run `tukagu dev on` to set `"mode": "dev"` in `tukagu.json` and rebuild to link
the offline simulator. Run `tukagu dev off` to set `"mode": "prod"`. A missing
mode selects Production Core. These choices apply to both debug and optimized
builds. Projects upgrading from the old `enabled` flag must run `tukagu dev on`
once to select Dev Core.

Runtime scenarios live in `tukagu-dev.json` beside `tukagu.json`. An absent
file uses the initial settings. Scenario changes need no rebuild. Your team
decides whether to commit this file. Never put credentials in it.

```sh
tukagu dev on
tukagu dev reset
tukagu verify --verbose
```

Launch the rebuilt app. For first run, accept the test agreement if present,
then enter `tester@example.test` and one of these Dev Core keys.
Activation keys are case-insensitive. Try `tukagu-test-success` and
`TuKaGu-TeSt-LiMiT` to check lowercase and mixed-case input.

| Test activation key | Expected result |
| --- | --- |
| `TUKAGU-TEST-SUCCESS` | Activate and allow licensed work |
| `TUKAGU-TEST-EXPIRED` | Expire the license and deny access |
| `TUKAGU-TEST-REVOKED` | Revoke the license and deny access |
| `TUKAGU-TEST-LIMIT` | Select Test laptop to see the retry time for its remaining hour of offline access. Then select Test desktop to transfer immediately |
| `TUKAGU-TEST-OCCUPIED` | Show a slot occupied by an offline device, with a retry time one hour from now |
| `TUKAGU-TEST-ERROR` | Simulate a network error without changing the license |

Use any other dummy value to test an invalid key. Never enter a real key.

Use `tukagu dev set` with one or more options. It validates the whole command and
writes `tukagu-dev.json` once. Omitted settings and the build mode stay unchanged.
Use `--project DIR` to target a different checkout.

```sh
tukagu dev set --eula accepted --license unlicensed
tukagu dev set --license licensed --network offline --features core,export
```

| Option | Values | Initial setting |
| --- | --- | --- |
| `--eula` | `unaccepted`, `accepted` | `unaccepted` |
| `--license` | `licensed`, `unlicensed`, `expired`, `revoked` | `unlicensed` |
| `--auth` | `activation-key`, `sso` | `activation-key` |
| `--network` | `online`, `offline` | `online` |
| `--features` | Comma-separated list such as `core,export`. Use `--features=` to clear the list. | `core` |

For browser testing, run `tukagu dev set --auth sso --license unlicensed --network online`
and open sign-in. The temporary loopback page offers test outcomes, including
cancellation. It requires no credentials and expires after two minutes.

Use `tukagu dev status` to inspect the settings. `tukagu dev reset` restores
the initial settings and keeps the current build selection. Acceptance and
activation persist across launches. CLI changes apply to the running Dev
Core on the next read and through its change listener. Use the app's
normal reload flow for screens that read consent or activation method once.
Try `tukagu dev set --license revoked` during a licensed operation and verify
that the next protected action is denied. Simulated offline operation keeps
an existing grant and prevents new activation. No test operation consumes
a seat or contacts the production service.

**Before distribution**, run `tukagu dev off`, rebuild, perform platform
signing and run `tukagu register --auto --dry-run` on the final package's
executable or release folder. Registration checks the actual binary. Changing
the setting leaves existing binaries unchanged. Never ship a Dev Core build.
