--- name: Assisting Crag and Bamboozle
--- keywords: crag, bamboozle, assisting crag and bamboozle, nation, nulgath, member, tendurrr, sparrow's blood, fiend seal, round 4 medal
--- select[Quest reward]: All, Tainted Gem, Dark Crystal Shard, Diamond of Nulgath, Gem of Nulgath, Blood Gem of the Archfiend, Totem of Nulgath, Elders' Blood, Voucher of Nulgath, Voucher of Nulgath (non-mem), Unidentified 19, Sword of Nulgath

-- Assisting Crag and Bamboozle (5817) is member only and needs the Crag &
-- Bamboozle pet. Each turn-in takes a Sparrow's Blood from daily 803, Fiend
-- Seals, Essence of Nulgath, Nulgath's Approval and Archfiend's Favor. This
-- also gets Tendurrr The Assistant, the Nation Round 4 Medal and accepts 4748
-- for the Fiend Seal drops when missing. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local QUEST = 5817
local SEAL_QUEST = 4748
local SPARROW_QUEST = 803
local CRAG_PET = 4845
local TENDURRR = "Tendurrr The Assistant"
local SPARROW = "Sparrow's Blood"
local APPROVAL = "Nulgath's Approval"
local FAVOR = "Archfiend's Favor"
local ESSENCE = "Essence of Nulgath"
local FIEND_SEAL = "Fiend Seal"
local ROUND4 = "Nation Round 4 Medal"

local REWARDS = {
    { id = 4769, name = "Tainted Gem", qty = 20, max = 1000 },
    { id = 4770, name = "Dark Crystal Shard", qty = 10, max = 1000 },
    { id = 4771, name = "Diamond of Nulgath", qty = 20, max = 1000 },
    { id = 6136, name = "Gem of Nulgath", qty = 10, max = 1000 },
    { id = 22332, name = "Blood Gem of the Archfiend", qty = 2, max = 100 },
    { id = 5357, name = "Totem of Nulgath", qty = 2, max = 100 },
    { id = 5586, name = "Elders' Blood", qty = 1, max = 20 },
    { id = 4861, name = "Voucher of Nulgath", qty = 1, max = 1 },
    { id = 4862, name = "Voucher of Nulgath (non-mem)", qty = 1, max = 1 },
    { id = 4752, name = "Unidentified 19", qty = 1, max = 1 },
    { id = 4670, name = "Sword of Nulgath", qty = 1, max = 1 },
}

local MEDALS = {
    "Nation Round 1 Medal",
    "Nation Round 2 Medal",
    "Nation Round 3 Medal",
    ROUND4,
}

local MEDAL_QUESTS = {
    { id = 4744, hunts = {
        { item = "Legion Rookie Defeated", qty = 5, monster = "Legion AirStrike" },
        { item = "Shadowscythe Rookie Defeated", qty = 5, monster = "Shadowrise Guard" },
    } },
    { id = 4745, hunts = {
        { item = "Legion Veteran Defeated", qty = 7, monster = "Legion Fenrir" },
        { item = "Shadowscythe Veteran Defeated", qty = 7, monster = "Doombringer" },
    } },
    { id = 4746, hunts = {
        { item = "Legion Elite Defeated", qty = 10, monster = "Legion Cannon" },
        { item = "Shadowscythe Elite Defeated", qty = 10, monster = "Draconic Doomknight" },
    } },
    { id = 4747, hunts = {
        { item = "Grimlord Vanquished", qty = 1, monster = "Grimlord Boss" },
    } },
}

local DAILY_HUNTS = {
    { cell = "LeftBack", item = "Blood Lily", qty = 30 },
    { cell = "RightBack", item = "Snapdrake", qty = 17 },
    { cell = "Back", item = "DOOM Dirt", qty = 12 },
}

local dailyRun = false

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function ownedCount(item)
    return bot.inventory.count(item)
        + bot.inventory.count(item, "bank")
        + bot.inventory.count(item, "house")
end

local function rewardTargets(choice)
    if choice == "All" then return REWARDS end
    for _, reward in ipairs(REWARDS) do
        if reward.name == choice then return { reward } end
    end
end

local function nextReward(targets)
    for _, reward in ipairs(targets) do
        if ownedCount(reward.id) < reward.max then return reward end
    end
end

