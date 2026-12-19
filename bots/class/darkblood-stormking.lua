--- name: Darkblood StormKing Class
--- keywords: darkblood stormking, class, thunderforge rep
--- select[Rank up to 10]: Yes, No

-- Darkblood StormKing class unlock, ported from
-- Other/Classes/REP-based/DarkbloodStormKing.cs (GetDSK) in
-- refs/skua-scripts: farm ThunderForge reputation to rank 10 (bots.rep.thunderforge) then buy the class
--  from shop 544 in stormtemple and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Darkblood StormKing):
-- 0 AC at ThunderForge rank 10. Skua assumes the ThunderForge rank already (bare buy in refs).
--
-- Reused instead of reimplemented: the ThunderForge reputation farm (bots.rep.thunderforge),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getDarkbloodStormKing(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local ThunderforgeRep = require("bots.rep.thunderforge")

local CLASS = "Darkblood StormKing"
local SHOP = 544
local SHOP_MAP = "stormtemple"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

function M.getDarkbloodStormKing(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Darkblood StormKing: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Darkblood StormKing" }) then
            return false, "Darkblood StormKing owned but rank 10 not reached"
        end
        return true
    end

    if bot.faction("ThunderForge").rank < REP_RANK then
        if not ThunderforgeRep.main(REP_RANK) then
            return false, "ThunderForge rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Darkblood StormKing: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Darkblood StormKing" }) then
        return false, "Darkblood StormKing acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getDarkbloodStormKing

function M.main()
    local ok, err = M.getDarkbloodStormKing({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Darkblood StormKing: " .. tostring(err))
        print("Darkblood StormKing: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
