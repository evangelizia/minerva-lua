--- name: BeastMaster Class
--- keywords: beastmaster, class, beastmaster rep
--- select[Rank up to 10]: Yes, No

-- BeastMaster class unlock, ported from
-- Other/Classes/REP-based/BeastMaster[Mem].cs (GetBM) in
-- refs/skua-scripts: farm BeastMaster reputation to rank 10 (bots.rep.beastmaster) then buy the class
--  from shop 976 in northpointe and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: BeastMaster):
-- 0 AC at BeastMaster rank 10. Member-only class (the [Mem] script in refs); Skua assumes the BeastMaster rank already.
--
-- Reused instead of reimplemented: the BeastMaster reputation farm (bots.rep.beastmaster),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getBeastMaster(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local BeastMasterRep = require("bots.rep.beastmaster")

local CLASS = "BeastMaster"
local SHOP = 976
local SHOP_MAP = "northpointe"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

function M.getBeastMaster(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("BeastMaster: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "BeastMaster" }) then
            return false, "BeastMaster owned but rank 10 not reached"
        end
        return true
    end

    if not engine.player.upgraded then
        return false, "BeastMaster is member only"
    end

    if bot.faction("BeastMaster").rank < REP_RANK then
        if not BeastMasterRep.main(REP_RANK) then
            return false, "BeastMaster rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("BeastMaster: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "BeastMaster" }) then
        return false, "BeastMaster acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getBeastMaster

function M.main()
    local ok, err = M.getBeastMaster({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("BeastMaster: " .. tostring(err))
        print("BeastMaster: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
