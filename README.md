# Forever Binds

The WoW: Forever client puts its default movement bindings back after loading your saved ones, so keys like
A/D/Q/E and the arrows revert even though your settings are right. Forever Binds reapplies the bindings you saved
a moment after you enter the world.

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
