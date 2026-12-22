--- name: Sanctified Light of Destiny
--- keywords: sanctified light of destiny, slod, blod, blinding, light, destiny, platinum, gold, refined metal

-- Sanctified Light of Destiny, ported from
-- Good/BLoD/1SanctifiedLightofDestiny.cs: farm the Blinding Light
-- of Destiny (Fewest Hours method), upgrade Gold and Platinum to
-- their Destiny metals, then turn in quest 8112 with 300 Bone
-- Dust, 25 Loyal Spirit Orb and 5 Refined Metal off Cyworg. The
-- chain lives in bots/items/boosted/blinding-light-of-destiny
-- (M.getSanctified).

local IS_MAIN = bot.isMain()

local M = {}

local BLOD = require("bots.items.boosted.blinding-light-of-destiny")

function M.main()
    local ok, err, capped = BLOD.getSanctified()
    if not ok then
        print("SanctifiedLightOfDestiny: " .. tostring(err))
        print("SanctifiedLightOfDestiny: not acquired")
        return capped == true
    end
    return true
end

M.getSanctified = BLOD.getSanctified

if IS_MAIN then
    M.main()
end

return M
