# Forever Binds

The WoW: Forever client puts its default movement bindings back every time the world loads: at login, after
`/reload`, and after every loading screen (a teleport, a portal, an instance or battleground, a GM `.tele`). Keys like
A/D/Q/E and the arrows revert even though your settings are right. Forever Binds puts the bindings you saved back
right after the client's reset, and checks again while the world settles. Only keys that changed are touched, and in
combat it waits for the fight to end.

It does nothing until you save a set, so installing it never changes your keys on its own.

| Command | Does |
|---|---|
| `/binds save` | remember your current bindings (per character) |
| `/binds apply` | reapply the saved set now |
| `/binds list` | show what will be restored |
| `/binds clear` | forget the saved set |

`/foreverbinds` works too. (Not `/fb`, which ForeverBots uses.)

## Development

`make test` (Lua 5.1+), `make install WOW_ADDONS=...`, `make package`.

MIT licensed, see [LICENSE](LICENSE).
