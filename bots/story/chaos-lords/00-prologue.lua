--- name: Chaos Prologue
--- keywords: story, chaos, prologue, 13 lords of chaos, castle undead, shadowfall, chaoscrypt

-- Prologue, ported from Core13LoC.Prologue. Quests 183 and 176-180 clear
-- Castle Undead, the Drakath arrival cutscene opens ShadowFall (195-196),
-- then 6216-6219 rescue the knights in the Chaoscrypt and the Forest of
-- Chaos. Quest 6216's bond is five prison map items plus the bond bought
-- at the prison shop, the way Skua does it.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

-- A chain quest is done once its slot has reached the quest's own value.
local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Prologue: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then return end
    local ok, err = Shared.turnIn(q)
    if not ok then
        error("Prologue: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps)
    if not ok then error("Prologue: " .. tostring(err), 0) end
end

local function killQuest(id, map, items)
    completeQuest(id, map, items)
end

local function mapQuest(id, map, items)
    completeQuest(id, map, { { collect = items } })
end

-- The Arrival of Drakath: through the castle doors to ShadowFall, the
-- chain slot and alignment set the way Skua sends them, then ShadowFall
-- Quest1 (195) turned in. An alignment already chosen is left alone.
local function arrival()
    local q196 = bot.quest(196)
    local known = q196.ensureKnown()
    if known and q196.isUnlocked() then return end
    if bot.travel("castleundead", "King2", "Center") == false
        or bot.travel("shadowfall") == false then
        error("Prologue: could not reach ShadowFall", 0)
    end
    if bot.questValue(43) < 1 then
        engine.send("updateQuest", 43, 1)
        bot.quest(195).waitChain(3000)
    end
    if bot.questValue(41) == 0 then
        engine.send("updateQuest", 41, 1)
        local spent = 0
        while bot.questValue(41) ~= 1 and spent < 3000 do
            spent = spent + bot.wait(250)
        end
    end
    bot.wait(2000)
    bot.travel("shadowfall")
    bot.wait(2000)
    local q = accept(195)
    if q then
        turnIn(q)
        q.waitChain()
    end
end

-- Unlife Insurance (6216): five prison map items, then the bond itself
-- from the prison shop (1559), more map items if it still has not landed.
local function bondQuest()
    if completedBefore(6216) then return end
    local q = accept(6216)
    if not q then return end
    if bot.travel("prison") == false then
        error("Prologue: could not join prison", 0)
    end
    for _ = 1, 5 do
        if q.isReady() then break end
        engine.send("getMapItem", 39)
        bot.wait(1000)
    end
    if not q.isReady() then
        local called, bought, buyErr = pcall(function()
            return bot.shop(1559, "prison"):buyId(42993)
        end)
        if not called or not bought then
            error("Prologue: bond buy failed: " .. tostring(buyErr or bought), 0)
        end
        Shared.waitFor(42993, 1, { timeout = 5000 })
    end
    local spent = 0
    while not q.isReady() and spent < 60000 do
        engine.send("getMapItem", 39)
        spent = spent + bot.wait(1000)
    end
    if not q.isReady() then
        error("Prologue: Unlife Insurance Bond did not arrive", 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(6219) then
        print("Prologue: already complete")
        return
    end

    killQuest(183, "battleundera", {
        { monster = "Skeletal Fire Mage", item = "Defeated Fire Mage", qty = 4 },
    })
    killQuest(176, "swordhavenundead", {
        { monster = "Skeletal Soldier", item = "Slain Skeletal Soldier", qty = 5 },
    })
    killQuest(177, "swordhavenundead", {
        { monster = "Skeletal Ice Mage", item = "Frozen Bonehead", qty = 4 },
    })
    killQuest(178, "swordhavenundead", {
        { monster = "Undead Giant", item = "Undead Giant's Sword", qty = 1 },
    })
    mapQuest(179, "castleundead", {
        { send = 38, item = "Knights Talked to", qty = 5 },
    })
    killQuest(180, "castleundead", {
        { monster = "Skeletal Viking", item = "Skeleton Skulls", qty = 6 },
    })
    arrival()
    -- Quest 196's drop goes by two names: the quest data calls item 900
    -- "Sepulchures Remains", but the wiki lists the Chaorrupted Armor's
    -- temporary drop as "Sepulchure's Armor". Hunting the name the game
    -- actually drops never counts, so the bot kills the boss forever;
    -- hunt item 900 by id, which is what the turn-in consumes either way.
    killQuest(196, "chaoscrypt", {
        { monster = "Chaorrupted Armor", item = 900, qty = 1 },
    })
    bondQuest()
    mapQuest(6217, "chaoscrypt", {
        { send = 5662, item = "Speak to Sir Kuss", qty = 1 },
    })
    killQuest(6218, "chaoscrypt", {
        { monster = "Chaorrupted Knight", item = "Knight Defeated", qty = 10 },
    })
    killQuest(6219, "forestchaos", {
        { monster = "Chaorrupted Bear", item = "Chaorrupted Bear Defeated", qty = 1 },
        { monster = "Chaorrupted Wolf", item = "Chaorrupted Wolf Defeated", qty = 7 },
    })
    print("Prologue: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
