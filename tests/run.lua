-- Headless tests: lua tests/run.lua .
local root = arg and arg[1] or "."
local passed, failed = 0, 0
local function check(c, what) if c then passed = passed + 1 else failed = failed + 1; io.write("FAIL: " .. what .. "\n") end end
local function eq(a, b, what) check(a == b, what .. " (got " .. tostring(a) .. ", want " .. tostring(b) .. ")") end

-- A stand-in client: the bindings as a list (what GetBinding walks) and as key -> action (what GetBindingAction
-- reads and SetBinding changes), a record of every SetBinding call, the frame's events, and the hooks installed.
local list = { { "MOVEFORWARD", "W" }, { "TURNLEFT", "A", "LEFT" }, { "ACTIONBUTTON1", "1" } }
local keys, calls, saved, events, hooks, inCombat
local handler, frame
local function reset()
    keys = { W = "MOVEFORWARD", A = "TURNLEFT", LEFT = "TURNLEFT", ["1"] = "ACTIONBUTTON1" }
    calls, saved, events, hooks, inCombat = {}, 0, {}, {}, false
end
reset()
function CreateFrame()
    frame = {
        RegisterEvent = function(_, e) events[e] = true end,
        UnregisterEvent = function(_, e) events[e] = nil end,
        SetScript = function(_, _, fn) handler = fn end,
    }
    return frame
