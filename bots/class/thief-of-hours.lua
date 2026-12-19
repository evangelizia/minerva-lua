--- name: Thief of Hours Class
--- keywords: thief of hours, class, chronospan rep
--- select[Rank up to 10]: Yes, No

-- Thief of Hours class unlock, ported from
-- Other/Classes/REP-based/ThiefOfHours.cs (GetToH) in
-- refs/skua-scripts: farm ChronoSpan reputation to rank 10 (bots.rep.chronospan) then buy the class
--  from shop 439 in thespan and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Thief of Hours):
-- 0 AC at ChronoSpan rank 10. Same thespan shop Praxis buys the Thief of Hours Armor from.
--
-- Reused instead of reimplemented: the ChronoSpan reputation farm (bots.rep.chronospan),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getThiefOfHours(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local ChronospanRep = require("bots.rep.chronospan")

local CLASS = "Thief of Hours"
local SHOP = 439
local SHOP_MAP = "thespan"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

function M.getThiefOfHours(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Thief of Hours: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Thief of Hours" }) then
            return false, "Thief of Hours owned but rank 10 not reached"
        end
        return true
    end

    if bot.faction("ChronoSpan").rank < REP_RANK then
        if not ChronospanRep.main(REP_RANK) then
            return false, "ChronoSpan rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Thief of Hours: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Thief of Hours" }) then
        return false, "Thief of Hours acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getThiefOfHours

function M.main()
    local ok, err = M.getThiefOfHours({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Thief of Hours: " .. tostring(err))
        print("Thief of Hours: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
