-- Forever Binds: the WoW: Forever client re-asserts its default MOVEMENT bindings every time the world loads (login,
-- /reload, and every loading screen after that: a teleport, a portal, an instance or battleground, a GM .tele). Its
-- own turn/strafe code (C_KeyBindings.UpdateTurnStrafeBindingsForCharacter, run after PLAYER_ENTERING_WORLD) puts its
-- preset back on A/D/Q/E and the arrows, so those revert even though bindings-cache.wtf is right. The server's fix
-- (ForeverCore #513) only covers login. This reapplies the bindings you saved after any of those transitions.
--
-- It does nothing until you save a set: there are no built-in bindings, so installing it never changes anyone's
-- keys by itself.
--   /binds save    remember your CURRENT bindings as the set to restore (per character)
--   /binds apply   reapply the saved set now
--   /binds list    show what will be restored
--   /binds clear   forget the saved set (ForeverBinds goes back to doing nothing)
-- /foreverbinds works too. (Not /fb: ForeverBots uses it.)

ForeverBindsDB = ForeverBindsDB or {}
local FB = {}
_G.ForeverBinds = FB

local PREFIX = "|cff33ff99ForeverBinds|r: "
local function say(msg) print(PREFIX .. msg) end

-- After a world load the client's reset can land a moment later than the event, and later still on a slow load, so
-- the saved set is checked several times while things settle. Each check only touches keys that differ.
FB.SETTLE = { 1, 3, 9 }

function FB.Saved()
    local db = ForeverBindsDB
    if type(db.bound) ~= "table" then return nil end
    return db.bound, (type(db.unbound) == "table" and db.unbound or {})
end

local function actionOf(key)
    if not GetBindingAction then return nil end
    return GetBindingAction(key) or ""
end

-- Reapply the saved set. With force, every saved key is set; otherwise only keys whose action differs, and the set is
-- saved only if something changed. Returns how many keys it set, or nil when nothing is saved.
function FB.Apply(force)
    local bound, unbound = FB.Saved()
    if not bound then return nil end
    local n = 0
    for key, action in pairs(bound) do
        if force or actionOf(key) ~= action then
            SetBinding(key, action)
            n = n + 1
        end
    end
    for _, key in ipairs(unbound) do   -- clear
        if force or actionOf(key) ~= "" then
            SetBinding(key)
            n = n + 1
        end
    end
    if n > 0 then SaveBindings(GetCurrentBindingSet()) end
    return n
end

-- Remember the current bindings. Keys bound now are restored; keys the player cleared stay cleared.
function FB.Save()
    local bound = {}
    for i = 1, GetNumBindings() do
        local cmd, _, k1, k2 = GetBinding(i)
        if cmd and cmd ~= "" then
            if k1 and k1 ~= "" then bound[k1] = cmd end
            if k2 and k2 ~= "" then bound[k2] = cmd end
        end
    end
    ForeverBindsDB.bound = bound
    ForeverBindsDB.unbound = ForeverBindsDB.unbound or {}
    local n = 0
    for _ in pairs(bound) do n = n + 1 end
    return n
end

function FB.Clear()
    ForeverBindsDB.bound, ForeverBindsDB.unbound = nil, nil
end

local f = CreateFrame("Frame")
local waitingForCombat = false

local function after(sec, fn)
    if C_Timer and C_Timer.After then C_Timer.After(sec, fn) else fn() end
end

-- SetBinding is protected in combat (a loading screen can end in one): wait for the fight to end.
local function restore()
    if not FB.Saved() then return end
    if InCombatLockdown and InCombatLockdown() then
        if not waitingForCombat then
            waitingForCombat = true
            f:RegisterEvent("PLAYER_REGEN_ENABLED")
        end
        return
    end
    FB.Apply()
end

local function settle()
    if not FB.Saved() then return end
    for _, sec in ipairs(FB.SETTLE) do after(sec, restore) end
end

f:RegisterEvent("PLAYER_ENTERING_WORLD")    -- every world load, whatever caused it
pcall(f.RegisterEvent, f, "LOADING_SCREEN_DISABLED")
pcall(f.RegisterEvent, f, "NOTIFY_TURN_STRAFE_CHANGE")   -- the client changed its turn/strafe keys
f:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_REGEN_ENABLED" then
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        waitingForCombat = false
        restore()
    elseif event == "NOTIFY_TURN_STRAFE_CHANGE" then
        after(0.5, restore)
    else
        settle()
    end
end)

-- The reset itself: put the saved set back right after the client's turn/strafe code runs, whatever triggered it.
-- Deferred to the next frame so our SetBinding calls are not part of the client's call.
if hooksecurefunc and C_KeyBindings and type(C_KeyBindings.UpdateTurnStrafeBindingsForCharacter) == "function" then
    pcall(hooksecurefunc, C_KeyBindings, "UpdateTurnStrafeBindingsForCharacter", function() after(0, restore) end)
end

local function slash(msg)
    msg = (msg or ""):lower():gsub("%s+", "")
    if msg == "save" then
        say("saved " .. FB.Save() .. " bindings. They're reapplied after every login and loading screen.")
    elseif msg == "apply" then
        local n = FB.Apply(true)
        say(n and ("reapplied " .. n .. " bindings.") or "nothing saved yet. Set your keys, then /binds save.")
    elseif msg == "list" then
        local bound, unbound = FB.Saved()
        if not bound then return say("nothing saved yet. Set your keys, then /binds save.") end
        say("restores:")
        local keys = {}
        for k in pairs(bound) do keys[#keys + 1] = k end
        table.sort(keys)
        for _, k in ipairs(keys) do print("  " .. k .. " = " .. bound[k]) end
        for _, k in ipairs(unbound) do print("  " .. k .. " = (unbound)") end
    elseif msg == "clear" then
        FB.Clear()
        say("forgot the saved bindings. ForeverBinds does nothing until you /binds save again.")
    else
        say("/binds save | apply | list | clear")
    end
end

SLASH_FOREVERBINDS1 = "/binds"
SLASH_FOREVERBINDS2 = "/foreverbinds"
SlashCmdList.FOREVERBINDS = slash
