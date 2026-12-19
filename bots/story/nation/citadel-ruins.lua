--- name: Citadel Ruins
--- keywords: story, nation, citadel ruins, citadelruins, polish, grand inquisitor murry, mage's gratitude

-- Citadel Ruins, ported from CitadelRuins.PolishsQuestsCitadelRuins: quests
-- 6172-6182 in citadelruins, ending with Grand Inquisitor Murry (6181) and
-- Enn'tröpy (6182, rewards Mage's Gratitude). Skua runs Murry's quests
-- (144-149, 181, 182) first via MurrysQuests(); here that chain is reused
-- from tercessuinotlim, so M.main() calls Tercessuinotlim.ensureCitadel()
-- first. M.polishCitadelRuins() assumes Murry's chain is already done, so
-- callers like Lord of Order can call ensureCitadel() themselves first.
--
-- Not ported from DoAll: Farm.Experience(30) / GoodREP,
-- PolishsQuestsTercessuinotlim, the Cutie and Casparilla quests, or any
-- EquipClass/boost handling. Fights use the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Tercessuinotlim = require("bots.story.nation.tercessuinotlim")

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function completeQuest(id, map, steps)
    if completedBefore(id) then return end
    local ok, err = Shared.completeQuest(id, map, steps, {
        hunt_first = true,
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Citadel Ruins: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function mapQuest(id, map, collect)
    completeQuest(id, map, { { collect = collect } })
end

-- Runs 6182 directly instead of through completeQuest: the quest reads
-- completed once its chain slot reaches 19, so the generic runner skips
-- it, and a Mage's Gratitude lost on the floor at the first turn-in is
-- only recoverable by refarming Enn'tropy (6182 is repeatable).
local function farmEnntropy()
    local q, acceptErr = Shared.acceptQuest(6182)
    if not q then
        error("Citadel Ruins: quest 6182 did not accept: "
            .. tostring(acceptErr), 0)
    end
    if not q.isAccepted() then
        error("Citadel Ruins: quest 6182 accept did not stick"
            .. " (not accepted server-side)", 0)
    end
    local hunted, huntErr = Shared.huntItem("citadelruins", {
        monster = "Enn'tröpy", item = "Enn'tröpy Defeated", qty = 1,
    }, { quest = q, timeout = false })
    if not hunted then
        -- A cutscene can finish the quest mid-hunt; the pickup check
        -- below reports it if the reward still did not arrive.
        if not (q.isCompleted() or Shared.chainCompleted(q)) then
            error("Citadel Ruins: quest 6182 hunt failed: "
                .. tostring(huntErr), 0)
        end
    else
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned and not q.isCompleted()
            and not Shared.chainCompleted(q) then
            error("Citadel Ruins: quest 6182 turn-in failed: "
                .. tostring(turnErr), 0)
        end
    end

    -- The turn-in can leave Mage's Gratitude on the floor; claim it now
    -- rather than letting Lord of Order find it missing from the bag.
    if bot.inventory.count("Mage's Gratitude") < 1 then
        bot.drop.pickup({ "Mage's Gratitude" })
        if not Shared.waitFor("Mage's Gratitude", 1, { timeout = 10000 }) then
            error("Citadel Ruins: Mage's Gratitude did not reach the bag"
                .. " after quest 6182 (floor drop not picked up;"
                .. " check bag space)", 0)
        end
    end
end

function M.polishCitadelRuins()
    -- Mage's Gratitude lands on the floor at the 6182 turn-in, so register
    -- it for pickup from the start, like Skua's AddDrop there.
    bot.drop.add("Mage's Gratitude")

    if completedBefore(6182) then
        if Shared.ensureBag("Mage's Gratitude", 1) then
            print("Citadel Ruins: already complete")
            return true
        end
        print("Citadel Ruins: quest 6182 complete but Mage's Gratitude"
            .. " is missing; refarming Enn'tropy")
        farmEnntropy()
        print("Citadel Ruins: complete")
        return true
    end

    completeQuest(6172, "citadelruins", {
        { collect = { { send = 5592, item = "Empty Mana Amplifier", qty = 1 } } },
        { monster = "Mana Sprites", item = "Siphoned Mana", qty = 8 },
    })

    mapQuest(6173, "citadelruins", {
        { send = 5602, item = "Seal Broken", qty = 1 },
    })

    killQuest(6174, "citadelruins", {
        { monster = "Inquisitor Hobo", item = "Inquisitor Hobos Defeated", qty = 8 },
        { monster = "Inquisitor Hobo", item = "Inquisitors' Manifesto", qty = 5 },
    })

    completeQuest(6175, "citadelruins", {
        { collect = { { send = 5593, item = "Area Explored", qty = 5 } } },
        { monster = "Inquisitor Hobo", item = "Clue Found", qty = 1 },
    })

    completeQuest(6176, "citadelruins", {
        { monster = "Inquisitor Heavy", item = "Heavies Beat Down", qty = 2 },
        { monster = "Inquisitor Heavy", item = "Citadel Key", qty = 1 },
        { collect = { { send = 5603, item = "Door Unlocked", qty = 1 } } },
    })

    -- Skua name and monster; the wiki lists it as "Inquisitor Defeated".
    completeQuest(6177, "citadelruins", {
        { collect = {
            { send = 5594, item = "Lab 1 Searched", qty = 1 },
            { send = 5595, item = "Lab 2 Searched", qty = 1 },
            { send = 5596, item = "Lab 3 Searched", qty = 1 },
        } },
        { monster = "Inquisitor Hobo", item = "Inquisitors Defeated", qty = 6 },
    })

    completeQuest(6178, "citadelruins", {
        { collect = { { send = 5597, item = "Seal Broken", qty = 1 } } },
        { monster = "Mana Sprites", item = "Siphoned Mana", qty = 8 },
    })

    mapQuest(6179, "citadelruins", {
        { send = 5598, item = "Apparatus Inspected", qty = 1 },
    })

    completeQuest(6180, "citadelruins", {
        { collect = {
            { send = 5599, item = "Biotic Link Matrix", qty = 1 },
            { send = 5600, item = "Ultrasonic Levitator", qty = 1 },
            { send = 5601, item = "Electromagnetic Clamp", qty = 1 },
        } },
        { monster = "Inquisitor Hobo", item = "Missing Parts", qty = 6 },
    })

    killQuest(6181, "citadelruins", {
        { monster = "Grand Inquisitor Murry", item = "Grand Inquisitor Murry Defeated", qty = 1 },
    })

    farmEnntropy()

    -- Mage's Gratitude stays in the bag (no ToBank): Lord of Order quest
    -- 7156 consumes it from the bag.
    print("Citadel Ruins: complete")
    return true
end

function M.main()
    if not Tercessuinotlim.ensureCitadel() then
        error("Citadel Ruins: Murry quest chain did not complete", 0)
    end
    M.polishCitadelRuins()
    return true
end

if IS_MAIN then
    M.main()
end

return M
