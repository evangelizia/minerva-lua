--- name: Master Ranger Class
--- keywords: master ranger, ranger, class, sandsea rep, oasis
--- select[Rank up to 10]: Yes, No

-- Master Ranger class unlock, ported from
-- Other/Classes/REP-based/MasterRanger.cs (GetMR) in
-- refs/skua-scripts: buy the class (item 7260) from the Sandsea
-- Rep Shop (242 in sandsea) and rank it to 10. Cross-checked
-- against the wiki (tools/aqw-wiki: Master Ranger): 0 AC,
-- requires Sandsea rank 10. Skua assumes the rank already; this
-- port farms it first (bots/rep/sandsea), the way the Eternal
-- Inversionist port farms Eternal rank 10.
--
-- Reused instead of reimplemented: the Sandsea reputation farm,
-- the merge buy (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getMasterRanger(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local SandseaRep = require("bots.rep.sandsea")

local CLASS = "Master Ranger"
local CLASS_ITEM = 7260
local SHOP = 242
local SHOP_MAP = "sandsea"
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

function M.getMasterRanger(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Master Ranger: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Master Ranger" }) then
            return false, "Master Ranger owned but rank 10 not reached"
        end
        return true
    end

    if bot.faction("Sandsea").rank < REP_RANK then
        if not SandseaRep.main(REP_RANK) then
            return false, "Sandsea rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS_ITEM, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Master Ranger: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Master Ranger" }) then
        return false, "Master Ranger acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getMasterRanger

function M.main()
    local ok, err = M.getMasterRanger({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Master Ranger: " .. tostring(err))
        print("Master Ranger: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
