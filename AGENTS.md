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
