# ForeverBinds - a World of Warcraft addon; nothing to compile.
#   make test      headless tests (Lua 5.1+)
#   make install   link this checkout into the game's AddOns folder (set WOW_ADDONS)
#   make package   dist/ForeverBinds-<version>.zip, ready to unzip into AddOns

VERSION := $(shell awk '/^.. Version:/ { print $$3 }' ForeverBinds.toc)
LUA ?= lua

.PHONY: test check install package clean

test:
	$(LUA) tests/run.lua .

check: test

install:
	@test -n "$(WOW_ADDONS)" || { echo "Set WOW_ADDONS to the game's Interface/AddOns folder"; exit 1; }
	ln -sfn "$(CURDIR)" "$(WOW_ADDONS)/ForeverBinds"

package:
	rm -rf dist && mkdir -p dist/ForeverBinds
	cp ForeverBinds.toc ForeverBinds.lua LICENSE README.md dist/ForeverBinds/
	cd dist && zip -qr ForeverBinds-$(VERSION).zip ForeverBinds
	@echo dist/ForeverBinds-$(VERSION).zip

clean:
	rm -rf dist
