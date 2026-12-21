# AGENTS.md — ForeverBinds

A one-file WoW addon (Lua 5.1, `## Interface: 16001`) that reapplies a player's saved keybindings after the
Forever client resets its movement keys. The cross-tree agreements in `~/Developer/github.com/blairham/AGENTS.md`
apply.

| Target | Does |
|---|---|
| `make test` | headless tests (`lua tests/run.lua .`) |
| `make install WOW_ADDONS=...` | symlink into the game's AddOns folder |
| `make package` | `dist/ForeverBinds-<version>.zip` |

## Rules

- **No built-in bindings.** It ships to every player through the launcher; it must do nothing until a player
  saves their own set. (The first version had one person's bindings baked in.)
- **Never claim `/fb`**: ForeverBots uses it. The tests fail if any `SLASH_*` is `/fb`.
- `ForeverBindsDB` (per character) keeps its shape (`bound` = key -> action, `unbound` = keys to clear), so sets
  saved by older versions keep working.

## CI and release

- `.github/workflows/ci.yml` runs `make test` under Lua 5.1 (the game's version) on every push and PR.
- **Releasing is a `vX.Y.Z` tag** (the first is `v0.0.0`). `release.yml` stamps the tag's version into the TOC,
  runs `make package`, and publishes `ForeverBinds-<version>.zip` with a `release.json` marking it as the WoW Forever
  (interface 16001) build. The launcher's Addons tab finds it because the website lists `TrinityForeverCore/addon-forever-binds` in its
  `sources.json` and reads the latest release, so a new tag is all an update needs.
