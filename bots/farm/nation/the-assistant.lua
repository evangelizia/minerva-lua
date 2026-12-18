--- name: The Assistant
--- keywords: the assistant, assistant, war-torn memorabilia, memorabilia, yulgar, 2859, nation, nulgath, swindle's return policy, supplies
--- select[Reward]: All, Diamond of Nulgath, Dark Crystal Shard, Tainted Gem, Gem of Nulgath, Totem of Nulgath, Blood Gem of the Archfiend, Unidentified 10, Unidentified 13, Voucher of Nulgath, Voucher of Nulgath (non-mem)
--- input[Quantity]: number, 1000
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90
--- select[Return reward]: None, Tainted Gem, Dark Crystal Shard, Diamond of Nulgath, Gem of Nulgath, Blood Gem of the Archfiend
--- select[Farm gold]: Yes, No

-- The Assistant, ported from CoreNation.TheAssistant and
-- Nation/TheAssistant.cs: buy War-Torn Memorabilia x10 at
-- Yulgar's shop (41, 100,000 gold each) and turn in quest 2859
-- until the chosen Nation reward lands in the bag, topping gold
-- to 1,000,000 first when Farm gold is on (bots/farm/gold-farm).
-- Each cycle also runs Swindle's Return Policy one pass when a
-- return reward is chosen (through supplies' spin), and turns
-- in Voucher Item (4778) opportunistically while the non-mem
-- voucher and 60 Essence are held, preferring Totems unless
-- they are maxed, exactly as Skua's loop does. Memorabilia price
-- cross-checked on the wiki's War-Torn Memorabilia page.
--
-- M.spinFor(item, qty, opts) farms one reward to qty in the bag
-- (capped at its stack, mirroring Skua); opts: boss (Relic of
-- Chaos boss for the return spins), farmGold (default true),
-- returnReward (a Swindle's Return choice or nil), returnDuring
-- (default true when returnReward is set). M.maxAll(opts) farms
-- Skua's max-all list (the first ten bag drops) to max stack.
-- Unlike Skua's standalone wrapper, main with no return reward
-- still farms the selected reward; the return interleave only
-- runs when one is chosen.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local GoldFarm = require("bots.farm.gold-farm")

local ASSISTANT_QUEST = 2859
local VOUCHER_QUEST = 4778
local MEMORABILIA = "War-Torn Memorabilia"
local MEMORABILIA_QTY = 10
local MEMORABILIA_SHOP = 41
local MEMORABILIA_MAP = "yulgar"
local GOLD_PER_CYCLE = 1000000

local MAX_STACKS = {
    ["Blood Gem of the Archfiend"] = 100,
    ["Dark Crystal Shard"] = 1000,
    ["Diamond of Nulgath"] = 1000,
    ["Gem of Nulgath"] = 1000,
    ["Totem of Nulgath"] = 100,
    ["Tainted Gem"] = 1000,
    ["Unidentified 10"] = 1000,
    ["Unidentified 13"] = 13,
    ["Voucher of Nulgath"] = 1,
    ["Voucher of Nulgath (non-mem)"] = 1,
}

local MAX_ALL = {
    { item = "Blood Gem of the Archfiend", max = 100 },
    { item = "Dark Crystal Shard", max = 1000 },
    { item = "Diamond of Nulgath", max = 1000 },
    { item = "Gem of Nulgath", max = 1000 },
    { item = "Totem of Nulgath", max = 100 },
    { item = "Tainted Gem", max = 1000 },
    { item = "Unidentified 10", max = 1000 },
    { item = "Unidentified 13", max = 13 },
    { item = "Voucher of Nulgath", max = 1 },
    { item = "Voucher of Nulgath (non-mem)", max = 1 },
}

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

local function have(item, qty)
    return bot.inventory.count(item) >= (qty or 1)
end

-- Skua's opportunistic Voucher Item pass: with the non-mem
-- voucher and 60 Essence held, turn in 4778 for Totems unless
-- they are maxed, then Diamonds, flipping when one side maxes
-- (mirroring TheAssistant's item-targeted branches).
local function voucherItemPass(targetItem)
    if not have("Voucher of Nulgath (non-mem)")
        or not have("Essence of Nulgath", 60) then
        return true
    end
    local diamondsMaxed = have("Diamond of Nulgath", 1000)
    local totemsMaxed = have("Totem of Nulgath", 100)
    local choice = nil
    if targetItem == "Diamond of Nulgath" then
        if diamondsMaxed and not totemsMaxed then choice = "Totem of Nulgath" end
    elseif targetItem == "Totem of Nulgath" then
        if totemsMaxed and not diamondsMaxed then
            choice = "Diamond of Nulgath"
        end
    else
        if not totemsMaxed then
            choice = "Totem of Nulgath"
        elseif not diamondsMaxed then
            choice = "Diamond of Nulgath"
        end
    end
    if not choice then return true end

    local q, acceptErr = Shared.acceptQuest(VOUCHER_QUEST)
    if not q then
        return false, "quest " .. VOUCHER_QUEST .. " did not accept: "
            .. tostring(acceptErr)
    end
    local times = q.maxTurnIns()
    if times < 1 then return true end
    local turned, turnErr = Shared.turnIn(q, {
        choice = choice, times = times, register_rewards = true,
    })
    if not turned then
        return false, "quest " .. VOUCHER_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    return true
end

local function spinFor(item, qty, opts)
    opts = opts or {}
    local maxStack = MAX_STACKS[item]
    if maxStack and qty > maxStack then qty = maxStack end
    if have(item, qty) then return true end

    bot.drop.add(item)
    bot.drop.add("Receipt of Swindle")
    local q = bot.quest(ASSISTANT_QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. ASSISTANT_QUEST .. " did not load: "
            .. tostring(why)
    end
    print("TheAssistant: farming " .. item .. " (" ..
        bot.inventory.count(item) .. "/" .. qty .. ")")

    while not have(item, qty) do
        if opts.farmGold ~= false
            and (tonumber(engine.player.gold) or 0) < GOLD_PER_CYCLE then
            GoldFarm.farm(GOLD_PER_CYCLE)
        end

        local accepted, acceptErr = Shared.acceptQuest(ASSISTANT_QUEST)
        if not accepted then
            return false, "quest " .. ASSISTANT_QUEST .. " did not accept: "
                .. tostring(acceptErr)
        end
        q = accepted

        local bought, buyErr = Shared.buyAndWait(MEMORABILIA_SHOP,
            MEMORABILIA_MAP, MEMORABILIA, MEMORABILIA_QTY)
        if not bought then return false, buyErr end

        local times = q.maxTurnIns()
        if times < 1 then
            return false, "quest " .. ASSISTANT_QUEST
                .. " is not ready to turn in after buying memorabilia"
        end
        local turned, turnErr = Shared.turnIn(q, {
            times = times, wait_rewards = false,
        })
        if not turned then
            return false, "quest " .. ASSISTANT_QUEST .. " turn-in failed: "
                .. tostring(turnErr)
        end
        bot.wait(250)

        if opts.returnDuring ~= false and opts.returnReward then
            local want = bot.inventory.count(opts.returnReward) + 1
            local ok, err = Supplies.spinReturnFor(opts.returnReward, want,
                opts.boss)
            if not ok then return false, err end
        end

        local ok, err = voucherItemPass(item)
        if not ok then return false, err end
    end
    return true
end

M.spinFor = spinFor

function M.maxAll(opts)
    for _, target in ipairs(MAX_ALL) do
        local ok, err = M.spinFor(target.item, target.max, opts)
        if not ok then return false, err end
    end
    return true
end

function M.main()
    local boss = input("Relic of Chaos boss", "Escherion")
    local returnReward = input("Return reward", "None")
    if returnReward == "None" or returnReward == "" then
        returnReward = nil
    end
    local opts = {
        boss = boss,
        farmGold = input("Farm gold", "Yes") ~= "No",
        returnReward = returnReward,
    }

    local reward = input("Reward", "All")
    local ok, err
    if reward == "All" then
        print("TheAssistant: maxing the important rewards")
        ok, err = M.maxAll(opts)
    else
        local qty = math.floor(tonumber(input("Quantity", 1000)) or 0)
        if qty < 1 then qty = 1000 end
        ok, err = M.spinFor(reward, qty, opts)
    end
    if not ok then
        print("TheAssistant: " .. tostring(err))
        print("TheAssistant: not complete")
    else
        print("TheAssistant: complete")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
