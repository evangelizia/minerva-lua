--- name: Bard Class
--- keywords: bard, class, mythsong rep
--- select[Rank up to 10]: Yes, No

-- Bard class unlock, ported from
-- Other/Classes/REP-based/Bard.cs (GetBard) in
-- refs/skua-scripts: farm Mythsong reputation to rank 4 (bots.rep.mythsong) then buy the class
--  from shop 186 in mythsong and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Bard):
-- 0 AC at Mythsong rank 4. Only rank 4 is needed, the way Skua farms MythsongREP(4).
--
-- Reused instead of reimplemented: the Mythsong reputation farm (bots.rep.mythsong),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getBard(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local MythsongRep = require("bots.rep.mythsong")

local CLASS = "Bard"
local SHOP = 186
local SHOP_MAP = "mythsong"
local REP_RANK = 4

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

function M.getBard(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Bard: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Bard" }) then
            return false, "Bard owned but rank 10 not reached"
        end
        return true
    end

    if bot.faction("Mythsong").rank < REP_RANK then
        if not MythsongRep.main(REP_RANK) then
            return false, "Mythsong rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Bard: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Bard" }) then
        return false, "Bard acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getBard

function M.main()
    local ok, err = M.getBard({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Bard: " .. tostring(err))
        print("Bard: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
