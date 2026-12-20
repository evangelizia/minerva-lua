--- name: Nulgath Larvae
--- keywords: nulgath larvae, larvae, nulgath's roulette of misfortune, roulette of misfortune, nation, nulgath, mana energy, charged mana energy, elemental, mana golem, mana falcon
--- select[Reward]: All, Unidentified 13, Tainted Gem, Dark Crystal Shard, Diamond of Nulgath, Voucher of Nulgath, Voucher of Nulgath (non-mem), Hex Blade of Nulgath, Essence of Nulgath, Totem of Nulgath, Voidfangs of Nulgath, Bane of Nulgath, Shifter Helm of Nulgath, Gem of Nulgath, Nulgath Horns, 8th Betrayal Blade of Nulgath Pet, 7th Betrayal Blade of Nulgath Pet, 6th Betrayal Blade of Nulgath Pet, 5th Betrayal Blade of Nulgath Pet, Blood Gem of the Archfiend, Wrought Ironblood Armblade, Wrought Ironblood Armblades, Unidentified 10
--- input[Quantity]: number, 1

-- Nulgath Larvae: Nulgath's Roulette of Misfortune (2566). Each turn-in
-- takes 5 Charged Mana Energy for Nulgath and 1 Mana Energy for
-- Nulgath, and pays the chosen reward. Ported from
-- CoreNation.NulgathLarvae / NulgathsRouletteofMisfortune in
-- refs/skua-scripts. Skua's Solo/Farm class swaps around the Mana
-- Golem and Mana Falcon hunts are not ported; fights use the equipped
-- class.
--
-- M.farm(item, quantity) turns the quest in until the bag holds
-- quantity of that reward (clamped to its stack); M.farmAll() maxes
-- every reward. Quantity applies to a named reward; All maxes every
-- reward. When the target is also a Voucher Item (4778) reward (Totem
-- or Gem), that quest is turned in between roulette turn-ins whenever
-- a Voucher of Nulgath (non-mem) and 60 Essence are already held;
-- neither is farmed for it.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local QUEST = 2566
local VOUCHER_QUEST = 4778
local MANA = "Mana Energy for Nulgath"
local CHARGED = "Charged Mana Energy for Nulgath"
local VOUCHER_NONMEM = "Voucher of Nulgath (non-mem)"
local ESSENCE = "Essence of Nulgath"

