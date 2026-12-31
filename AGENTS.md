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
   the email and key from the activation form. Keep keys out of arguments and logs.
   For `replacement_required`, show a device table with names, short IDs and
   local offline expiration times (`offline_until` in Unix seconds, or
   “Unknown” if missing or null). Allow cancellation.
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

## Default licensing layouts

Build these screens in the host's UI toolkit. Reuse existing screens and
branding when customized. Use one activation panel with an optional app
icon, heading, short explanation, controls and a primary action. Use a wider
scrollable panel for terms and devices. Keep actions reachable on small
windows, support keyboard navigation and screen readers, and localize labels
and dates. Hide optional purchase, renewal, upgrade, download and support
links unless the product supplies trusted destinations.

Use the UTF-8 JSON returned by Core. On success read `ok.license_code` for
a snapshot, or `ok.status` and `ok.state` for activation. On failure the
top-level `error` is diagnostic text. Read its sibling `code`, `retryable`
and optional `details.available_at`. Copy any data needed after `tukagu_free`.

Use the latest native state to choose the view. A failed request can leave a
valid license active. Recheck the cached state after a denial and apply a
newer event before showing a conflicting form error. Never use display codes
to grant access. Disable duplicate submissions. Show field errors beside
the input, associate them with that control and clear them on edit. Keep
operational errors in a visible status area. Never display raw diagnostics,
tokens or signing keys. Keep activation keys out of messages and logs.
Time values are Unix seconds except `last_seen_at` (ISO 8601). Format times
in the user's time zone.

Activation keys are case-insensitive. Accept typed and pasted keys in any
letter case. On submission, trim surrounding whitespace and map ASCII
`a`–`z` to `A`–`Z` in the key only. Preserve separators and the user's
original input after a failed attempt. Use the same path for test and
production keys. Leave the email, device IDs and replacement tokens unchanged.

| Trigger | Default presentation and actions |
| --- | --- |
| Startup | Show “Checking license…” only while pending. If the app supplies terms, resolve them first. Avoid flashing the activation form before the initial result. |
| First or changed EULA | Show app, publisher, version, scrollable agreement and any change summary above it. **Agree** saves explicit acceptance. **Quit** or return to the free area on decline. Save or load failed? Keep the gate closed and offer **Retry**. |
| `unlicensed` with `activation_key` | “Welcome to {app}”, email and activation key fields, **Activate license**, optional **Purchase license**. Keep entries on a failed attempt and clear secrets on success. |
| `invalid_email`, `email_mismatch`, `invalid_activation_key` | Mark the email for email errors. For an invalid pair show “Check your email and activation key” beside the key. Do not infer which credential exists. |
| `unlicensed` with `sso` | **Sign in via browser** opens the system browser once. While pending show “Finish signing in in your browser”. Offer another attempt after cancellation, rejection or timeout. Do not start overlapping sessions. |
| `license_not_found` | “No license found for this account.” Offer **Use another account** and optional **Purchase license**. |
| `replacement_required` | “Device limit reached”. Show radio rows with name, short ID, last active date and **Offline access expires**. Use “Unknown” for missing dates. Start with no selection. Explain that the selected device will be deactivated. Enable **Move license to this computer** only after selection. Submit its full ID and the current token once. **Cancel** discards both. |
| `device_slot_occupied` | Explain that offline access can keep a slot occupied. Show the local retry time from `details.available_at`, or offer support if unknown. Keep the existing activation intact and offer another device or **Try again**. |
| `device_list_changed`, `replacement_token_invalid`, `replacement_token_expired` | Discard the choice and token. Offer **Start activation again** to obtain a fresh list. |
| `approved`, `licensed`, `licensed_offline` | Enter the application when the native license is active. Skip a success dialog. When offline access is nearly over, show a dismissible deadline notice with **Check license again**. |
| `offline_access_expired` | “Connect to refresh your license.” Show the deadline if known, then **Check license again**. |
| `network_unavailable`, `request_timeout`, `temporary_failure`, `rate_limited` | Keep the current form or valid working state. Explain the interruption and allow retry when appropriate. Avoid automatic retry loops. |
| `license_expired` | “Your license has expired.” Offer **Renew license** and **Check license again**. Only show a subscription date if explicitly known. |
| `license_revoked` | “This device is no longer authorized.” Offer **Activate another license** or **Contact support**. |
| `feature_unavailable` | Explain the missing feature near that action, with **Upgrade** and **Close**. Leave other licensed work available. |
| License lost while running | Stop new protected operations. Preserve unsaved work, use the app's safe stopping policy and show the relevant recovery action. |
| `unregistered_build`, `invalid_signature`, `build_revoked`, `build_verification_failed` | Explain that this build could not be verified. Offer **Get official version** and **Quit**. Never offer a verification bypass. |
| License settings | Show license state, enabled features and offline deadline. **Deactivate this device** requires a confirmation naming the device. Stay active until confirmed by Core. |
| Unknown status or error | Keep protected work gated unless a current native guard succeeds. Show a short generic failure with **Retry** or **Contact support**. Never guess the reason from English text. |

Test the flows below with Dev Core. Also test a stale selection, a missing
deadline, duplicate device names, an unknown code, and expiry during work
using controlled responses in UI tests. Verify production build failures
separately. The simulator does not verify executables.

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
