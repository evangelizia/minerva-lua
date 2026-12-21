--- name: Dark Throne Hub
--- keywords: darkthronehub, dark throne hub, throne of darkness hub, gravelyn, gravelyn's blessing, doomfire token, loyal servant, necrotic sword of doom

-- Dark Throne Hub quest line (Gravelyn's chain in darkthronehub):
-- A Loyal Servant: Necrotic Sword of Doom (5455) or Sepulchure's
-- DoomKnight Armor (5456) or Let Darkness Enter your Heart
-- (5457), then Find me some Doom (5458), Abyssal (5459), Memories
-- of The Past (5460) and The Summoning (5461), which pays
-- Gravelyn's DoomFire Token. The hub requires the Mysterious
-- Dungeon quests done and level 45 (the chain quests' own level
-- gate); cross-checked against the wiki (Throne of Darkness Hub,
-- Gravelyn's Quests) and Skua's QuestData.json (slot 218 values
-- 1-5, turn-in items below). No Skua story script ports this
-- chain (CoreToD stops at Mysterious Dungeon); the farm logic
-- was extracted from SepulchuresOriginalHelm's token farm
-- (bots/items/sepulchures-original-helm), which now delegates
-- here, and its temporary hunted items and quantities still
-- come from each quest's turn-in definition at runtime.
--
-- Gravelyn's Blessing branches on what the account owns: the
-- Necrotic Sword of Doom (5455), Sepulchure's DoomKnight Armor
-- (5456), or neither (5457, the Essence of the Doomlord dropper
-- in necrodungeon). Blessing ownership counts bag, bank and
-- house, so a banked blessing is not farmed again. The 5455/5456
-- runs force past the chain-completed shortcut (slot 218 value
-- 1): this module farms tokens, so a blessing already spent on
-- an earlier 5461 must be earnable again, not skipped as done.
--
-- M.ensureDoomFireToken() is the extracted token farm with no
-- story prerequisites (callers that already ran their own
-- prereqs, like the helm, use it directly); M.main runs the
-- Antique Shop and Mysterious Dungeon chapters first, the way
-- the helm sequences them, then the token chain. Story modules
-- raise on failure, so M.main raises too; ensureDoomFireToken
-- answers true, or false and why.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "DarkThroneHub"

local Class = require("lib.class")
local Shared = require("lib.shared")
local AntiqueShop = require("bots.story.throne-of-darkness.14-antique-shop")
local MysteriousDungeon = require("bots.story.throne-of-darkness.15-mysterious-dungeon")

local TOKEN_ID = 37033
local TOKEN_NAME = "Gravelyn's DoomFire Token"
local SDKA_ID = 14474

local function have(item, qty)
    bot.inventory.ensureBank()
    local total = bot.inventory.count(item)
        + bot.inventory.count(item, "bank")
        + bot.inventory.count(item, "house")
    return total >= (qty or 1)
end

local function turninNeed(q)
    local data = q.data()
    if not data or not data.turnin or #data.turnin == 0 then return nil end
    return data.turnin[1]
end

local function tempQuest(questId, reward, huntFn)
    if have(reward) then return true end
    bot.drop.add(reward)
    local q, acceptErr = Shared.acceptQuest(questId)
    if not q then
        return false, "quest " .. questId .. " did not accept: "
            .. tostring(acceptErr)
    end
    local ok, err = huntFn(q)
    if not ok then return false, err end
    local before = bot.inventory.count(reward)
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest " .. questId .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not Shared.waitFor(reward, before + 1, { timeout = 5000 }) then
        return false, tostring(reward) .. " did not arrive after quest "
            .. questId .. " turn-in"
    end
    return true
end

local function gravelynToken()
    if bot.inventory.owns(TOKEN_ID) then return true end
    bot.drop.add(TOKEN_NAME)
    while not bot.inventory.owns(TOKEN_ID) do
        if not have("Gravelyn's Blessing") then
            local ok, err
            if bot.inventory.owns("Necrotic Sword of Doom") then
                Shared.ensureBag("Necrotic Sword of Doom", 1)
                print("DarkThroneHub: Gravelyn's Blessing "
                    .. "via the Necrotic Sword (quest 5455)")
                ok, err = Class.runQuest(5455, {}, { skipCompleted = false })
            elseif bot.inventory.owns(SDKA_ID) then
                Shared.ensureBag(SDKA_ID, 1)
                print("DarkThroneHub: Gravelyn's Blessing "
                    .. "via the DoomKnight Armor (quest 5456)")
                ok, err = Class.runQuest(5456, {}, { skipCompleted = false })
            else
                print("DarkThroneHub: Gravelyn's Blessing "
                    .. "via Essence of the Doomlord (quest 5457)")
                ok, err = tempQuest(5457, "Gravelyn's Blessing", function(q)
                    local need = turninNeed(q)
                    local hunted, huntErr = bot.hunt(
                        need and need.item or "Essence of the Doomlord",
                        need and need.qty or 1,
                        { map = "necrodungeon", timeout = false, quest = q })
                    if not hunted then return false, huntErr end
                    return true
                end)
            end
            if not ok then return false, err end
            if not have("Gravelyn's Blessing") then
                return false, "Gravelyn's Blessing did not arrive"
            end
        end

        local steps = {
            function()
                return tempQuest(5458, "Painful Memory Bubble", function(q)
                    local need = turninNeed(q)
                    local hunted, huntErr = Shared.huntInCell(
                        "swordhavenfalls", "r10", "Left", 1,
                        need and need.item or "Doomed Memories",
                        need and need.qty or 1, { timeout = false, quest = q })
                    if not hunted then return false, huntErr end
                    return true
                end)
            end,
            function()
                return tempQuest(5459, "Burning Passion Flame", function(q)
                    local need = turninNeed(q)
                    local hunted, huntErr = Shared.huntMonster("shadowstrike",
                        "Sepulchuroth",
                        need and need.item or "Sepulchuroth's Undying Flame",
                        need and need.qty or 1, { timeout = false, quest = q })
                    if not hunted then return false, huntErr end
                    return true
                end)
            end,
            function()
                return tempQuest(5460, "Father's Sorrowful Tear", function(q)
                    local need = turninNeed(q)
                    local hunted, huntErr = Shared.huntMonster("shadowfall",
                        "Shadow of the Past",
                        need and need.item or "Father's Anger",
                        need and need.qty or 1, { timeout = false, quest = q })
                    if not hunted then return false, huntErr end
                    return true
                end)
            end,
        }
        for _, step in ipairs(steps) do
            local ok, err = step()
            if not ok then return false, err end
        end

        if not have("Empowered Essence", 13) then
            bot.drop.add("Empowered Essence")
            local hunted, huntErr = Shared.huntInCell("shadowrealmpast",
                "Enter", "Spawn", nil, "Empowered Essence", 13,
                { timeout = false })
            if not hunted then
                return false, "Empowered Essence hunt: " .. tostring(huntErr)
            end
        end

        Shared.ensureBag("Gravelyn's Blessing", 1)
        Shared.ensureBag("Painful Memory Bubble", 1)
        Shared.ensureBag("Burning Passion Flame", 1)
        Shared.ensureBag("Father's Sorrowful Tear", 1)
        Shared.ensureBag("Empowered Essence", 13)

        local q, acceptErr = Shared.acceptQuest(5461)
        if not q then
            return false, "quest 5461 did not accept: "
                .. tostring(acceptErr)
        end
        local before = bot.inventory.count(TOKEN_NAME)
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            return false, "quest 5461 turn-in failed: "
                .. tostring(turnErr)
        end
        if not Shared.waitFor(TOKEN_NAME, before + 1, { timeout = 5000 }) then
            return false, TOKEN_NAME .. " did not arrive after quest 5461"
        end
    end
    return true
end

function M.ensureDoomFireToken()
    return gravelynToken()
end

M.ensureToken = M.ensureDoomFireToken

local function runStory(main, label)
    local called, result = pcall(main)
    if not called then
        error(LABEL .. ": " .. label .. " failed: " .. tostring(result), 0)
    end
    if result == false then
        error(LABEL .. ": " .. label .. " did not complete", 0)
    end
end

local function run()
    if bot.quest(5461).isCompleted() then
        print(LABEL .. ": already complete")
        return true
    end

    runStory(AntiqueShop.main, "Antique Shop (Throne of Darkness)")
    runStory(MysteriousDungeon.main, "Mysterious Dungeon")

    local ok, err = gravelynToken()
    if not ok then error(LABEL .. ": " .. tostring(err), 0) end
    print(LABEL .. ": complete")
    return true
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
