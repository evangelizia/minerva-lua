--- name: UndeadSlayer Class
--- keywords: undeadslayer, class, doomwood rep
--- select[Rank up to 10]: Yes, No

-- UndeadSlayer class unlock, ported from
-- Other/Classes/REP-based/UndeadSlayer[Mem].cs (GetUS) in
-- refs/skua-scripts: farm DoomWood reputation to rank 10 (bots.rep.doomwood) then buy the class
--  from shop 408 in necropolis and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: UndeadSlayer):
-- 0 AC at DoomWood rank 10. Member-only class (the [Mem] script in refs).
--
-- Reused instead of reimplemented: the DoomWood reputation farm (bots.rep.doomwood),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getUndeadSlayer(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local DoomwoodRep = require("bots.rep.doomwood")

local CLASS = "UndeadSlayer"
local SHOP = 408
local SHOP_MAP = "necropolis"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

function M.getUndeadSlayer(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("UndeadSlayer: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "UndeadSlayer" }) then
            return false, "UndeadSlayer owned but rank 10 not reached"
        end
        return true
    end

    if not engine.player.upgraded then
        return false, "UndeadSlayer is member only"
    end

    if bot.faction("DoomWood").rank < REP_RANK then
        if not DoomwoodRep.main(REP_RANK) then
            return false, "DoomWood rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("UndeadSlayer: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "UndeadSlayer" }) then
        return false, "UndeadSlayer acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getUndeadSlayer

function M.main()
    local ok, err = M.getUndeadSlayer({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("UndeadSlayer: " .. tostring(err))
        print("UndeadSlayer: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
