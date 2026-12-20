--- name: Arachnomancer Class
--- keywords: arachnomancer, class, ravenloss rep
--- select[Rank up to 10]: Yes, No

-- Arachnomancer class unlock, ported from
-- Other/Classes/REP-based/Arachnomancer.cs (GetArach) in
-- refs/skua-scripts: run the Ravenloss saga (bots.story.ravenloss-saga,
-- slot 156 through quest 3460; a no-op once complete) as Skua's
-- RavenlossSaga.DoAll() does, farm Ravenloss reputation to rank 10
-- (bots.rep.ravenloss), then buy the class from shop 850 in ravenloss and
-- rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Arachnomancer):
-- 0 AC at Ravenloss rank 10.
--
-- Reused instead of reimplemented: the Ravenloss saga, the Ravenloss
-- reputation farm (bots.rep.ravenloss), the merge buy (lib/shared), and
-- the class rank-up farm (bots/farm/rank-up-class).
--
-- M.getArachnomancer(opts) is exported for scripts that need the
-- class; opts.saga (default true) runs the Ravenloss saga first,
-- opts.rankUp (default true) ranks it to 10 after buying, and also ranks
-- an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local RavenlossRep = require("bots.rep.ravenloss")
local RavenlossSaga = require("bots.story.ravenloss-saga")

local CLASS = "Arachnomancer"
local SHOP = 850
local SHOP_MAP = "ravenloss"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

function M.getArachnomancer(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Arachnomancer: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Arachnomancer" }) then
            return false, "Arachnomancer owned but rank 10 not reached"
        end
        return true
    end

    if opts.saga ~= false then
        local called, result = pcall(RavenlossSaga.main)
        if not called then
            return false, "Ravenloss Saga: " .. tostring(result)
        end
        if result == false then
            return false, "Ravenloss Saga did not complete"
        end
    end

    if bot.faction("Ravenloss").rank < REP_RANK then
        if not RavenlossRep.main(REP_RANK) then
            return false, "Ravenloss rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Arachnomancer: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Arachnomancer" }) then
        return false, "Arachnomancer acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getArachnomancer

function M.main()
    local ok, err = M.getArachnomancer({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Arachnomancer: " .. tostring(err))
        print("Arachnomancer: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
