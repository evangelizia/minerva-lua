--- name: Blade of Awe REP
--- keywords: blade of awe, boa, awe, rep, reputation, rank

-- Blade of Awe rank farm, the reputation half of Farm/REP/BladeofAweREP.cs.
-- Quest 2935 "Find the Hilt!" repeats for reputation off the Skeletal Vikings
-- in the Swordhaven crypt. The five-part chain that opens the Awe shop is
-- unlock() here, called by bots/items/boosted/blade-of-awe.lua before it buys the
-- blade; the rep loop alone does not need it. Owning the Blade of Awe means
-- the chain is already done, so unlock() skips it.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local BLADE_OF_AWE = 17585

-- Skua's UnlockBoA order. Escherion is invulnerable while the Staff of
-- Inversion stands, so that step fights him by name with the boss rules rather
-- than hunting the drop.
local CHAIN = {
    { id = 2933, map = "j6", items = { { "Stonewrit Found!", 1, "Sketchy Dragon" } } },
    { id = 2934, map = "gilead", items = { { "Handle Found!", 1, "Fire Elemental" } } },
    { id = 2935, map = "castleundead", items = { { "Hilt Found!", 1, "Skeletal Viking" } } },
    { id = 2936, map = "hydra", items = { { "Blade Found!", 1, "Hydra Head" } } },
    { id = 2937, map = "escherion", items = { { "Runes Found!", 1 } },
        kill = { target = "Escherion", rules = "rules.escherion" } },
}

local PHASES = {
    { quest = 2935, map = "castleundead", items = {
        { "Hilt Found!", 1, "Skeletal Viking" },
    } },
}

function M.unlock()
    if bot.inventory.owns(BLADE_OF_AWE) then
        print("Blade of Awe REP: Blade of Awe already owned, skipping unlock")
        return #CHAIN
    end
    local done = Rep.chain("Blade of Awe REP", CHAIN)
    print("Blade of Awe REP: " .. done .. " of " .. #CHAIN .. " finds turned in")
    return done
end

function M.main(rank)
    return Rep.farm({
        name = "Blade of Awe REP",
        faction = "Blade of Awe",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
