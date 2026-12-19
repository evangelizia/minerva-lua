--- name: Chaos Slayer Class
--- keywords: chaos slayer, class, chaos rep, drakath faced, new finale, mystic, berserker, cleric, thief
--- select[Variant]: Mystic, Berserker, Cleric, Thief
--- select[Rank up to 10]: Yes, No

-- Chaos Slayer class unlock, ported from
-- Other/Classes/REP-based/ChaosSlayer.cs (GetCS) in
-- refs/skua-scripts: finish the 13 Lords of Chaos saga (Skua's
-- LOC.Hero() finale), farm Chaos reputation to rank 10, buy the
-- chosen variant from shop 891 in newfinale, and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Chaos Slayer
-- Mystic (0 AC)): 0 AC, requires Chaos rank 10 and completion
-- of the Drakath Faced quest. Each variant is its own class
-- item and can be owned alongside the others.
--
-- Reused instead of reimplemented: the Chaos Lords story
-- aggregator (bots/story/chaos-lords/00-chaos-lords), the Chaos
-- reputation farm (bots/rep/chaos), the merge buy (lib/shared),
-- and the class rank-up farm (bots/farm/rank-up-class).
--
-- M.getChaosSlayer(opts) is exported for scripts that need a
-- variant; opts.variant is "Mystic" (default), "Berserker",
-- "Cleric" or "Thief", and opts.rankUp (default true) ranks the
-- variant to 10 after buying, and also ranks an owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local ChaosRep = require("bots.rep.chaos")
local ChaosLords = require("bots.story.chaos-lords.00-chaos-lords")

local SHOP = 891
local SHOP_MAP = "newfinale"
local REP_RANK = 10

local VARIANTS = {
    Mystic = 15401,
    Berserker = 15402,
    Thief = 15403,
    Cleric = 15459,
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function variantName(variant)
    return "Chaos Slayer " .. variant
end

function M.getChaosSlayer(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false
    local variant = opts.variant or "Mystic"
    local itemId = VARIANTS[variant]
    if not itemId then
        return false, "unknown Chaos Slayer variant: " .. tostring(variant)
    end
    local className = variantName(variant)

    if bot.inventory.owns(itemId) or bot.inventory.owns(className) then
        print(className .. ": already owned")
        if rankUp and not RankUp.rankUpClass(className, { label = className }) then
            return false, className .. " owned but rank 10 not reached"
        end
        return true
    end

    local called, result, callErr = pcall(ChaosLords.main)
    if not called then
        return false, "13 Lords of Chaos story: " .. tostring(result)
    end
    if result == false then
        return false, "13 Lords of Chaos story: " .. tostring(callErr)
    end

    if bot.faction("Chaos").rank < REP_RANK then
        if not ChaosRep.main(REP_RANK) then
            return false, "Chaos rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, className, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print(className .. ": acquired")

    if rankUp and not RankUp.rankUpClass(className, { label = className }) then
        return false, className .. " acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getChaosSlayer

function M.main()
    -- The rep-classes aggregator names its select longer; accept both.
    local variant = input("Variant", "")
    if variant == "" then variant = input("Chaos Slayer Variant", "Mystic") end
    local ok, err = M.getChaosSlayer({
        variant = variant,
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Chaos Slayer: " .. tostring(err))
        print("Chaos Slayer: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
