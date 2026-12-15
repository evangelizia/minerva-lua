--- name: Vigil Party Test
--- keywords: test, party, vigil, phase

-- Host-side test of the Vigil party phase. Every online follow or quest
-- account has to report ready before the host continues.

local IS_MAIN = bot.isMain()

local M = {}

function M.main()
    local members = bot.party.members()
    print("Vigil test: " .. #members .. " required: " .. table.concat(members, ", "))
    if #members < 2 then
        print("Vigil test: no online follow or quest members to wait for")
        return false
    end
    local ok, err = bot.party.prepare("Vigil", "party.vigil", { timeout = 60000 })
    if not ok then
        print("Vigil test: failed: " .. tostring(err))
        return false
    end
    print("Vigil test: all ready")
    return true
end

if IS_MAIN then
    M.main()
end

return M
