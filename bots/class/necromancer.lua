--- name: Necromancer Class
--- keywords: necromancer, class, doomwood, nue necronomicon, creature shard, creature creation, chopping maul, lightguard, necro tower
--- select[Rank up to 10]: Yes, No

-- Necromancer class unlock, ported from Other/Classes/Necromancer.cs
-- (GetNecromancer): DoomWood rank 10, the NUE Necronomicon from
-- Lightguard Keep (shop 277, 999 gold, rank 10 DoomWood required),
-- a Creature Shard from Creature Creation in the Chopping Maul
-- (5% drop), then the class merge at the Necro Tower shop (285):
-- 1x NUE Necronomicon + 1x Creature Shard. Amounts cross-checked
-- against the wiki's Necromancer Class, NUE Necronomicon and
-- Creature Shard pages (tools/aqw-wiki).
--
-- Skua's EquipClass(Solo) before the shard hunt and its publicRoom
-- pin are not ported, as in the other class ports: fights use the
-- equipped class and travel joins the configured room. The Necro
-- Tower story the wiki lists as shop access requirements (eyeCom's
-- quests and the elevator minigame) is not run either, the way
-- Skua's class script buys by shop id without it.
--
-- M.getNecromancer(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")
local Doomwood = require("bots.rep.doomwood")
local RankUp = require("bots.farm.rank-up-class")

local CLASS = "Necromancer"
local DOOMWOOD_RANK = 10
local NECRONOMICON = "NUE Necronomicon"
local NECRONOMICON_SHOP = 277
local NECRONOMICON_MAP = "lightguard"
local SHARD = "Creature Shard"
local SHARD_MAP = "maul"
local SHARD_CELL = "r3"
local SHARD_PAD = "Down"
local SHARD_MONSTER = "Creature Creation"
local CLASS_SHOP = 285
local CLASS_MAP = "necrotower"

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function doomWoodRanked()
    if bot.faction("DoomWood").rank >= DOOMWOOD_RANK then return true end
    if not Doomwood.main(DOOMWOOD_RANK) then return false end
    return bot.faction("DoomWood").rank >= DOOMWOOD_RANK
end

local function buy(shop, map, item)
    local called, bought, err = pcall(function()
        return bot.shop(shop, map):buy(item, 1)
    end)
    if not called then
        return false, "shop " .. shop .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    return true
end

local function ensureNecronomicon()
    if Shared.ensureBag(NECRONOMICON, 1) then return true end
    local before = bot.inventory.count(NECRONOMICON)
    local bought, err = buy(NECRONOMICON_SHOP, NECRONOMICON_MAP, NECRONOMICON)
    if not bought then return false, err end
    if not Shared.waitFor(NECRONOMICON, before + 1, { timeout = 5000 }) then
        return false, NECRONOMICON .. " did not arrive after buying it"
    end
    return true
end

local function ensureShard()
    if Shared.ensureBag(SHARD, 1) then return true end
    bot.drop.add(SHARD)
    print("Necromancer: hunting Creature Shard from Creature Creation")
    local ok, err = Shared.huntInCell(SHARD_MAP, SHARD_CELL, SHARD_PAD,
        SHARD_MONSTER, SHARD, 1, { timeout = false })
    if not ok then return false, err end
    return true
end

local function buyClass()
    local bought, err = buy(CLASS_SHOP, CLASS_MAP, CLASS)
    if not bought then return false, err end
    local spent = 0
    while not bot.inventory.owns(CLASS) and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(CLASS) then
        return false, "the class did not arrive after buying it"
    end
    return true
end

function M.getNecromancer(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if bot.inventory.owns(CLASS) then
        print("Necromancer: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Necromancer" }) then
            return false, "Necromancer owned but rank 10 not reached"
        end
        return true
    end

    if not doomWoodRanked() then
        return false, "DoomWood reputation did not reach rank " .. DOOMWOOD_RANK
    end

    local ok, err = ensureNecronomicon()
    if not ok then return false, err end

    ok, err = ensureShard()
    if not ok then
        return false, "Creature Shard hunt: " .. tostring(err)
    end

    local bought, buyErr = buyClass()
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Necromancer: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Necromancer" }) then
        return false, "Necromancer acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getNecromancer

function M.main()
    local ok, err = M.getNecromancer({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Necromancer: " .. tostring(err))
        print("Necromancer: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