local REWARDS = {
    { name = "Unidentified 13", gain = 1, max = 13 },
    { name = "Tainted Gem", gain = 2, max = 1000 },
    { name = "Dark Crystal Shard", gain = 2, max = 1000 },
    { name = "Diamond of Nulgath", gain = 2, max = 1000 },
    { name = "Voucher of Nulgath", gain = 1, max = 1 },
    { name = "Voucher of Nulgath (non-mem)", gain = 1, max = 1 },
    { name = "Hex Blade of Nulgath", gain = 1, max = 1 },
    { name = "Essence of Nulgath", gain = 2, max = 100 },
    { name = "Totem of Nulgath", gain = 1, max = 100 },
    { name = "Voidfangs of Nulgath", gain = 1, max = 1 },
    { name = "Bane of Nulgath", gain = 1, max = 1 },
    { name = "Shifter Helm of Nulgath", gain = 1, max = 1 },
    { name = "Gem of Nulgath", gain = 1, max = 1000 },
    { name = "Nulgath Horns", gain = 1, max = 1 },
    { name = "8th Betrayal Blade of Nulgath Pet", gain = 1, max = 1 },
    { name = "7th Betrayal Blade of Nulgath Pet", gain = 1, max = 1 },
    { name = "6th Betrayal Blade of Nulgath Pet", gain = 1, max = 1 },
    { name = "5th Betrayal Blade of Nulgath Pet", gain = 1, max = 1 },
    { name = "Blood Gem of the Archfiend", gain = 1, max = 100 },
    { name = "Wrought Ironblood Armblade", gain = 1, max = 1 },
    { name = "Wrought Ironblood Armblades", gain = 1, max = 1 },
    { name = "Unidentified 10", gain = 1, max = 1000 },
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function rewardByName(name)
    for _, reward in ipairs(REWARDS) do
        if reward.name == name then return reward end
    end
end

local function acceptQuest(id)
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. id .. " did not load: " .. tostring(why)
    end
    -- Retries cover transient refusals (still flagged in combat or a
    -- quest dialog settling after a hunt); a genuine refusal still
    -- surfaces its reason after the last attempt.
    local err
    for _ = 1, 5 do
        if q.isAccepted() then return q end
        local accepted
        accepted, err = q.accept()
        if accepted then return q end
        bot.wait(1500)
    end
    return nil, "quest " .. id .. " did not accept: " .. tostring(err)
end

local function huntTo(map, monster, item, qty)
    if Shared.ensureBag(item, qty) then return true end
    local ok, err = Shared.huntMonster(map, monster, item, qty)
    if not ok then
        return false, item .. " hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(item) < qty then
        return false, item .. " did not reach " .. qty
    end
    return true
end

local function turnInFor(q, choice, item, gain, cap)
    local before = bot.inventory.count(item)
    local turned, err = Shared.turnIn(q, {
        choice = choice,
        wait_rewards = false,
    })
    if not turned then
        return false, "quest " .. q.id .. " turn-in failed: " .. tostring(err)
    end
    local expected = before + gain
    if cap and expected > cap then expected = cap end
    if not Shared.waitFor(item, expected, { timeout = 10000 }) then
        return false, item .. " did not arrive after quest " .. q.id
    end
    return true
end

local function ensureManaEnergy()
    if Shared.ensureBag(MANA, 10) then return true end
    local ok, err = huntTo("elemental", "Mana Golem", MANA, 10)
    if not ok then return false, err end
    return true
end

local function maybeVoucherItem(reward)
    if reward.name ~= "Totem of Nulgath"
        and reward.name ~= "Gem of Nulgath" then
        return true
    end
    if not Shared.ensureBag(VOUCHER_NONMEM, 1)
        or not Shared.ensureBag(ESSENCE, 60) then
        return true
    end
    local q, err = acceptQuest(VOUCHER_QUEST)
    if not q then
        print("Nulgath Larvae: Voucher Item skipped: " .. tostring(err))
        return true
    end
    local gain = reward.name == "Gem of Nulgath" and 10 or 1
    local ok, turnErr = turnInFor(q, reward.name, reward.name, gain,
        reward.max)
    if not ok then
        print("Nulgath Larvae: Voucher Item skipped: "
            .. tostring(turnErr))
    end
    return true
end

local function farmReward(reward, quantity)
    quantity = math.floor(tonumber(quantity) or 1)
    if quantity < 1 then quantity = 1 end
    if quantity > reward.max then quantity = reward.max end
    Shared.ensureBag(reward.name, quantity)
    if bot.inventory.count(reward.name) >= quantity then return true end

    bot.drop.add(reward.name)
    print("Nulgath Larvae: " .. reward.name .. " "
        .. bot.inventory.count(reward.name) .. "/" .. quantity)
    while bot.inventory.count(reward.name) < quantity do
        -- Accept before the Mana hunt, the way Skua does: accepting
        -- straight after a hunt can be refused while combat or dialog
        -- state from the fight is still settling.
        local q, acceptErr = acceptQuest(QUEST)
        if not q then return false, acceptErr end
        local ok, err = ensureManaEnergy()
        if not ok then return false, err end
        while bot.inventory.count(reward.name) < quantity
            and bot.inventory.count(MANA) >= 1 do
            q, acceptErr = acceptQuest(QUEST)
            if not q then return false, acceptErr end
            ok, err = huntTo("elemental", "Mana Falcon", CHARGED, 5)
            if not ok then return false, err end
            ok, err = turnInFor(q, reward.name, reward.name, reward.gain,
                reward.max)
            if not ok then return false, err end
            print("Nulgath Larvae: " .. reward.name .. " "
                .. math.min(bot.inventory.count(reward.name), quantity)
                .. "/" .. quantity)
            local voucherOk, voucherErr = maybeVoucherItem(reward)
            if not voucherOk then return false, voucherErr end
            bot.wait(250)
        end
    end
    return true
end

function M.farm(item, quantity)
    local reward = rewardByName(item)
    if not reward then
        return false, "not a Nulgath Larvae reward: " .. tostring(item)
    end
    return farmReward(reward, quantity)
end

function M.farmAll()
    for _, reward in ipairs(REWARDS) do
        if not Shared.ensureBag(reward.name, reward.max)
            and bot.inventory.count(reward.name) < reward.max then
            local ok, err = farmReward(reward, reward.max)
            if not ok then return false, err end
        end
    end
    print("Nulgath Larvae: all rewards maxed")
    return true
end

function M.main()
    local choice = input("Reward", "All")
    local ok, err
    if choice == "All" then
        print("Nulgath Larvae: farming all rewards")
        ok, err = M.farmAll()
    else
        local quantity = math.floor(tonumber(input("Quantity", "1")) or 1)
        ok, err = M.farm(choice, quantity)
    end
    if not ok then
        print("Nulgath Larvae: " .. tostring(err))
        return false
    end
    print("Nulgath Larvae: done")
    return true
end

if IS_MAIN then
    M.main()
end

return M
