--- name: Soulforge Hammer
--- keywords: soulforge hammer, soul forge, soulforge, legion, obsidian rock, undead legion

-- SoulForge Hammer, ported from CoreLegion.SoulForgeHammer in
-- refs/skua-scripts: quest 2741 (The Soul Forge Hammer) takes a
-- Zardman's StoneHammer, an Iron Hammer and an Elemental Rock
-- Hammer, and pays the SoulForge Hammer. Owning it unlocks the
-- SoulForge shop (577 in underworld, where Obsidian Rocks and
-- the Shadow Katana Blade are bought) and the Obsidian Mining
-- quest (2742), which the Yami no Ronin Folded Steel chain needs.
--
-- The Iron Hammer is bought at Artix's Shop (179 in swordhaven)
-- when the gold is there, else hunted off Skeletal Warriors in
-- battleundera; Skua branches on owning the Paladin class item
-- (319) instead, which only picks which of the two the script
-- tries first. Skua's EquipClass(Solo) swap is not ported, as in
-- the other ports: fights use the equipped class.
--
-- M.getSoulForgeHammer() is exported for scripts that need the
-- shop unlocked (Yami no Ronin's Folded Steel).

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")

local HAMMER = "SoulForge Hammer"
local QUEST = 2741
local IRON_HAMMER = "Iron Hammer"

local function ensureIronHammer()
    if Shared.ensureBag(IRON_HAMMER, 1) then return true end
    local bought = Shared.buyIfMissing(179, "swordhaven", IRON_HAMMER)
    if bought and Shared.ensureBag(IRON_HAMMER, 1) then return true end
    local ok, err = Shared.huntItem("battleundera", {
        monster = "Skeletal Warrior", item = IRON_HAMMER, qty = 1,
    }, { timeout = false })
    if not ok then return false, "Iron Hammer: " .. tostring(err) end
    return Shared.ensureBag(IRON_HAMMER, 1)
end

local function getSoulForgeHammer()
    if bot.inventory.owns(HAMMER) then
        print("SoulforgeHammer: already owned")
        return true
    end
    local ok, err = Class.runQuest(QUEST, {
        { map = "forest", monster = "Zardman Grunt",
            item = "Zardman's StoneHammer", qty = 1 },
        { run = ensureIronHammer },
        { map = "bludrut", monster = "Rock Elemental",
            item = "Elemental Rock Hammer", qty = 1 },
    }, { register_rewards = true, waitChain = false })
    if not ok then return false, err end
    if not bot.inventory.owns(HAMMER) then
        return false, "the SoulForge Hammer did not arrive after turn-in"
    end
    print("SoulforgeHammer: acquired")
    return true
end

M.getSoulForgeHammer = getSoulForgeHammer
M.acquire = getSoulForgeHammer

function M.main()
    local ok, err = getSoulForgeHammer()
    if not ok then
        print("SoulforgeHammer: " .. tostring(err))
        print("SoulforgeHammer: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
