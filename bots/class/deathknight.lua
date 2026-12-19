--- name: DeathKnight Class
--- keywords: deathknight, class, doomwood rep
--- select[Rank up to 10]: Yes, No

-- DeathKnight class unlock, ported from
-- Other/Classes/REP-based/DeathKnight.cs (GetDK) in
-- refs/skua-scripts: farm DoomWood reputation to rank 10 (bots.rep.doomwood) then buy the class
--  from shop 408 in necropolis and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: DeathKnight):
-- 0 AC at DoomWood rank 10. Member-only class: Skua returns without doing anything on free accounts.
--
-- Reused instead of reimplemented: the DoomWood reputation farm (bots.rep.doomwood),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getDeathKnight(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local DoomwoodRep = require("bots.rep.doomwood")

local CLASS = "DeathKnight"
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

function M.getDeathKnight(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("DeathKnight: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "DeathKnight" }) then
            return false, "DeathKnight owned but rank 10 not reached"
        end
        return true
    end

    if not engine.player.upgraded then
        return false, "DeathKnight is member only"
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
    print("DeathKnight: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "DeathKnight" }) then
        return false, "DeathKnight acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getDeathKnight

function M.main()
    local ok, err = M.getDeathKnight({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("DeathKnight: " .. tostring(err))
        print("DeathKnight: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
