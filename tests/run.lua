-- Headless tests: lua tests/run.lua .
local root = arg and arg[1] or "."
local passed, failed = 0, 0
local function check(c, what) if c then passed = passed + 1 else failed = failed + 1; print("FAIL: " .. what) end end
local function eq(a, b, what) check(a == b, what .. " (got " .. tostring(a) .. ", want " .. tostring(b) .. ")") end

-- A stand-in client: the current bindings, and a record of every SetBinding call.
local current = { { "MOVEFORWARD", "W" }, { "TURNLEFT", "A", "LEFT" }, { "ACTIONBUTTON1", "1" } }
local calls, saved = {}, 0
local handler
function CreateFrame() return { RegisterEvent = function() end, SetScript = function(_, _, fn) handler = fn end } end
function SetBinding(key, action) calls[#calls + 1] = { key, action } end
function SaveBindings() saved = saved + 1 end
function GetCurrentBindingSet() return 2 end
function GetNumBindings() return #current end
function GetBinding(i) local b = current[i]; return b[1], "Movement", b[2], b[3] end
C_Timer = { After = function(_, fn) fn() end }
SlashCmdList = {}
local printed = {}
print = function(s) printed[#printed + 1] = s end

local function load(db)
    ForeverBindsDB, calls, saved, printed = db, {}, 0, {}
    assert(loadfile(root .. "/ForeverBinds.lua"))()
end

-- A fresh install changes nothing: no built-in bindings.
load(nil)
handler()
eq(#calls, 0, "a fresh install sets no keys at login")
eq(saved, 0, "and saves no binding set")
eq(ForeverBinds.Apply(), nil, "apply with nothing saved does nothing")
eq(#calls, 0, "still no keys set")

-- The slash commands: /binds and /foreverbinds, never /fb (ForeverBots has it).
eq(SLASH_FOREVERBINDS1, "/binds", "/binds")
eq(SLASH_FOREVERBINDS2, "/foreverbinds", "/foreverbinds")
for k, v in pairs(_G) do
    if type(k) == "string" and k:match("^SLASH_") and v == "/fb" then check(false, "/fb is claimed by " .. k) end
end

-- Save takes every key of every binding, both slots.
SlashCmdList.FOREVERBINDS("save")
local b = ForeverBindsDB.bound
eq(b.W, "MOVEFORWARD", "first key saved")
eq(b.A, "TURNLEFT", "a binding's first key")
eq(b.LEFT, "TURNLEFT", "and its second key")
check(printed[1]:find("saved 4 bindings", 1, true) ~= nil, "save says how many")

-- Then every login reapplies the set.
calls = {}
handler()
eq(#calls, 4, "login reapplies the saved keys")
eq(saved, 1, "and saves the binding set")

-- A set saved by the old version (same saved variable, plus cleared keys) carries over.
load({ bound = { A = "TURNLEFT", D = "TURNRIGHT" }, unbound = { "LEFT", "RIGHT" } })
handler()
local set, cleared = {}, {}
for _, c in ipairs(calls) do if c[2] then set[c[1]] = c[2] else cleared[c[1]] = true end end
eq(set.A, "TURNLEFT", "an old saved set is reapplied")
check(cleared.LEFT and cleared.RIGHT, "and its cleared keys stay cleared")

-- Clear goes back to doing nothing.
SlashCmdList.FOREVERBINDS("clear")
calls = {}
handler()
eq(#calls, 0, "after clear, login sets nothing")

print = _G.print
io.write(string.format("%d passed, %d failed\n", passed, failed))
os.exit(failed == 0 and 0 or 1)
