--- name: Eternal Inversionist Class
--- keywords: eternal inversionist, elemental inversionist, class, eternal rep, fourth dimensional pyramid, fourdpyramid, sekt
--- select[Rank up to 10]: Yes, No

-- Eternal Inversionist class unlock, ported from
-- Other/Classes/REP-based/EternalInversionist.cs (GetEI) in
-- refs/skua-scripts: run the Fourth Dimensional Pyramid story,
-- then buy the class (item 35602) from the 4D Pyramid Rep shop
-- (1275 in fourdpyramid) and rank it to 10. Cross-checked
-- against the wiki (tools/aqw-wiki: 4D Pyramid Rep shop,
-- Eternal Inversionist (Class) (0 AC)): the merge row is 0 AC
-- at Eternal reputation rank 10, with no item costs. There is
-- no quest turn-in that rewards the class.
--
-- Reused instead of reimplemented: the pyramid story chapter
-- (bots/story/throne-of-darkness/10-fourth-dimensional-pyramid,
-- quests 5189-5212), the Eternal reputation farm
-- (bots/rep/eternal, which Skua assumes already ranked), the
-- merge buy (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class). Skua's GearStore enhancement save
-- around the rank-up is not ported, as in the other class ports.
--
-- M.getEternalInversionist(opts) is exported for scripts that
-- need the class; opts.rankUp (default true) ranks it to 10
-- after buying, and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local EternalRep = require("bots.rep.eternal")
local PyramidStory = require("bots.story.throne-of-darkness.10-fourth-dimensional-pyramid")

local CLASS = "Eternal Inversionist"
local CLASS_ITEM = 35602
local SHOP = 1275
local SHOP_MAP = "fourdpyramid"
local ETERNAL_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS_ITEM)
        or bot.inventory.owns(CLASS)
end

function M.getEternalInversionist(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Eternal Inversionist: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Eternal Inversionist" }) then
            return false, "Eternal Inversionist owned but rank 10 not reached"
        end
        return true
    end

    local called, result, callErr = pcall(PyramidStory.main)
    if not called then
        return false, "Fourth Dimensional Pyramid story: " .. tostring(result)
    end
    if result == false then
        return false, "Fourth Dimensional Pyramid story: " .. tostring(callErr)
    end

    if bot.faction("Eternal").rank < ETERNAL_RANK then
        if not EternalRep.main(ETERNAL_RANK) then
            return false, "Eternal rank " .. ETERNAL_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS_ITEM, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Eternal Inversionist: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Eternal Inversionist" }) then
        return false, "Eternal Inversionist acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getEternalInversionist

function M.main()
    local ok, err = M.getEternalInversionist({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Eternal Inversionist: " .. tostring(err))
        print("Eternal Inversionist: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
