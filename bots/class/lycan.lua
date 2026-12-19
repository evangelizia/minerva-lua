--- name: Lycan Class
--- keywords: lycan, class, lycan rep
--- select[Rank up to 10]: Yes, No

-- Lycan class unlock, ported from
-- Other/Classes/REP-based/Lycan.cs (GetLycan) in
-- refs/skua-scripts: farm Lycan reputation to rank 10 (bots.rep.lycan) then buy the class
--  from shop 161 in lycan and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Lycan):
-- 0 AC at Lycan rank 10. Skua farms Lycan rep first the same way.
--
-- Reused instead of reimplemented: the Lycan reputation farm (bots.rep.lycan),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getLycan(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local LycanRep = require("bots.rep.lycan")

local CLASS = "Lycan"
local SHOP = 161
local SHOP_MAP = "lycan"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

function M.getLycan(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Lycan: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Lycan" }) then
            return false, "Lycan owned but rank 10 not reached"
        end
        return true
    end

    if bot.faction("Lycan").rank < REP_RANK then
        if not LycanRep.main(REP_RANK) then
            return false, "Lycan rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Lycan: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Lycan" }) then
        return false, "Lycan acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getLycan

function M.main()
    local ok, err = M.getLycan({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Lycan: " .. tostring(err))
        print("Lycan: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
