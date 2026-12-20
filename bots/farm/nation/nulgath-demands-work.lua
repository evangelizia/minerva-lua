--- name: Nulgath Demands Work
--- keywords: nulgath demands work, ndw, 5259, doomblade of destruction, archfiend essence fragment, unidentified 35, uni35

-- Nulgath Demands Work (5259), ported from
-- Nation/AFDL/NulgathDemandsWork.cs: turn 5259 in, choosing the
-- wanted reward, until the bag holds it. Every cycle prepays
-- Uni34 x10 (Willpower Extraction), Uni13 x2 (one to accept, one
-- to turn in), Uni27, a Voucher of Nulgath, 15 Gem of Nulgath,
-- 2 Blood Gem of the Archfiend and a Golden Hanzo Void; the
-- turn-in always pays Archfiend Essence Fragment and rolls
-- Unidentified 35. Uni35 targets first spend fragments at
-- shop 1951 (9 per Uni35, shop item 7912) before turning in,
-- the way Skua does. Prime Fiend (Doomblade) and Elysium
-- (Archfiend Essence Fragment x3) farm through M.quest.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "NulgathDemandsWork"
local QUEST = 5259
local UNI35 = "Unidentified 35"
local FRAGMENT = "Archfiend Essence Fragment"
local FRAGMENTS_PER_UNI35 = 9
local UNI35_SHOP_ITEM = 7912
local UNI35_SHOP = 1951
local UNI35_MAP = "tercessuinotlim"

local Shared = require("lib.shared")
local Class = require("lib.class")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Uni34 = require("bots.farm.nation.unidentified-34")
local GHV = require("bots.items.golden-hanzo-void")

local NDW_ITEMS = {
    "DoomLord's War Mask",
    "ShadowFiend Cloak",
    "Locks of the DoomLord",
    "Doomblade of Destruction",
}
M.ITEMS = NDW_ITEMS

local function count(item)
    return bot.inventory.count(item)
end

local function resetReturnQuest()
    -- Skua's ResetQuest(7551): abandon the shared quest and take
    -- it fresh so Dark Makai drops register again for the sigil.
    if bot.isHost() then
        pcall(engine.call, "call", "world.abandonQuest", { 7551 })
    end
    local q, err = Shared.acceptQuest(7551)
    if not q then return false, err end
    return true
end

local function ensureUni27(boss)
    if count("Unidentified 27") >= 1 then return true end
    print(LABEL .. ": farming Unidentified 27 (quest 584)")
    bot.drop.add("Unidentified 27")
    local ok, err = Class.runQuest(584, {
        { run = function() return Supplies.spinFor("Unidentified 26", 1, boss) end },
        { run = function()
            return Supplies.ensureMaterial("Tainted Gem", 5, boss)
        end },
        { run = resetReturnQuest },
        { map = "tercessuinotlim", cell = "m1", pad = "Left",
            monster = "Dark Makai", item = "Dark Makai Sigil", qty = 1 },
    })
    if not ok then return false, err end
    if not Shared.waitFor("Unidentified 27", 1, { timeout = 10000 }) then
        return false, "Unidentified 27 did not arrive after quest 584"
    end
    return true
end
M.uni27 = ensureUni27

local function prepCycle(boss)
    local ok, err = Uni13.farmUni13(2)
    if not ok then return false, "Unidentified 13: " .. tostring(err) end
    ok, err = Uni34.farmUni34(10, { boss = boss })
    if not ok then return false, "Unidentified 34: " .. tostring(err) end
    ok, err = ensureUni27(boss)
    if not ok then return false, err end
    ok, err = Supplies.ensureMaterial("Voucher of Nulgath", 1, boss)
    if not ok then return false, err end
    ok, err = Supplies.ensureMaterial("Gem of Nulgath", 15, boss)
    if not ok then return false, err end
    ok, err = Supplies.ensureMaterial("Blood Gem of the Archfiend", 2, boss)
    if not ok then return false, err end
    ok, err = GHV.getGoldenHanzoVoid(boss)
    if not ok then return false, err end
    return Shared.ensureBag("Golden Hanzo Void")
end

