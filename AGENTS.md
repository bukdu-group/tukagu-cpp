# Integrate Tukagu into a C or C++ desktop application

Use this guide in the host project. Identify the registered app ID, exact
version and paid entry points. Use `https://tukagu.com` and read the tenant ID
from `tukagu.json` after setup. Check menu, keyboard, worker and command-line
paths. Preserve access to recovery and help.

This guide ships with the signed SDK in `.tukagu/AGENTS.md`. After setup,
run `tukagu verify .` before using it. If setup and verification just
succeeded, continue with the integration steps below.
Check `tukagu --version` and confirm `tukagu install --help` lists `--framework`.
For installation or command help, fetch the
[CLI reference](https://tukagu.com/developers/cli.md) with a shell tool.
Use the latest signed CLI and install GnuPG if missing.
For first setup, reuse the session, business and product already confirmed
in this workflow. Skip discovery for a configured checkout.

If needed, run `tukagu login` and wait for the developer to click Authorize.
On a headless machine, have them run `tukagu login --no-browser` privately.
Never control the browser or share codes or credentials.
For discovery, run `tukagu business list` first. If empty, offer a trial
with `tukagu business create --trial` or help them accept an invitation.
Wait for confirmation and list again. Use a sole business automatically.
For several, ask by name and run `tukagu business select "NAME"`.
Run `tukagu product list` before creating anything. Use `tukagu product create`
with explicit flags only for a confirmed new product.

1. Run `tukagu setup . --app APP_ID` with the registered ID. Add
   `--cmake-target NAME` if setup cannot identify a single executable.
   Run `tukagu verify .`. Commit `tukagu.json`, both public
   keys and `.gitignore` changes. Keep the generated CMake hook local.
   Use `tukagu update sdk` for requested SDK updates. CMake runs
   `tukagu verify` offline. On a configured checkout or in CI run
   `tukagu setup . --non-interactive` without login. For a different
   CMake source directory, set `-DTUKAGU_PROJECT=/absolute/app/root`.
   Reserve `tukagu update core` for requested core updates. Stop on
   verification failure. Setup automatically verifies the tukagu.com issuer key.
   At build time, read `tukagu-host.pub` and `tukagu-root.pub` from the project
   root, trim trailing line endings and embed their unpadded base64url values
   as `hostPublicKey` and `rootPublicKey`, respectively.
2. For CMake 3.20 or later review these lines added by setup after the target exists.

```cmake
include(.tukagu/Tukagu.cmake)
target_link_libraries(my_app PRIVATE Tukagu::Core)
```

3. Include `<tukagu.h>`. Follow `ABI.md` in the verified directory. Require
   `tukagu_abi_version() == 3` and create one long-lived client with the
   exact tenant, app, version, compiled `hostPublicKey` and `rootPublicKey`
   and protocol `v2`. For a v1 upgrade pass the old absolute profile path
   in `legacyDataDir` and verify the same seat is retained after going online.
   Storage defaults to `<OS data directory>/<appId>/licensing/<namespace>`.
   To override the root, pass an absolute `licenseDataDir` in the creation JSON.
   Core appends the namespace to that path.
   Use the host’s JSON library to encode configuration and parse each response.
   Reject null pointers, malformed JSON, error envelopes and denied states.
   Release every response using `tukagu_free` even on errors.
4. If the client configuration includes an EULA, check `eula_status` and call
   `eula_accept` only after explicit agreement. Call `load` on a worker.
   For activation, use `start_login` for browser sign-in or `activate_key` with
   the email and key entered privately. Keep keys out of arguments and logs.
   For `replacement_required`, show device details and allow cancellation.
   If multiple `devices` are offered, require an explicit selection. On
   confirmation send `confirm_replacement` with the `replacement_token` and
   the selected `device_id`. A single-device prompt accepts just the token.
   Observe `wait_for_change` and forward
   `resume`. Immediately before each paid operation call `require_license`
   or `require_feature` with its feature name. Only proceed on an `ok` response
   with `is_licensed` true. Join workers before `tukagu_destroy`. Use RAII in C++.
5. Run `tukagu register <executable> --version <version>` after platform signing
   in the authorized release job. Never bundle private keys,
   manage tokens or a separate Tukagu runtime. Test the installed executable,
   first online verification, offline reopen, tampering, license denial and
   expiry. Report any missing release credentials or untested targets.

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