end
local function fire(event) handler(frame, event) end
function SetBinding(key, action) calls[#calls + 1] = { key, action }; keys[key] = action end
function GetBindingAction(key) return keys[key] or "" end
function SaveBindings() saved = saved + 1 end
function GetCurrentBindingSet() return 2 end
function GetNumBindings() return #list end
function GetBinding(i) local b = list[i]; return b[1], "Movement", b[2], b[3] end
function InCombatLockdown() return inCombat end
function hooksecurefunc(t, name, fn) hooks[#hooks + 1] = { t, name, fn } end
C_Timer = { After = function(_, fn) fn() end }
-- The client's own reset: its turn/strafe preset goes back on A and the arrows.
local function clientReset() keys.A, keys.LEFT = "STRAFELEFT", "STRAFELEFT" end
C_KeyBindings = { UpdateTurnStrafeBindingsForCharacter = clientReset }
SlashCmdList = {}
local printed = {}
print = function(s) printed[#printed + 1] = s end

local function load(db)
    reset()
    ForeverBindsDB, printed = db, {}
    assert(loadfile(root .. "/ForeverBinds.lua"))()
end

-- A fresh install changes nothing: no built-in bindings.
load(nil)
fire("PLAYER_ENTERING_WORLD")
clientReset()
fire("PLAYER_ENTERING_WORLD")
fire("NOTIFY_TURN_STRAFE_CHANGE")
eq(#calls, 0, "a fresh install sets no keys after a loading screen")
eq(saved, 0, "and saves no binding set")
eq(ForeverBinds.Apply(), nil, "apply with nothing saved does nothing")
eq(#calls, 0, "still no keys set")

-- The slash commands: /binds and /foreverbinds, never /fb (ForeverBots has it).
eq(SLASH_FOREVERBINDS1, "/binds", "/binds")
eq(SLASH_FOREVERBINDS2, "/foreverbinds", "/foreverbinds")
for k, v in pairs(_G) do
    if type(k) == "string" and k:match("^SLASH_") and v == "/fb" then check(false, "/fb is claimed by " .. k) end
end

-- It listens for every world load and for the client's own turn/strafe change.
check(events.PLAYER_ENTERING_WORLD, "listens for PLAYER_ENTERING_WORLD")
check(events.NOTIFY_TURN_STRAFE_CHANGE, "listens for NOTIFY_TURN_STRAFE_CHANGE")
eq(#hooks, 1, "hooks the client's turn/strafe reset")
eq(hooks[1] and hooks[1][2], "UpdateTurnStrafeBindingsForCharacter", "the hook is on UpdateTurnStrafeBindingsForCharacter")

-- Save takes every key of every binding, both slots. (The player sets their keys back first.)
keys.A, keys.LEFT = "TURNLEFT", "TURNLEFT"
SlashCmdList.FOREVERBINDS("save")
local b = ForeverBindsDB.bound
eq(b.W, "MOVEFORWARD", "first key saved")
eq(b.A, "TURNLEFT", "a binding's first key")
eq(b.LEFT, "TURNLEFT", "and its second key")
check(printed[1]:find("saved 4 bindings", 1, true) ~= nil, "save says how many")

-- A loading screen with nothing changed touches nothing.
calls, saved = {}, 0
fire("PLAYER_ENTERING_WORLD")
eq(#calls, 0, "nothing changed, nothing set")
eq(saved, 0, "and nothing saved")

-- Any loading screen (login, teleport, instance, battleground: the client cannot tell us which) after the client's
-- reset puts the saved keys back, and only those.
clientReset()
calls, saved = {}, 0
fire("PLAYER_ENTERING_WORLD")
eq(keys.A, "TURNLEFT", "a loading screen puts A back")
eq(keys.LEFT, "TURNLEFT", "and LEFT")
eq(#calls, 2, "only the two changed keys are set")
eq(saved, 1, "and the set is saved once")

-- The client's reset itself, wherever it comes from, is undone right after it runs.
calls = {}
C_KeyBindings.UpdateTurnStrafeBindingsForCharacter()   -- the unhooked client function
eq(keys.A, "STRAFELEFT", "the client reset A")
hooks[1][3]()                                           -- hooksecurefunc runs our function after it
eq(keys.A, "TURNLEFT", "the hook puts A back after the client's reset")

-- And so is the client's turn/strafe change event.
clientReset()
fire("NOTIFY_TURN_STRAFE_CHANGE")
eq(keys.A, "TURNLEFT", "NOTIFY_TURN_STRAFE_CHANGE puts A back")

-- In combat SetBinding is protected: wait for the fight to end, then restore.
clientReset()
inCombat, calls = true, {}
fire("PLAYER_ENTERING_WORLD")
eq(#calls, 0, "no keys set in combat")
check(events.PLAYER_REGEN_ENABLED, "waits for combat to end")
inCombat = false
fire("PLAYER_REGEN_ENABLED")
eq(keys.A, "TURNLEFT", "restored once combat ends")
check(not events.PLAYER_REGEN_ENABLED, "and stops waiting")

-- /binds apply sets every saved key, changed or not.
calls = {}
SlashCmdList.FOREVERBINDS("apply")
eq(#calls, 4, "apply sets every saved key")

-- A set saved by the old version (same saved variable, plus cleared keys) carries over.
load({ bound = { A = "TURNLEFT", D = "TURNRIGHT" }, unbound = { "LEFT", "RIGHT" } })
keys.RIGHT = "TURNRIGHT"
fire("PLAYER_ENTERING_WORLD")
local set, cleared = {}, {}
for _, c in ipairs(calls) do if c[2] then set[c[1]] = c[2] else cleared[c[1]] = true end end
eq(set.D, "TURNRIGHT", "an old saved set is reapplied")
check(cleared.LEFT and cleared.RIGHT, "and its cleared keys stay cleared")
eq(keys.LEFT, nil, "LEFT is unbound")

-- Clear goes back to doing nothing.
SlashCmdList.FOREVERBINDS("clear")
clientReset()
calls = {}
fire("PLAYER_ENTERING_WORLD")
hooks[1][3]()
fire("NOTIFY_TURN_STRAFE_CHANGE")
eq(#calls, 0, "after clear, a loading screen sets nothing")

print = _G.print
io.write(string.format("%d passed, %d failed\n", passed, failed))
os.exit(failed == 0 and 0 or 1)
