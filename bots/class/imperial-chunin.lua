--- name: Imperial Chunin Class
--- keywords: imperial chunin, class, yokai rep
--- select[Rank up to 10]: Yes, No

-- Imperial Chunin class unlock, ported from
-- Other/Classes/REP-based/ImperialChunin.cs (GetIC) in
-- refs/skua-scripts: farm Yokai reputation to rank 10 (bots.rep.yokai) then buy the class
--  from shop 95 in dragonkoiz and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Imperial Chunin):
-- 0 AC at Yokai rank 10. Same dragonkoiz shop Praxis buys the Imperial Chunin Clone from.
--
-- Reused instead of reimplemented: the Yokai reputation farm (bots.rep.yokai),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getImperialChunin(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local YokaiRep = require("bots.rep.yokai")

local CLASS = "Imperial Chunin"
local SHOP = 95
local SHOP_MAP = "dragonkoiz"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

function M.getImperialChunin(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Imperial Chunin: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Imperial Chunin" }) then
            return false, "Imperial Chunin owned but rank 10 not reached"
        end
        return true
    end

    if bot.faction("Yokai").rank < REP_RANK then
        if not YokaiRep.main(REP_RANK) then
            return false, "Yokai rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Imperial Chunin: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Imperial Chunin" }) then
        return false, "Imperial Chunin acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getImperialChunin

function M.main()
    local ok, err = M.getImperialChunin({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Imperial Chunin: " .. tostring(err))
        print("Imperial Chunin: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
