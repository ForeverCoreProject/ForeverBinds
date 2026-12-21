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
- **Releasing is release-please's.** Every push to `main` updates one standing pull request, `chore(main): release
  X.Y.Z`, with the bump and the CHANGELOG.md section worked out from the Conventional Commit subjects since the last
  release. **Merging it is the release, and only the maintainer merges it**: release-please tags `vX.Y.Z`, creates the
  GitHub release, and calls `release.yml`, which stamps the version into the TOC, runs `make test` and `make package`
  and attaches `ForeverBinds-<version>.zip` and a `release.json` marking it as the WoW Forever (interface 16001)
  build. The launcher's Addons tab finds it because the website lists `ForeverCoreProject/ForeverBinds` in its
  `sources.json` and reads the latest release. A hand-pushed tag releases nothing.
- **PR titles are Conventional Commits** (`pr-title.yml` checks them): `feat(scope): …` is a minor bump while below
  1.0, `fix: …` a patch, `feat!: …` breaking; `docs`/`ci`/`build`/`refactor`/`test`/`chore`/`style` are left out of the
  changelog. The squash commit takes the PR title. A commit that reached `main` with another subject can be named for
  release-please by a `BEGIN_COMMIT_OVERRIDE` … `END_COMMIT_OVERRIDE` block in its merged PR's body (messages
  separated by a blank line; never write the opening marker anywhere else in a body).
- Release-please runs as the organization's release GitHub App: `RELEASE_APP_CLIENT_ID` (variable) and
  `RELEASE_APP_PRIVATE_KEY` (secret), both organization-wide, so its pull request triggers the checks.
