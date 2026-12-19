--- name: Royal BattleMage Class
--- keywords: royal battlemage, class, swordhaven rep
--- select[Rank up to 10]: Yes, No

-- Royal BattleMage class unlock, ported from
-- Other/Classes/REP-based/RoyalBattleMage.cs (GetRBM) in
-- refs/skua-scripts: farm Swordhaven reputation to rank 10 (bots.rep.swordhaven) then buy the class
--  from shop 702 in castle and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Royal BattleMage):
-- 0 AC at Swordhaven rank 10. Skua assumes the Swordhaven rank already (bare buy in refs).
--
-- Reused instead of reimplemented: the Swordhaven reputation farm (bots.rep.swordhaven),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getRoyalBattleMage(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local SwordhavenRep = require("bots.rep.swordhaven")

local CLASS = "Royal BattleMage"
local SHOP = 702
local SHOP_MAP = "castle"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

function M.getRoyalBattleMage(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Royal BattleMage: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Royal BattleMage" }) then
            return false, "Royal BattleMage owned but rank 10 not reached"
        end
        return true
    end

    if bot.faction("Swordhaven").rank < REP_RANK then
        if not SwordhavenRep.main(REP_RANK) then
            return false, "Swordhaven rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Royal BattleMage: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Royal BattleMage" }) then
        return false, "Royal BattleMage acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getRoyalBattleMage

function M.main()
    local ok, err = M.getRoyalBattleMage({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Royal BattleMage: " .. tostring(err))
        print("Royal BattleMage: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
