--- name: Horc Evader Class
--- keywords: horc evader, class, horc rep
--- select[Rank up to 10]: Yes, No

-- Horc Evader class unlock, ported from
-- Other/Classes/REP-based/HorcEvader.cs (GetHE) in
-- refs/skua-scripts: farm Horc reputation to rank 10 (bots.rep.horc) then buy the class
--  from shop 308 in bloodtusk and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Horc Evader):
-- 0 AC at Horc rank 10. Skua assumes the Horc rank already (bare buy in refs).
--
-- Reused instead of reimplemented: the Horc reputation farm (bots.rep.horc),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getHorcEvader(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local HorcRep = require("bots.rep.horc")

local CLASS = "Horc Evader"
local SHOP = 308
local SHOP_MAP = "bloodtusk"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

function M.getHorcEvader(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Horc Evader: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Horc Evader" }) then
            return false, "Horc Evader owned but rank 10 not reached"
        end
        return true
    end

    if bot.faction("Horc").rank < REP_RANK then
        if not HorcRep.main(REP_RANK) then
            return false, "Horc rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Horc Evader: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Horc Evader" }) then
        return false, "Horc Evader acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getHorcEvader

function M.main()
    local ok, err = M.getHorcEvader({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Horc Evader: " .. tostring(err))
        print("Horc Evader: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
