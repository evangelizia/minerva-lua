--- name: Elemental Dracomancer Class
--- keywords: elemental dracomancer, class, etherstorm rep
--- select[Rank up to 10]: Yes, No

-- Elemental Dracomancer class unlock, ported from
-- Other/Classes/REP-based/ElementalDracomancer.cs (GetED) in
-- refs/skua-scripts: farm Etherstorm reputation to rank 10 (bots.rep.etherstorm) then buy the class
-- (item 11272) from shop 1285 in dragontown and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Elemental Dracomancer):
-- 0 AC at Etherstorm rank 10. Skua assumes the Etherstorm rank already (bare buy in refs).
--
-- Reused instead of reimplemented: the Etherstorm reputation farm (bots.rep.etherstorm),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getElementalDracomancer(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local EtherstormRep = require("bots.rep.etherstorm")

local CLASS = "Elemental Dracomancer"
local SHOP = 1285
local SHOP_MAP = "dragontown"
local CLASS_ITEM = 11272
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS_ITEM)
        or bot.inventory.owns(CLASS)
end

function M.getElementalDracomancer(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Elemental Dracomancer: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Elemental Dracomancer" }) then
            return false, "Elemental Dracomancer owned but rank 10 not reached"
        end
        return true
    end

    if bot.faction("Etherstorm").rank < REP_RANK then
        if not EtherstormRep.main(REP_RANK) then
            return false, "Etherstorm rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS_ITEM, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Elemental Dracomancer: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Elemental Dracomancer" }) then
        return false, "Elemental Dracomancer acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getElementalDracomancer

function M.main()
    local ok, err = M.getElementalDracomancer({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Elemental Dracomancer: " .. tostring(err))
        print("Elemental Dracomancer: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
