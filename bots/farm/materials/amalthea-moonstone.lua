--- name: Amalthea Moonstone
--- keywords: amalthea moonstone, moonstone, capella peak, capella wardrobe, what remains of amalthea, aurigas lance, black ice spine, frostval
--- input[Quantity]: number, 100

-- Amalthea Moonstone farm: What Remains of Amalthea (10996,
-- Legend 10997 for members) at Galanoth in capellapeak. Each
-- turn-in takes Black Ice Spine x5 off the Black Dracolich
-- Heads and Auriga's Lance x1 off DragonMaster Auriga (all
-- five heads and Auriga stand in r10, verified live), and
-- pays Amalthea Moonstones as roll rewards (itemsR x1+x1,
-- Legend x1+x2), the material Capella's Wardrobe turns in.
-- Cross-checked live (minerva-dbg): slot 663 value 20,
-- repeatable, both hunts are temp items, the moonstone is a
-- permanent stackable resource.
--
-- The quests sit behind the Capella Peak story: they unlock
-- at the end of slot 663, after Auriga's Brightest Star
-- (10995). The farm checks the unlock first and stops with
-- that reason instead of spinning on hunts the story gates
-- behind it. Members run the Legend quest, which rolls the
-- larger stack. Fights use the equipped class, so bring one
-- that can handle Auriga and the heads in r10.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MOONSTONE = "Amalthea Moonstone"
local QUEST = 10996
local QUEST_LEGEND = 10997
local STORY_QUEST = 10995
local MAP = "capellapeak"
local SPINE = "Black Ice Spine"
local SPINE_QTY = 5
local SPINE_MONSTER = "Black Dracolich Head"
local SPINE_CELL = "r10"
local LANCE = "Auriga's Lance"
local LANCE_MONSTER = "DragonMaster Auriga"
-- Roll rewards can whiff a turn-in, so dry cycles are
-- expected; stop only after a long dry streak (the merge
-- runner's roll limit).
local MAX_STALLS = 40
local REWARD_WAIT_MS = 1000

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

function M.farmMoonstone(quant)
    quant = quant or 100
    if Shared.ensureBag(MOONSTONE, quant) then return true end

    local questId = engine.player.upgraded and QUEST_LEGEND or QUEST
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. questId .. " did not load: "
            .. tostring(why)
    end
    if not q.isUnlocked() then
        return false, "quest " .. questId .. " (" .. tostring(q.data().name)
            .. ") is locked; complete the Capella Peak story through "
            .. "Auriga's Brightest Star (" .. STORY_QUEST .. ") first"
    end

    bot.drop.add({ MOONSTONE, SPINE, LANCE })
    print("AmaltheaMoonstone: farming " .. MOONSTONE .. " to " .. quant
        .. " (holding " .. owned(MOONSTONE) .. ")")

    local stalls = 0
    while owned(MOONSTONE) < quant do
        local accepted, acceptErr = Shared.acceptQuest(questId)
        if not accepted then
            return false, "quest " .. questId .. " did not accept: "
                .. tostring(acceptErr)
        end
        q = accepted

        -- Spines before the lance: Auriga stands with the
        -- heads in r10, so the heads are cleared first.
        local spineTarget = bot.inventory.count(SPINE) + SPINE_QTY
        local ok, err = Shared.huntInCell(MAP, SPINE_CELL, "Left",
            SPINE_MONSTER, SPINE, spineTarget,
            { timeout = false, quest = q })
        if not ok then
            return false, "Black Ice Spine hunt failed: " .. tostring(err)
        end
        local lanceTarget = bot.inventory.count(LANCE) + 1
        ok, err = Shared.huntMonster(MAP, LANCE_MONSTER, LANCE,
            lanceTarget, { timeout = false, quest = q })
        if not ok then
            return false, "Auriga's Lance hunt failed: " .. tostring(err)
        end

        local before = bot.inventory.count(MOONSTONE)
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            return false, "quest " .. questId .. " turn-in failed: "
                .. tostring(turnErr)
        end
        bot.drop.pickup({ MOONSTONE })
        if Shared.waitFor(MOONSTONE, before + 1,
            { timeout = REWARD_WAIT_MS }) then
            stalls = 0
            print("AmaltheaMoonstone: " .. MOONSTONE .. " "
                .. owned(MOONSTONE) .. "/" .. quant)
        else
            stalls = stalls + 1
            if stalls >= MAX_STALLS then
                return false, MOONSTONE .. " did not arrive after "
                    .. stalls .. " turn-ins, stopping at "
                    .. owned(MOONSTONE) .. "/" .. quant
            end
        end
    end
    return true
end

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

function M.main()
    local quant = math.floor(tonumber(input("Quantity", "100")) or 100)
    if quant < 1 then quant = 1 end
    local ok, err = M.farmMoonstone(quant)
    if not ok then
        print("AmaltheaMoonstone: " .. tostring(err))
        print("AmaltheaMoonstone: not acquired")
        return false
    end
    print("AmaltheaMoonstone: done " .. owned(MOONSTONE) .. "/" .. quant)
    return true
end

if IS_MAIN then
    M.main()
end

return M
