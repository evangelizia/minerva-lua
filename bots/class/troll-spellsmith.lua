--- name: Troll Spellsmith Class
--- keywords: troll spellsmith, class, troll rep
--- select[Rank up to 10]: Yes, No

-- Troll Spellsmith class unlock, ported from
-- Other/Classes/REP-based/TrollSpellsmith.cs (GetTS) in
-- refs/skua-scripts: farm Troll reputation to rank 10 (bots.rep.troll) then buy the class
--  from shop 306 in bloodtusk and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Troll Spellsmith):
-- 0 AC at Troll rank 10. Skua assumes the Troll rank already (bare buy in refs).
--
-- Reused instead of reimplemented: the Troll reputation farm (bots.rep.troll),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getTrollSpellsmith(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local TrollRep = require("bots.rep.troll")

local CLASS = "Troll Spellsmith"
local SHOP = 306
local SHOP_MAP = "bloodtusk"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

function M.getTrollSpellsmith(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Troll Spellsmith: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Troll Spellsmith" }) then
            return false, "Troll Spellsmith owned but rank 10 not reached"
        end
        return true
    end

    if bot.faction("Troll").rank < REP_RANK then
        if not TrollRep.main(REP_RANK) then
            return false, "Troll rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Troll Spellsmith: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Troll Spellsmith" }) then
        return false, "Troll Spellsmith acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getTrollSpellsmith

function M.main()
    local ok, err = M.getTrollSpellsmith({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Troll Spellsmith: " .. tostring(err))
        print("Troll Spellsmith: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
