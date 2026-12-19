--- name: Glacial Berserker Class
--- keywords: glacial berserker, class, glacera rep
--- select[Rank up to 10]: Yes, No

-- Glacial Berserker class unlock, ported from
-- Other/Classes/REP-based/GlacialBerserker.cs (GetGB) in
-- refs/skua-scripts: run the Glacera story, farm Glacera reputation to rank 10 (bots.rep.glacera) then buy the class
-- (either variant) from shop 1339 in icewindpass and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Glacial Berserker):
-- 0 AC at Glacera rank 10. Skua runs the Glacera story (Glacera.DoAll) then FrostVal Glacera rep; either class variant (38049/38084) counts as owned.
--
-- Reused instead of reimplemented: the Glacera story aggregator (bots/story/glacera/00-glacera), the Glacera reputation farm (bots.rep.glacera),  the merge buy
-- (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getGlacialBerserker(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local GlaceraRep = require("bots.rep.glacera")
local GlaceraStory = require("bots.story.glacera.00-glacera")

local CLASS = "Glacial Berserker"
local SHOP = 1339
local SHOP_MAP = "icewindpass"
local VARIANT_ITEMS = { 38049, 38084 }
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    for _, itemId in ipairs(VARIANT_ITEMS) do
        if bot.inventory.owns(itemId) then return true end
    end
    return bot.inventory.owns(CLASS)
end

function M.getGlacialBerserker(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Glacial Berserker: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Glacial Berserker" }) then
            return false, "Glacial Berserker owned but rank 10 not reached"
        end
        return true
    end

    if not GlaceraStory.main() then
        return false, "Glacera story not complete"
    end

    if bot.faction("Glacera").rank < REP_RANK then
        if not GlaceraRep.main(REP_RANK) then
            return false, "Glacera rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Glacial Berserker: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Glacial Berserker" }) then
        return false, "Glacial Berserker acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getGlacialBerserker

function M.main()
    local ok, err = M.getGlacialBerserker({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Glacial Berserker: " .. tostring(err))
        print("Glacial Berserker: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
