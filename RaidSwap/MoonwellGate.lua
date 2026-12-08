-- Moonwell gate: the addon works only on Moonwell servers.
--
-- Proof that the server is Moonwell, any one of:
--   * the realmlist points to moonwell (login.moonwell.su);
--   * the server sent the "SMSG_MWT_VER" addon whisper, which every Moonwell
--     server sends at login;
--   * this character was confirmed earlier (the whisper is not repeated after
--     a /reload, so a confirmed character is kept in a per-character saved
--     variable).
--
-- MoonwellGate_Watch(savedName, onConfirm) calls onConfirm once, after
-- PLAYER_LOGIN, as soon as the server is known to be Moonwell. On any other
-- server onConfirm is never called.

if not MoonwellGate_Watch then
    local function RealmListIsMoonwell()
        local realmList = GetCVar("realmList") or ""
        return string.find(string.lower(realmList), "moonwell", 1, true) ~= nil
    end

    function MoonwellGate_Watch(savedName, onConfirm)
        local loggedIn, proven, done = false, false, false
        local watcher = CreateFrame("Frame")

        local function TryConfirm()
            if done or not loggedIn then return end
            if not (proven or getglobal(savedName) or RealmListIsMoonwell()) then return end
            done = true
            setglobal(savedName, true)
            watcher:UnregisterAllEvents()
            onConfirm()
        end

        watcher:RegisterEvent("PLAYER_LOGIN")
        watcher:RegisterEvent("CHAT_MSG_ADDON")
        watcher:SetScript("OnEvent", function()
            if event == "PLAYER_LOGIN" then
                loggedIn = true
            elseif event == "CHAT_MSG_ADDON" and arg1 == "SMSG_MWT_VER" then
                proven = true
            end
            TryConfirm()
        end)
    end
end
