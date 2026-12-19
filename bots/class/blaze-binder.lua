--- name: Blaze Binder Class
--- keywords: blaze binder, blazebinder, bb, class, tier 2, fireforge, pyromancer, darkness sigil, flame sigil, doomwood, embersea
--- select[Rank up to 10]: Yes, No

-- Blaze Binder class unlock, ported from
-- Other/Classes/Daily-Classes/BlazeBinder.cs (GetClass): own the
-- Pyromancer merge class first, because the Pyromancer Sigils shop
-- (1142 in fireforge) only sells to its owners; then Doomwood and
-- Embersea rank 10 for the two sigils, buy both sigils, merge the
-- class from shop 1140 in fireforge, and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Blaze Binder
-- (Merge), Blaze Binder Rep Class, Pyromancer Sigils, Darkness
-- Sigil, Flame Sigil): the merge is 1x Darkness Sigil + 1x Flame
-- Sigil with no gold or AC cost and no rank gate on the class row;
-- each sigil is 0 AC at Doomwood rank 10 and Embersea rank 10.
--
-- Reused instead of reimplemented: the Pyromancer acquire
-- (bots/class/pyromancer, with rankUp = false, since ownership
-- alone opens the sigils shop), the DoomWood and Embersea
-- reputation farms (bots/rep/doomwood, bots/rep/embersea; Embersea
-- needs no Fire Island story, its fallback phase covers a locked
-- story quest), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- Not ported, matching the other class ports: Skua's 1-class-point
-- Pyromancer kill in Noobshire (the wiki gates the sigils shop on
-- owning the merge class, not on its rank) and its
-- EquipClass/GearStore enhance swaps (fights use the equipped
-- class, so bring a solo-capable class for the hunts).
--
-- M.getBlazeBinder(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Pyromancer = require("bots.class.pyromancer")
local DoomwoodRep = require("bots.rep.doomwood")
local EmberseaRep = require("bots.rep.embersea")
local RankUp = require("bots.farm.rank-up-class")

local CLASS = "Blaze Binder"
local SHOP = 1140
local SIGIL_SHOP = 1142
local SIGIL_MAP = "fireforge"
local DARKNESS_SIGIL = "Darkness Sigil"
local FLAME_SIGIL = "Flame Sigil"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function ensureSigil(name)
    if Shared.ensureBag(name, 1) then return true end
    local before = bot.inventory.count(name)
    local called, bought, err = pcall(function()
        return bot.shop(SIGIL_SHOP, SIGIL_MAP):buy(name, 1)
    end)
    if not called then
        return false, "shop " .. SIGIL_SHOP .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    if not Shared.waitFor(name, before + 1, { timeout = 5000 }) then
        return false, name .. " did not arrive after buying it"
    end
    return true
end

local function buyClass()
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, SIGIL_MAP):buy(CLASS, 1)
    end)
    if not called then
        return false, "shop " .. SHOP .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    local spent = 0
    while not bot.inventory.owns(CLASS) and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(CLASS) then
        return false, "the class did not arrive after buying it"
    end
    return true
end

function M.getBlazeBinder(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if bot.inventory.owns(CLASS) then
        print("Blaze Binder: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Blaze Binder" }) then
            return false, "Blaze Binder owned but rank 10 not reached"
        end
        return true
    end

    local ok, err = Pyromancer.getPyromancer({ rankUp = false })
    if not ok then
        return false, "Pyromancer: " .. tostring(err)
    end

    if not DoomwoodRep.main(REP_RANK) then
        return false, "DoomWood reputation did not reach rank " .. REP_RANK
    end
    if not EmberseaRep.main(REP_RANK) then
        return false, "Embersea reputation did not reach rank " .. REP_RANK
    end

    ok, err = ensureSigil(DARKNESS_SIGIL)
    if not ok then return false, err end

    ok, err = ensureSigil(FLAME_SIGIL)
    if not ok then return false, err end

    local bought, buyErr = buyClass()
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Blaze Binder: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Blaze Binder" }) then
        return false, "Blaze Binder acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getBlazeBinder

function M.main()
    local ok, err = M.getBlazeBinder({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Blaze Binder: " .. tostring(err))
        print("Blaze Binder: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
