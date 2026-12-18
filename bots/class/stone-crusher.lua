--- name: StoneCrusher Class
--- keywords: stonecrusher, stone crusher, sc, class, gaiazor, brightoak, mythsong, arcangrove, earths song token, shaman armor, kimberly
--- select[Rank up to 10]: Yes, No

-- StoneCrusher class unlock, ported from
-- Other/Classes/REP-based/StoneCrusher.cs (GetSC): the Kimberly arc,
-- the full Brightoak story, Mythsong rank 10, then buy the class
-- (item 33394) from merge shop 1210 in Gaiazor and rank it to 10.
--
-- Cross-checked against the wiki (tools/aqw-wiki: Stonecrusher Class
-- Merge Shop, StoneCrusher (Merge), Earth's Song Token, Shaman
-- Armor): the shop opens after Defeat the Gaiazor (4810); the merge
-- row needs Brightoak rank 10, 1x Earth's Song Token, 1x Shaman
-- Armor and 100,000 gold. The token (50,000 gold, Mythsong rank 10)
-- and the Shaman Armor (50,000 gold, Arcangrove rank 10) are sold in
-- the same shop. Skua gets the Brightoak and Arcangrove ranks, the
-- ingredient buys and the gold inside BuyItem/GetItemReq; here those
-- are explicit steps before the merge buy.
--
-- Reused instead of reimplemented: Kimberly
-- (bots/story/chaos-lords/05-kimberly) and the Brightoak story
-- (bots/story/queen-of-monsters/10-brightoak), pcall-wrapped because
-- they raise on failure; the Mythsong, Brightoak and Arcangrove
-- reputation farms (bots/rep/*); and the class rank-up farm
-- (bots/farm/rank-up-class). Kimberly only, as in Skua: earlier
-- Chaos chapters are assumed done.
--
-- Not ported, matching the other class ports: Skua's
-- EquipClass(Farm) and reputation boost inside MythsongREP (fights
-- use the equipped class, so bring a solo-capable class for the
-- Kimberly and Gaiazor bosses), and its gold farm (the 200,000 gold
-- the three buys cost must already be held; each buy stops and says
-- so when it is not).
--
-- M.getStoneCrusher(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Kimberly = require("bots.story.chaos-lords.05-kimberly")
local BrightoakStory = require("bots.story.queen-of-monsters.10-brightoak")
local MythsongRep = require("bots.rep.mythsong")
local BrightoakRep = require("bots.rep.brightoak")
local ArcangroveRep = require("bots.rep.arcangrove")
local RankUp = require("bots.farm.rank-up-class")

local CLASS = "StoneCrusher"
local CLASS_ITEM = 33394
local SHOP = 1210
local SHOP_MAP = "gaiazor"
local TOKEN = "Earth's Song Token"
local TOKEN_COST = 50000
local SHAMAN = "Shaman Armor"
local SHAMAN_COST = 50000
local CLASS_COST = 100000
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

-- Story modules raise on failure instead of answering false.
local function runStory(label, fn)
    local called, err = pcall(fn)
    if not called then
        return false, label .. " did not complete: " .. tostring(err)
    end
    return true
end

local function buy(item, cost)
    if (bot.player.gold or 0) < cost then
        return false, "needs " .. cost .. " gold for " .. item
            .. " (have " .. tostring(bot.player.gold) .. ")"
    end
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, SHOP_MAP):buy(item, 1)
    end)
    if not called then
        return false, "shop " .. SHOP .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    return true
end

local function ensureIngredient(name, cost)
    if Shared.ensureBag(name, 1) then return true end
    local before = bot.inventory.count(name)
    local bought, err = buy(name, cost)
    if not bought then return false, err end
    if not Shared.waitFor(name, before + 1, { timeout = 5000 }) then
        return false, name .. " did not arrive after buying it"
    end
    return true
end

local function buyClass()
    if (bot.player.gold or 0) < CLASS_COST then
        return false, "needs " .. CLASS_COST .. " gold for " .. CLASS
            .. " (have " .. tostring(bot.player.gold) .. ")"
    end
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, SHOP_MAP):buyId(CLASS_ITEM, 1)
    end)
    if not called then
        return false, "shop " .. SHOP .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    local spent = 0
    while not bot.inventory.owns(CLASS_ITEM) and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(CLASS_ITEM) then
        return false, "the class did not arrive after buying it"
    end
    return true
end

function M.getStoneCrusher(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if bot.inventory.owns(CLASS) then
        print("StoneCrusher: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "StoneCrusher" }) then
            return false, "StoneCrusher owned but rank 10 not reached"
        end
        return true
    end

    local ok, err = runStory("Kimberly", function()
        return Kimberly.main()
    end)
    if not ok then return false, err end

    ok, err = runStory("Brightoak", function()
        return BrightoakStory.brightoak({ repFarm = false })
    end)
    if not ok then return false, err end

    if not MythsongRep.main(REP_RANK) then
        return false, "Mythsong reputation did not reach rank " .. REP_RANK
    end
    if not BrightoakRep.main(REP_RANK) then
        return false, "Brightoak reputation did not reach rank " .. REP_RANK
    end
    if not ArcangroveRep.main(REP_RANK) then
        return false, "Arcangrove reputation did not reach rank " .. REP_RANK
    end

    ok, err = ensureIngredient(TOKEN, TOKEN_COST)
    if not ok then return false, err end

    ok, err = ensureIngredient(SHAMAN, SHAMAN_COST)
    if not ok then return false, err end

    local bought, buyErr = buyClass()
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("StoneCrusher: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "StoneCrusher" }) then
        return false, "StoneCrusher acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getStoneCrusher

function M.main()
    local ok, err = M.getStoneCrusher({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("StoneCrusher: " .. tostring(err))
        print("StoneCrusher: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
