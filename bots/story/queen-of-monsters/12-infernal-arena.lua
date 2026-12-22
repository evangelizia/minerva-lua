--- name: Infernal Arena
--- keywords: story, queen of monsters, infernal arena, extra, na'al, naal, infernalarena
--- select[End at]: Na'al, Deadly Duo

-- Infernal Arena, ported from
-- QueenofMonsters/Extra/InfernalArena.cs. Quests 9356-9377
-- (chain slot 519) in the Infernal Arena, a solo-only map:
-- Celestial Arena runs first, then the bosses in order on the
-- equipped class (Skua's ArchPaladin/Solo swaps are not ported,
-- so bring the class you want to solo on), Void Highlord takes
-- over from 9375 if owned, and 9376-9377 are hard solo bosses
-- that want potions and a strong solo class. opts.returnEarly (or the End at select
-- set to Deadly Duo) stops after 9376, Skua's ReturnEarly
-- path; the full run ends at Na'al (9377), which gates the
-- Crowned Skull of Na'al shop row. Skua's AttackWithoutTarget
-- on 9376 is not ported; the hunt targets the boss by name.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")
local CelestialArena = require("bots.story.queen-of-monsters.11-celestial-arena")

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("InfernalArena: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("InfernalArena: quest " .. id .. " did not accept: "
            .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("InfernalArena: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("InfernalArena: quest " .. q.id .. " turn-in failed: "
            .. tostring(err), 0)
    end
    q.waitChain()
end

local HEAL_POTION_ID = 1749
local HEAL_POTION_SHOP = 1100
local HEAL_POTION_MAP = "embersea"

-- The Deadly Duo and Cervus Malus rules drink the slotted potion when
-- hurt (after Dinner Time, and after Contrarium ends), so make sure
-- the slot holds a healing potion before those fights: buy from the
-- embersea potion shop when the bag has none, then slot one. Slotting
-- locks the client for five seconds, waited out here first, like Cold
-- Thunder's slotPotion.
local function prepHealingPotion()
    local slotted = engine.inventory.potion
    if slotted and (slotted.item_id == HEAL_POTION_ID
        or slotted.name == "Health Potion") then
        return
    end
    if bot.inventory.count(HEAL_POTION_ID) < 1 then
        local bought, buyErr = bot.shop(HEAL_POTION_SHOP, HEAL_POTION_MAP)
            :buyId(HEAL_POTION_ID, 25)
        if not bought then
            print("InfernalArena: could not buy Health Potion: "
                .. tostring(buyErr) .. " (continuing with slotted potion)")
            return
        end
        local spent = 0
        while bot.inventory.count(HEAL_POTION_ID) < 1 and spent < 10000 do
            spent = spent + bot.wait(250)
        end
    end
    local started = engine.now()
    while engine.now() - started < 5000 do
        slotted = engine.inventory.potion
        if slotted and (slotted.item_id == HEAL_POTION_ID
            or slotted.name == "Health Potion") then
            bot.wait(5200)
            return
        end
        local ok, value = pcall(bot.combat.potion, HEAL_POTION_ID)
        local result = ok and value or tostring(value)
        if result == "wait" then
            bot.wait(5200)
            return
        elseif result == "cooldown" then
            return
        end
        bot.wait(200)
    end
    print("InfernalArena: could not slot Health Potion"
        .. " (continuing with slotted potion)")
end

local function run(returnEarly)
    print("InfernalArena: solo-only map; bosses past the Deadly Duo "
        .. "want potions and a strong solo class")

    if completedBefore(returnEarly and 9376 or 9377) then
        print("InfernalArena: already complete")
        return true
    end

    CelestialArena.main()

    killQuest(9356, "infernalarena", {
        { monster = "Infernal Mage", item = "Mage Construct Defeated", qty = 1 },
    })
    killQuest(9357, "infernalarena", {
        { monster = "Infernal Revenger", item = "Revenger Construct Defeated", qty = 1 },
    })
    killQuest(9358, "infernalarena", {
        { monster = "Infernal Harbinger", item = "Harbinger Construct Defeated", qty = 1 },
    })
    killQuest(9359, "infernalarena", {
        { monster = "First Fallen", item = "Fallen Construct Defeated", qty = 1 },
    })
    killQuest(9360, "infernalarena", {
        { monster = "Fallen Warlord", item = "Warlord Construct Defeated", qty = 1 },
    })
    killQuest(9361, "infernalarena", {
        { monster = "Malicious Maw", item = "Maw Construct Defeated", qty = 1 },
    })
    killQuest(9362, "infernalarena", {
        { monster = "Wicked Rotfinger", item = "Rotfinger Construct Defeated", qty = 1 },
    })
    killQuest(9363, "infernalarena", {
        { monster = "Dark Devourax", item = "Devourax Construct Defeated", qty = 1 },
    })
    killQuest(9364, "infernalarena", {
        { monster = "Corrupt Terror", item = "Terror Construct Defeated", qty = 1 },
    })
    killQuest(9365, "infernalarena", {
        { monster = "Infernal Abominator", item = "Abominator Construct Defeated", qty = 1 },
    })
    killQuest(9366, "infernalarena", {
        { monster = "Twisted Harpy", item = "Twisted Construct Defeated", qty = 1 },
    })
    killQuest(9367, "infernalarena", {
        { monster = "Infernal Izotz", item = "Izotz Construct Defeated", qty = 1 },
    })
    killQuest(9368, "infernalarena", {
        { monster = "Infernal Krampus", item = "Krampus Construct Defeated", qty = 1 },
    })
    killQuest(9369, "infernalarena", {
        { monster = "Destructive Defiler", item = "Defiler Construct Defeated", qty = 1 },
    })
    killQuest(9370, "infernalarena", {
        { monster = "Infernal Naga", item = "Naga Construct Defeated", qty = 1 },
    })
    killQuest(9371, "infernalarena", {
        { monster = "Accursed Agape", item = "Agape Construct Defeated", qty = 1 },
    })
    killQuest(9372, "infernalarena", {
        { monster = "Accursed Apephyrx", item = "Apephryx Construct Defeated", qty = 1 },
    })

    print("InfernalArena: boss Deadly Duo")
    prepHealingPotion()
    bot.combat.rules("Deadly Duo", "rules.deadly-duo")
    killQuest(9373, "infernalarena", {
        { monster = "Deadly Duo", item = "Duo Construct Defeated", qty = 1 },
    })
    print("InfernalArena: boss Cervus Malus")
    prepHealingPotion()
    bot.combat.rules("Cervus Malus", "rules.cervus-malus")
    killQuest(9374, "infernalarena", {
        { monster = "Cervus Malus", item = "Cervus Construct Defeated", qty = 1 },
    })

    local vhl = nil
    if bot.inventory.owns("Void HighLord (IoDA)") then
        vhl = "Void HighLord (IoDA)"
    elseif bot.inventory.owns("Void Highlord") then
        vhl = "Void Highlord"
    end
    if vhl then
        local ok, err = Class.equipClass(vhl)
        if not ok then
            print("InfernalArena: could not equip " .. vhl .. ": "
                .. tostring(err) .. " (continuing with equipped class)")
        end
    else
        print("InfernalArena: Void Highlord not owned, fighting with the "
            .. "equipped class (bring a solo-capable class)")
    end

    print("InfernalArena: boss Key of Sholemoh")
    bot.combat.rules("Key of Sholemoh", "rules.key-of-sholemoh")
    killQuest(9375, "infernalarena", {
        { monster = "Key of Sholemoh", item = "Key Construct Defeated", qty = 1 },
    })
    print("InfernalArena: boss Azalith's Scythe")
    bot.combat.rules("Azalith's Scythe", "rules.azaliths-scythe")
    -- 100% dodge on the wiki: targeted casts never land, so this hunt
    -- casts untargeted like Skua's AttackWithoutTarget for 9376.
    if not completedBefore(9376) then
        local q = accept(9376)
        if q then
            local ok, err = Shared.huntItem("infernalarena", {
                monster = "Azalith's Scythe",
                item = "Scythe Construct Defeated", qty = 1,
            }, { quest = q, timeout = false, untargeted = true })
            if not ok then
                error("InfernalArena: quest 9376 hunt"
                    .. " Scythe Construct Defeated failed: "
                    .. tostring(err), 0)
            end
            turnIn(q)
        end
    end

    if not returnEarly then
        print("InfernalArena: boss Na'al (a long solo fight; Void "
            .. "Highlord is confirmed able to do it)")
        bot.combat.rules("Na'al", "rules.naal")
        killQuest(9377, "infernalarena", {
            { monster = "Na'al", item = "Na'al Defeated", qty = 1 },
        })
    end
    print("InfernalArena: complete")
    return true
end

-- opts.returnEarly stops after 9376 (Skua's ReturnEarly path);
-- the entry-script default is the full run to Na'al, or the
-- End at select set to Deadly Duo.
function M.main(opts)
    opts = opts or {}
    local returnEarly = opts.returnEarly
    if returnEarly == nil and MINERVA.inputs["End at"] == "Deadly Duo" then
        returnEarly = true
    end
    return run(returnEarly)
end

if IS_MAIN then
    M.main()
end

return M
