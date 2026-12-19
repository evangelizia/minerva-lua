--- name: Evolved Shaman Class
--- keywords: evolved shaman, class, arcangrove rep
--- select[Rank up to 10]: Yes, No

-- Evolved Shaman class unlock, ported from
-- Other/Classes/REP-based/EvolvedShaman.cs (GetES) in
-- refs/skua-scripts: farm Arcangrove reputation to rank 10 (bots.rep.arcangrove) then buy the class
--  from shop 214 in arcangrove and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Evolved Shaman):
-- 0 AC at Arcangrove rank 10. Same Arcangrove rep shop as Shaman, evolved row.
--
-- Reused instead of reimplemented: the Arcangrove reputation farm (bots.rep.arcangrove),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getEvolvedShaman(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local ArcangroveRep = require("bots.rep.arcangrove")

local CLASS = "Evolved Shaman"
local SHOP = 214
local SHOP_MAP = "arcangrove"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

function M.getEvolvedShaman(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Evolved Shaman: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Evolved Shaman" }) then
            return false, "Evolved Shaman owned but rank 10 not reached"
        end
        return true
    end

    if bot.faction("Arcangrove").rank < REP_RANK then
        if not ArcangroveRep.main(REP_RANK) then
            return false, "Arcangrove rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Evolved Shaman: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Evolved Shaman" }) then
        return false, "Evolved Shaman acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getEvolvedShaman

function M.main()
    local ok, err = M.getEvolvedShaman({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Evolved Shaman: " .. tostring(err))
        print("Evolved Shaman: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
