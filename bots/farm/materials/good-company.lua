--- name: Good Company
--- keywords: good company, termina sigil, termina temple, defender sparred with, salvation
--- select[Item]: Termina Sigil, Enchanted Robes Of Salvation, Enchanted Halo Of Salvation, Enchanted Hood of Salvation, Enchanted Blade of Salvation
--- input[Quantity]: number, 100

-- Good Company: quest 9215 in terminatemple. Each round takes
-- 8 Defender Sparred With off Termina Defenders and turns in
-- for the chosen reward (Termina Sigil x2, or a Salvation piece).
-- Extracted from the Termina Temple merge's sigil ingredient so
-- the loop lives in one place; M.farm(item, quant) is exported
-- for merges that spend sigils.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")

local QUEST = 9215
local MAP = "terminatemple"
local MONSTER = "Termina Defender"
local TEMP_ITEM = "Defender Sparred With"
local TEMP_QTY = 8

local GAINS = {
    ["Termina Sigil"] = 2,
    ["Enchanted Robes Of Salvation"] = 1,
    ["Enchanted Halo Of Salvation"] = 1,
    ["Enchanted Hood of Salvation"] = 1,
    ["Enchanted Blade of Salvation"] = 1,
}

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

function M.farm(item, quant)
    item = item or "Termina Sigil"
    quant = quant or 100
    local gain = GAINS[item]
    if not gain then
        return false, "not a Good Company reward: " .. tostring(item)
    end
    if owned(item) >= quant then return true end
    bot.drop.add(item)
    print("GoodCompany: farming " .. item .. " to " .. quant
        .. " (holding " .. owned(item) .. ")")
    while owned(item) < quant do
        local q, err = Shared.acceptQuest(QUEST)
        if not q then
            print("GoodCompany: quest " .. QUEST .. " did not accept: "
                .. tostring(err))
            return false, err
        end
        local target = bot.inventory.count(TEMP_ITEM) + TEMP_QTY
        local ownedBeforeHunt = owned(item)
        local hunted, huntErr = Shared.huntMonster(MAP, MONSTER,
            TEMP_ITEM, target, { timeout = false, quest = q })
        if not hunted then
            -- The quest can turn in mid-hunt once Sparred With fills;
            -- the reward landing is that turn-in, so resume the loop
            -- (which re-accepts) instead of failing the farm.
            if q.isAccepted() or owned(item) <= ownedBeforeHunt then
                print("GoodCompany: hunt " .. TEMP_ITEM .. " failed: "
                    .. tostring(huntErr))
                return false, huntErr
            end
            print("GoodCompany: quest turned in mid-hunt, resuming")
        else
            local before = bot.inventory.count(item)
            local turned, turnErr = Shared.turnIn(q, {
                register_rewards = true, choice = item })
            if not turned then
                print("GoodCompany: quest " .. QUEST .. " turn-in failed: "
                    .. tostring(turnErr))
                return false, turnErr
            end
            q.waitChain()
            if not Shared.waitFor(item, before + gain, { timeout = 5000 }) then
                print("GoodCompany: " .. item .. " did not arrive after turn-in")
                return false, item .. " did not arrive after turn-in"
            end
            print("GoodCompany: " .. item .. " " .. owned(item) .. "/" .. quant)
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
    local item = input("Item", "Termina Sigil")
    local quant = math.floor(tonumber(input("Quantity", "100")) or 100)
    if quant < 1 then quant = 1 end
    local ok, err = M.farm(item, quant)
    if not ok then
        print("GoodCompany: " .. tostring(err))
        print("GoodCompany: not acquired")
        return false
    end
    print("GoodCompany: done " .. owned(item) .. "/" .. quant)
    return true
end

if IS_MAIN then
    M.main()
end

return M
