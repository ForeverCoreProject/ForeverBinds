-- Forever Binds: the WoW: Forever client re-asserts its default MOVEMENT bindings after loading
-- bindings-cache.wtf, so A/D/Q/E/arrows revert even though the file is right. This reapplies the bindings you
-- saved a moment after you enter the world, overriding that reset.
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

function FB.Saved()
    local db = ForeverBindsDB
    if type(db.bound) ~= "table" then return nil end
    return db.bound, (type(db.unbound) == "table" and db.unbound or {})
end

-- Reapply the saved set. Returns how many keys it set, or nil when nothing is saved.
function FB.Apply()
    local bound, unbound = FB.Saved()
    if not bound then return nil end
    local n = 0
    for key, action in pairs(bound) do
        SetBinding(key, action)
        n = n + 1
    end
    for _, key in ipairs(unbound) do SetBinding(key) end   -- clear
    SaveBindings(GetCurrentBindingSet())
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
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function()
    if not FB.Saved() then return end
    if C_Timer and C_Timer.After then C_Timer.After(1.0, FB.Apply) else FB.Apply() end
end)

local function slash(msg)
    msg = (msg or ""):lower():gsub("%s+", "")
    if msg == "save" then
        say("saved " .. FB.Save() .. " bindings. They're reapplied every time you log in.")
    elseif msg == "apply" then
        local n = FB.Apply()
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
