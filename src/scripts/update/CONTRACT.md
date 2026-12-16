# Pizza Shell update engine contract

This document describes the frozen contract between a running Pizza Shell release and any future release it downloads. Everything outside this contract may evolve freely in later releases because the running version bootstraps the new release's own update engine to stage and classify the update.

## Frozen bootstrap contract

1. **Manifest URL**
   - Default: `https://github.com/ilyamiro/pizza-shell/releases/latest/download/manifest.json`
   - Override: `PIZZA_UPDATE_URL`

2. **Frozen manifest keys** (meaning and types must never break across manifest formats)
   - `format`: positive integer (`1`, `2`, ...)
   - `version`: strict `X.Y.Z` string
   - `files_base`: base URL ending in `/` from which release files are fetched
   - `engine.entry`: relative path inside the release tree to the engine entry point (for example `src/scripts/update/engine.py`)
   - `engine.files`: non-empty list of relative file paths required to run `engine.entry` (must include `engine.entry`)
   - `files[path].sha256` and `files[path].mode` (`"644"` or `"755"`) for every path listed in `engine.files`

3. **Frozen `stage` subcommand**
   The running engine downloads and SHA-256 verifies every file in `engine.files`, places them in `${XDG_CACHE_HOME:-$HOME/.cache}/pizza-shell/update/engine-<version>/`, and invokes:

   ```sh
   python3 -I <cache>/engine-<version>/<engine.entry> stage \
     --manifest <path to downloaded manifest.json> \
     --base <install base directory> \
     --state <state directory> \
     --origin <self|cli>
   ```

   Because `-I` isolates Python and removes the script directory from `sys.path`, `engine.entry` must insert its own directory onto `sys.path` before importing sibling modules. Exit codes are passed through directly (`0` on success, `75` when the update lock is held, non-zero on error), and the bootstrapped engine owns writing `<state>/update/status.json`.

## Test hooks

These environment variables are read only by the update engine and shell integration for automated tests and VM scenarios:

| Variable | Effect | Default |
|---|---|---|
| `PIZZA_UPDATE_URL` | Override manifest URL | `https://github.com/ilyamiro/pizza-shell/releases/latest/download/manifest.json` |
| `PIZZA_TELEMETRY_URL` | Override telemetry endpoint | Production Cloudflare worker URL |
| `PIZZA_UPDATE_CHECK_INTERVAL` | Seconds between background checks | `3600` |
| `PIZZA_UPDATE_CONFIRM_DELAY` | Seconds after shell load before `confirm` | `20` |
| `PIZZA_UPDATE_CRASH_WINDOW` | Crash-guard window in seconds | `30` |
| `PIZZA_SYSTEM_PREFIX` | Override `/usr/local` link prefix in host tests | `/usr/local` |
| `PIZZA_OS_RELEASE` | Override `/etc/os-release` path in host tests | `/etc/os-release` |
| `PIZZA_DAEMON_PID_FILE` | Override the daemon PID file path in host tests | `$XDG_RUNTIME_DIR/pizza-shelld.pid` |

## Migrations note

Rollback switches `current` back to `previous` without undoing already-applied migrations. Migration scripts must back up every file they modify (using `backup_file` from `migrate_lib.sh`) and keep user configuration readable by the previous release whenever possible.