local function rewardId(questId, kinds, name)
    local data = bot.quest(questId).data()
    local rewards = data and data.reward_items or {}
    for _, kind in ipairs(kinds) do
        for _, row in ipairs(rewards[kind] or {}) do
            if row.name == name then return row.item_id end
        end
    end
    return nil
end

local function pickEquipChoice(questId)
    local data = bot.quest(questId).data()
    local choices = data and data.reward_items
        and data.reward_items.itemsC or {}
    local wanted = {}
    for _, name in ipairs(NDW_ITEMS) do wanted[name] = true end
    local first
    for _, row in ipairs(choices) do
        if wanted[row.name] then
            if not first then first = row.item_id end
            if count(row.name) == 0 then return row.item_id end
        end
    end
    return first
end

local function buyUni35WithFragments(quant)
    local fragments = count(FRAGMENT)
    if fragments < FRAGMENTS_PER_UNI35 then return true end
    local needed = quant - count(UNI35)
    if needed < 1 then return true end
    local toBuy = math.min(needed, fragments // FRAGMENTS_PER_UNI35)
    if toBuy < 1 then return true end
    print(LABEL .. ": buying " .. toBuy .. " " .. UNI35
        .. " with Archfiend Essence Fragments")
    local called, bought, err = pcall(function()
        return bot.shop(UNI35_SHOP, UNI35_MAP):buyId(UNI35_SHOP_ITEM, toBuy)
    end)
    if not called then
        return false, "Unidentified 35 buy failed: " .. tostring(bought)
    end
    if not bought then
        return false, "Unidentified 35 buy failed: " .. tostring(err)
    end
    return true
end

function M.quest(items, quant, boss)
    if type(items) == "string" then items = { items } end
    items = items or NDW_ITEMS
    quant = quant or 1
    boss = boss or "Escherion"
    if #items == 0 then return true end

    local knownQuest = bot.quest(QUEST)
    local known, why = knownQuest.ensureKnown()
    if not known then return false, "quest " .. QUEST .. " did not load: "
        .. tostring(why) end

    bot.drop.add(UNI35)
    bot.drop.add(FRAGMENT)
    bot.drop.add(NDW_ITEMS)

    for _, itemName in ipairs(items) do
        if count(itemName) >= quant then
            print(LABEL .. ": " .. itemName .. " x" .. quant .. " owned")
        else
            local knownItem = rewardId(QUEST,
                { "itemsC", "itemsR", "itemsS", "itemsrand" }, itemName)
            if not knownItem then
                print(LABEL .. ": " .. itemName
                    .. " is not a quest " .. QUEST .. " reward, skipping")
            else
                print(LABEL .. ": farming " .. itemName .. " to " .. quant
                    .. " (holding " .. count(itemName) .. ")")
                while count(itemName) < quant do
                    local ok, err = prepCycle(boss)
                    if not ok then return false, err end

                    local q, acceptErr = Shared.acceptQuest(QUEST)
                    if not q then
                        return false, "quest " .. QUEST .. " did not accept: "
                            .. tostring(acceptErr)
                    end

                    if itemName == UNI35 then
                        ok, err = buyUni35WithFragments(quant)
                        if not ok then return false, err end
                        if count(itemName) >= quant then break end
                        if not q.isReady() then
                            bot.wait(250)
                        else
                            local turned, turnErr = Shared.turnIn(q, {
                                choice = knownItem,
                            })
                            if not turned then
                                return false, "quest " .. QUEST
                                    .. " turn-in failed: " .. tostring(turnErr)
                            end
                        end
                    else
                        local turned, turnErr = Shared.turnIn(q, {
                            choice = pickEquipChoice(QUEST),
                        })
                        if not turned then
                            return false, "quest " .. QUEST
                                .. " turn-in failed: " .. tostring(turnErr)
                        end
                    end
                    bot.wait(250)
                end
            end
        end
    end
    return true
end

M.NDWQuest = M.quest

function M.main()
    local ok, err = M.quest(NDW_ITEMS, 1)
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
        return false
    end
    ok, err = M.quest({ UNI35 }, 300)
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
        return false
    end
    print(LABEL .. ": acquired")
    return true
end

if IS_MAIN then
    M.main()
end

return M