local function progress(targets)
    local parts = {}
    for _, reward in ipairs(targets) do
        parts[#parts + 1] = reward.name .. " "
            .. math.min(ownedCount(reward.id), reward.max) .. "/" .. reward.max
    end
    return table.concat(parts, ", ")
end

local function ensureCragPet()
    if not bot.inventory.owns(CRAG_PET) then
        return false, "Crag & Bamboozle pet required"
    end
    if bot.inventory.count(CRAG_PET) == 0 then
        if bot.inventory.count(CRAG_PET, "bank") > 0 then
            local ok, err = Shared.ensureBag(CRAG_PET, 1)
            if not ok then return false, tostring(err) end
        else
            return false, "move the Crag & Bamboozle pet to your inventory"
        end
    end
    return true
end

local function ensureTendurrr()
    if bot.inventory.count(TENDURRR) > 0 then return true end
    bot.inventory.ensureBank()
    if bot.inventory.count(TENDURRR, "bank") > 0 then
        local ok, err = Shared.ensureBag(TENDURRR, 1)
        if not ok then return false, tostring(err) end
        return true
    end
    if bot.inventory.count(TENDURRR, "house") > 0 then
        return false, "move Tendurrr The Assistant to your inventory"
    end
    print("Crag & Bamboozle: hunting Tendurrr The Assistant")
    local ok, err = Shared.huntInCell("tercessuinotlim", "m2", "Left",
        nil, TENDURRR, 1)
    if not ok then
        return false, "Tendurrr The Assistant hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(TENDURRR) < 1 then
        return false, "Tendurrr The Assistant did not arrive"
    end
    return true
end

local function ensureEssence()
    if Shared.ensureBag(ESSENCE, 20) then return true end
    local ok, err = Shared.huntInCell("tercessuinotlim", "m2", "Left",
        "Dark Makai", ESSENCE, 20)
    if not ok then
        return false, "Essence of Nulgath hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(ESSENCE) < 20 then
        return false, "Essence of Nulgath did not reach 20"
    end
    return true
end

local function ensureApprovalAndFavor()
    Shared.ensureBag(APPROVAL, 100)
    Shared.ensureBag(FAVOR, 100)
    if bot.inventory.count(APPROVAL) >= 100
        and bot.inventory.count(FAVOR) >= 100 then
        return true
    end
    bot.drop.add({ APPROVAL, FAVOR })
    if bot.inventory.count(APPROVAL) < 100 then
        local ok, err = Shared.huntInCell("evilwarnul", "r9", "Left",
            nil, APPROVAL, 100)
        if not ok then
            return false, "Nulgath's Approval hunt failed: " .. tostring(err)
        end
    end
    if bot.inventory.count(FAVOR) < 100 then
        local ok, err = Shared.huntInCell("evilwarnul", "r9", "Left",
            nil, FAVOR, 100)
        if not ok then
            return false, "Archfiend's Favor hunt failed: " .. tostring(err)
        end
    end
    if bot.inventory.count(APPROVAL) < 100
        or bot.inventory.count(FAVOR) < 100 then
        return false, "Nulgath's Approval or Archfiend's Favor did not reach 100"
    end
    return true
end

local function runMedalQuest(step)
    local q = bot.quest(step.id)
    local accepted, err = q.accept()
    if not accepted then
        return false, "quest " .. step.id .. " did not accept: " .. tostring(err)
    end
    for _, hunt in ipairs(step.hunts) do
        local ok, huntErr = Shared.huntWithCheckpoint({
            map = "shadowblast",
            monster = hunt.monster,
            item = hunt.item,
            qty = hunt.qty,
        }, { timeout = false })
        if not ok then
            return false, "quest " .. step.id .. " " .. hunt.item
                .. " hunt failed: " .. tostring(huntErr)
        end
    end
    local turned, turnErr = Shared.turnIn(q)
    if not turned then
        return false, "quest " .. step.id .. " turn-in failed: "
            .. tostring(turnErr)
    end
    return true
end

local function ensureNationRound4()
    if bot.inventory.owns(ROUND4) then return true end
    for index, medal in ipairs(MEDALS) do
        if not Shared.ensureBag(medal, 1) then
            local step = MEDAL_QUESTS[index]
            if index > 1 and not Shared.ensureBag(MEDALS[index - 1], 1) then
                return false, "missing " .. MEDALS[index - 1]
                    .. " for quest " .. step.id
            end
            print("Crag & Bamboozle: acquiring " .. medal)
            local ok, err = runMedalQuest(step)
            if not ok then return false, err end
        end
    end
    return true
end

local function ensureFiendSeal()
    if Shared.ensureBag(FIEND_SEAL, 10) then return true end
    local q, err = Shared.acceptQuest(SEAL_QUEST)
    if not q then
        return false, "quest " .. SEAL_QUEST .. " did not accept: "
            .. tostring(err)
    end
    local ok, huntErr = Shared.huntWithCheckpoint({
        map = "shadowblast",
        monster = "Legion Fenrir",
        item = FIEND_SEAL,
        qty = 10,
    }, { timeout = false })
    if not ok then
        return false, "Fiend Seal hunt failed: " .. tostring(huntErr)
    end
    if bot.inventory.count(FIEND_SEAL) < 10 then
        return false, "Fiend Seal did not reach 10"
    end
    return true
end

local function getSparrowsBlood()
    if Shared.ensureBag(SPARROW, 1) then return true end
    if dailyRun then
        return false, "no Sparrow's Blood left; daily 803 already ran", true
    end
    local q = bot.quest(SPARROW_QUEST)
    local accepted, err = q.accept()
    if not accepted then
        local text = tostring(err):lower()
        if q.status() == "completed"
            or text:find("already completed", 1, true)
            or text:find("today", 1, true)
            or text:find("tomorrow", 1, true)
            or text:find("once a day", 1, true)
            or text:find("daily", 1, true) then
            return false, "no Sparrow's Blood; daily 803 is not available now", true
        end
        return false, "daily 803 did not accept: " .. tostring(err)
    end
    bot.drop.add({ SPARROW, "DOOM Dirt", "Snapdrake", "Blood Lily" })
    for _, hunt in ipairs(DAILY_HUNTS) do
        local ok, huntErr = Shared.huntInCell("arcangrove", hunt.cell, "Left",
            nil, hunt.item, hunt.qty)
        if not ok then
            return false, "daily 803 " .. hunt.item .. " hunt failed: "
                .. tostring(huntErr)
        end
    end
    local turned, turnErr = Shared.turnIn(q)
    if not turned then
        return false, "daily 803 turn-in failed: " .. tostring(turnErr)
    end
    dailyRun = true
    if bot.inventory.count(SPARROW) < 1 then
        return false, "Sparrow's Blood did not arrive after daily 803"
    end
    return true
end

local function prepareTurnIn()
    local ok, err = ensureTendurrr()
    if not ok then return false, err end
    local q = bot.quest(QUEST)
    local accepted, acceptErr = q.accept()
    if not accepted then
        return false, "quest " .. QUEST .. " did not accept: "
            .. tostring(acceptErr)
    end
    ok, err = ensureEssence()
    if not ok then return false, err end
    ok, err = ensureApprovalAndFavor()
    if not ok then return false, err end
    ok, err = ensureNationRound4()
    if not ok then return false, err end
    ok, err = ensureFiendSeal()
    if not ok then return false, err end
    return true
end

local function turnInReward(target)
    local q = bot.quest(QUEST)
    local before = bot.inventory.count(target.id)
    local turned, err = Shared.turnIn(q, {
        choice = target.name,
        wait_rewards = false,
    })
    if not turned then
        return false, "quest " .. QUEST .. " turn-in failed: " .. tostring(err)
    end
    local expected = math.min(target.max, before + target.qty)
    if not Shared.waitFor(target.id, expected, { timeout = 10000 }) then
        return false, target.name .. " did not arrive after the turn-in"
    end
    return true
end

function M.main()
    if not engine.player.upgraded then
        print("Assisting Crag and Bamboozle: members only")
        return false
    end

    local choice = input("Quest reward", "All")
    local targets = rewardTargets(choice)
    if not targets then
        print("Assisting Crag and Bamboozle: unknown Quest reward: " .. choice)
        return false
    end

    local petOk, petErr = ensureCragPet()
    if not petOk then
        print("Assisting Crag and Bamboozle: " .. tostring(petErr))
        return false
    end

    bot.inventory.ensureBank()
    if not nextReward(targets) then
        print("Assisting Crag and Bamboozle: selected rewards are already maxed")
        return true
    end

    print("Assisting Crag and Bamboozle: reward " .. choice)
    while true do
        local target = nextReward(targets)
        if not target then break end

        local gotBlood, bloodErr, daily = getSparrowsBlood()
        if not gotBlood then
            print("Assisting Crag and Bamboozle: " .. tostring(bloodErr))
            if daily then
                print("Assisting Crag and Bamboozle: " .. progress(targets))
                return true
            end
            return false
        end

        local ready, readyErr = prepareTurnIn()
        if not ready then
            print("Assisting Crag and Bamboozle: " .. tostring(readyErr))
            return false
        end

        local turned, turnErr = turnInReward(target)
        if not turned then
            print("Assisting Crag and Bamboozle: " .. tostring(turnErr))
            return false
        end
        print("Assisting Crag and Bamboozle: " .. target.name .. " "
            .. math.min(ownedCount(target.id), target.max)
            .. "/" .. target.max)
        bot.wait(250)
    end

    print("Assisting Crag and Bamboozle: done")
    return true
end

if IS_MAIN then
    M.main()
end

return M
