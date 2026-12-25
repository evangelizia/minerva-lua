--- name: Bone Dust Reagent
--- keywords: bone dust reagent, bone dust, tainted gem, tainted gem farm, nation, nulgath, battleunderb, non member, non-mem
--- input[Quantity]: number, 1000

-- Tainted Gems through Bone Dust Reagent (568): 25 Bone Dust from
-- the undead in battleunderb pays one Tainted Gem per turn-in,
-- repeatable, with no membership, pet or boss requirement. This
-- is the dedicated version of the pass buried in Reagent Farm and
-- Supplies: the Reagent Farm only reaches it after the Relic and
-- Wheel steps succeed each cycle (and does one set per cycle),
-- and Supplies tries Swindle's Return spins first, so a non-member
-- without the Crag pet can stall on the wheel before Bone Dust
-- ever runs. This script does nothing else.
--
-- Dust is farmed in batches (one hunt per batch, capped at a full
-- 10,000 dust stack), then turned in set by set until Quantity
-- gems are held in the bag. Banked dust and banked gems count:
-- both are drawn into the bag first.
--
-- M.farm(quantity) farms up to quantity Tainted Gems in the bag.
-- Fights with the equipped class, like the other Nation farms.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "Bone Dust Reagent"
local QUEST = 568
local BONE_DUST = "Bone Dust"
local GEM = "Tainted Gem"
local PER_GEM = 25
local MAX_QTY = 1000
local DUST_BATCH = 10000

local function ensureQuest(id)
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if q.isAccepted() then return q end
    local accepted, err = q.accept()
    if not accepted then
        return nil, "quest " .. id .. " did not accept: "
            .. tostring(err)
    end
    return q
end

function M.farm(quantity)
    quantity = math.floor(tonumber(quantity) or MAX_QTY)
    if quantity < 1 then quantity = 1 end
    if quantity > MAX_QTY then quantity = MAX_QTY end

    if Shared.ensureBag(GEM, quantity) then return true end
    bot.drop.add({ BONE_DUST, GEM })
    print(LABEL .. ": farming " .. quantity .. " " .. GEM
        .. " (holding " .. bot.inventory.count(GEM) .. ")")

    while bot.inventory.count(GEM) < quantity do
        local remaining = quantity - bot.inventory.count(GEM)
        local dustTarget = math.min(remaining * PER_GEM, DUST_BATCH)
        Shared.ensureBag(BONE_DUST, dustTarget)
        if bot.inventory.count(BONE_DUST) < dustTarget then
            local hunted, huntErr = Shared.huntInCell("battleunderb",
                "Enter", "Spawn", nil, BONE_DUST, dustTarget,
                { timeout = false })
            if not hunted then
                return false, "Bone Dust hunt failed: " .. tostring(huntErr)
            end
        end

        local converted = 0
        while bot.inventory.count(BONE_DUST) >= PER_GEM
            and bot.inventory.count(GEM) < quantity do
            local q, err = ensureQuest(QUEST)
            if not q then return false, err end
            local before = bot.inventory.count(GEM)
            local turned, turnErr = Shared.turnIn(q, {
                wait_rewards = false, register_rewards = false,
            })
            if not turned then
                return false, "quest " .. QUEST .. " turn-in failed: "
                    .. tostring(turnErr)
            end
            if not Shared.waitFor(GEM, before + 1, { timeout = 10000 }) then
                return false, GEM .. " did not arrive after quest "
                    .. QUEST .. " turn-in"
            end
            converted = converted + 1
            if converted % 25 == 0 then
                print(LABEL .. ": " .. bot.inventory.count(GEM)
                    .. "/" .. quantity)
            end
        end
        print(LABEL .. ": " .. bot.inventory.count(GEM) .. "/" .. quantity
            .. " (" .. bot.inventory.count(BONE_DUST) .. " Bone Dust left)")
    end
    return true
end

function M.main()
    local quantity = math.floor(tonumber(MINERVA.inputs["Quantity"]) or MAX_QTY)
    if quantity < 1 then quantity = 1 end
    if quantity > MAX_QTY then quantity = MAX_QTY end

    local have = bot.inventory.count(GEM)
    if have >= quantity then
        print(LABEL .. ": already have " .. have .. "/" .. quantity)
        return true
    end
    print(LABEL .. ": " .. have .. "/" .. quantity)

    local ok, err = M.farm(quantity)
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end
    print(LABEL .. ": done " .. bot.inventory.count(GEM) .. "/" .. quantity)
    return true
end

if IS_MAIN then
    M.main()
end

return M
