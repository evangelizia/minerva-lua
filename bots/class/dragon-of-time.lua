--- name: Dragon of Time Class
--- keywords: dragon of time, dot, class, timeinn, inn at the edge of time, dragon of time armor
--- select[Rank up to 10]: Yes, No
--- select[Extras]: Yes, No

-- Dragon of Time class unlock, ported from Other/Classes/DragonOfTime.cs
-- (GetDoT): the slot 371 chain 7716-7724 at the Inn at the Edge of
-- Time, an optional rank-up to 10, then I'm Loving It My Way (7725)
-- three times for the Horns, Horns + Ponytail and Wings + Tail extras.
-- DotArmorOnly is opts.armorOnly: the chain stops after Through the
-- Wormhole (7719), which pays the Dragon of Time Armor.
--
-- Reused instead of reimplemented: leveling (bots/farm/leveling),
-- Loremaster rank 4 (bots/rep/loremaster), Darkon's Receipts
-- (lib/darkon), The Reshaper and Shifting Pyramid (their story
-- modules, pcall-wrapped because they raise on failure), the
-- Collector storyline (bots/story/collector), the CruxShip storyline
-- (bots/story/cruxship, run before 7716: completing 4613 is what
-- keeps the mummies map open), the Golden Blade of
-- Fate, Pink Blade of Destruction, Mysterious Egg and Blade of Awe
-- item modules, the Borgars storyline (bots/story/borgars), and the
-- class rank-up (bots/farm/rank-up-class). Chain rewards are banked
-- after each turn-in the way Skua banks them, except the class
-- itself and the 7719 armor.
--
-- Not ported, matching the other class ports: Skua's
-- EquipClass(Farm/Solo/Dodge) swaps and boosts (fights use the
-- equipped class, so bring a solo-capable class -- Desoloth,
-- Trigoras, Incarnation of Time and the 7721-7723 bosses are solo
-- checks), its publicRoom hunts (bot.travel joins the configured
-- room, private with ALWAYS PRIVATE ROOM on), and
-- KillArchFiendDragonLord's preferred classes (a plain underlair
-- hunt for Dragon's Plasma when the Mutated Void Dragon falls short).
-- Items, quantities, maps and monsters cross-checked against the
-- quest definitions and the wiki's Dragon of Time (Class) page.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local Loremaster = require("bots.rep.loremaster")
local Darkon = require("lib.darkon")
local RankUp = require("bots.farm.rank-up-class")
local Reshaper = require("bots.story.queen-of-monsters.07-the-reshaper")
local ShiftingPyramid = require("bots.story.throne-of-darkness.09-shifting-pyramid")
local Collector = require("bots.story.collector")
local Borgars = require("bots.story.borgars")
local Cruxship = require("bots.story.cruxship")
local TowerOfDoom = require("bots.story.tower-of-doom")
local BoA = require("bots.items.boosted.blade-of-awe")
local Egg = require("bots.items.mysterious-egg")
local GBoF = require("bots.items.golden-blade-of-fate")
local PBoD = require("bots.items.pink-blade-of-destruction")

local CLASS = "Dragon of Time"
local EXTRAS = {
    "Dragon of Time Horns",
    "Dragon of Time Horns + Ponytail",
    "Dragon of Time Wings + Tail",
}
local BUNS = "Burger Buns"
local BUNS_QTY = 5

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function ownsAll(items)
    for _, item in ipairs(items) do
        if not bot.inventory.owns(item) then return false end
    end
    return true
end

-- Banks the named rewards after a turn-in (Skua's ToBank lists).
local function bankAfterTurnIn(names)
    return function()
        for _, name in ipairs(names or {}) do
            if bot.inventory.count(name) > 0 then
                bot.inventory.bankDeposit(name)
            end
        end
    end
end

local function runQuest(id, steps, opts)
    opts = opts or {}
    if opts.register_rewards == nil then opts.register_rewards = true end
    if opts.bank then
        opts.afterTurnIn = bankAfterTurnIn(opts.bank)
    end
    local ok, err = Class.runQuest(id, steps, opts)
    if not ok then
        print("DragonOfTime: " .. tostring(err))
    end
    return ok, err
end

-- Raw chain-slot moves, like Skua's UpdateQuest(value, slot): 7722 and
-- 7724 advance the Tower of Doom chain (slot 159) to value 9 and 10 to
-- open towerofdoom9 and towerofdoom10. Shared.updateChain only moves a
-- slot forward to a named quest's own value, so the literal slot goes
-- through engine.send the way King's Echo does.
local function updateSlotForward(slot, value)
    if bot.questValue(slot) >= value then return true end
    engine.send("updateQuest", slot, value)
    local spent = 0
    while bot.questValue(slot) < value and spent < 3000 do
        spent = spent + bot.wait(250)
    end
    -- The server refuses some slot jumps outright (slot 159 ignores
    -- updateQuest entirely on this account). Warn and continue, like
    -- Shared.updateChain, instead of aborting the whole class: the
    -- boss hunts below walk the tower screens on the host either way.
    if bot.questValue(slot) < value then
        print("DragonOfTime: chain slot " .. slot .. " did not reach "
            .. value .. " (continuing)")
    end
    return true
end

-- towerofdoom9/10 r10 is a locked screen on the host: a generic hunt
-- transfer there is refused and the slot move above does not open
-- it. Walk the screens clear via the Tower of Doom module, then farm
-- the boss in its cell until the item count lands.
local function huntTowerBoss(floor, monsterName, item, qty)
    if bot.inventory.count(item) >= qty then return true end
    -- On the host the tower entry (Prison) only opens to the next
    -- floor's accepted quest, and slot 159 only advances through
    -- real floor turn-ins, so play the story up to this floor first
    -- (completed floors skip). The walk below then reaches r10.
    local progressed, progressErr = TowerOfDoom.towerProgress(floor)
    if not progressed then return false, progressErr end
    bot.drop.add(item)
    local stalls, lastCount = 0, bot.inventory.count(item)
    local bossCell
    while bot.inventory.count(item) < qty do
        if bossCell == nil or bot.cell() ~= bossCell then
            local walked, cellOrErr = TowerOfDoom.walkToBoss(floor)
            if not walked then return false, cellOrErr end
            bossCell = cellOrErr
        end
        bot.checkpoint()
        local monster = bot.monster(monsterName)
        if monster then
            local result = bot.kill(monster, { timeout = 600000 })
            bot.drop.pickup({ item })
            local nowCount = bot.inventory.count(item)
            if nowCount > lastCount then
                lastCount = nowCount
                stalls = 0
            elseif result == "killed" then
                stalls = stalls + 1
                if stalls >= 200 then
                    bot.checkpoint(nil)
                    return false, "no progress after " .. stalls
                        .. " kills hunting " .. item
                end
            end
        else
            bot.wait(500)
        end
    end
    bot.checkpoint(nil)
    return true
end

local function setSlot(slot, value)
    engine.send("updateQuest", slot, value)
    local spent = 0
    while bot.questValue(slot) ~= value and spent < 3000 do
        spent = spent + bot.wait(250)
    end
    return true
end

local function buyById(shop, map, itemId, name)
    if bot.inventory.count(itemId) >= 1 then return true end
    if Shared.ensureBag(itemId, 1) then return true end
    local before = bot.inventory.count(itemId)
    -- A lost shop reply fails the buy without consuming anything;
    -- retry before giving up, checking the bag between attempts so
    -- a buy that did land is never spent twice.
    local bought, err = false, nil
    for _ = 1, 3 do
        if bot.inventory.count(itemId) > before then bought = true break end
        local called
        called, bought, err = pcall(function()
            return bot.shop(shop, map):buyId(itemId, 1)
        end)
        if not called then
            bought, err = false, bought
        end
        if bought then break end
        bot.wait(1000)
    end
    if not bought and bot.inventory.count(itemId) <= before then
        return false, "could not buy " .. name .. ": " .. tostring(err)
    end
    if not Shared.waitFor(itemId, before + 1, { timeout = 5000 }) then
        return false, name .. " did not arrive after buying it"
    end
    return true
end

-- KillTrigoras Phase 2: the boss throws the avatar back to Enter on
-- every kill, so jump back to r4a and fight again until the three
-- Tenacity drops land.
local function killTrigoras()
    bot.drop.add("Trigoras's Tenacity")
    while bot.inventory.count("Trigoras's Tenacity") < 3 do
        local arrived = bot.travel("trigoras", "r4a", "Left")
        if arrived == false then
            return false, "could not reach trigoras r4a"
        end
        bot.checkpoint()
        local result = bot.kill("Trigoras", { timeout = 120000 })
        bot.drop.pickup({ "Trigoras's Tenacity" })
        if result ~= "killed" then
            bot.wait(500)
        end
    end
    bot.checkpoint(nil)
    return true
end

local function ensureCodex()
    if Shared.ensureBag("Chronomancer's Codex", 1) then return true end
    -- Dragonoid of Hours is a legendary-rarity drop players bank for
    -- years: a banked copy counts, or the hunt below grinds a second.
    if not Shared.ensureBag("Dragonoid of Hours", 1) then
        local ok, err = Shared.huntItem("mqlesson", {
            monster = "Dragonoid", item = "Dragonoid of Hours", qty = 1,
        }, { timeout = false })
        if not ok then return false, err end
    end
    return Shared.huntItem("timespace", {
        monster = "Chaos Lord Iadoa", item = "Chronomancer's Codex", qty = 1,
    }, { timeout = false })
end

local function sagaMain(module, label)
    local called, result = pcall(function() return module.main() end)
    if not called then
        return false, label .. " failed: " .. tostring(result)
    end
    return result ~= false
end

local function ensureReshaper()
    return sagaMain(Reshaper, "The Reshaper")
end

local function ensureShiftingPyramid()
    return sagaMain(ShiftingPyramid, "Shifting Pyramid")
end

local function ensureCruxShip()
    return sagaMain(Cruxship, "Crux Ship")
end

-- The feather and singularity are repeatable-quest rewards (itemsS)
-- that 7721 consumes, so a copy already earned in an earlier run may
-- be long gone while the chain slot still reads complete. Skua
-- re-accepts and re-completes 6286/5186 unconditionally; forcing the
-- run (skipCompleted = false) matches that, and ensureBag withdraws
-- a banked copy first when one is still around.
local function ensureRewardQuestReward(item, questId, steps)
    if Shared.ensureBag(item, 1) then return true end
    local ok, err = runQuest(questId, steps, { skipCompleted = false })
    if not ok then return false, err end
    if not Shared.waitFor(item, 1, { timeout = 10000 }) then
        return false, item .. " did not arrive after quest " .. questId
    end
    return true
end

local function ensureFeather()
    return ensureRewardQuestReward("Semiramis Feather", 6286, {
        { map = "guardiantree", cell = "r12", pad = "Left",
            monster = "Terrane", item = "Terrane Defeated", qty = 1 },
    })
end

local function ensureSingularity()
    return ensureRewardQuestReward("Starlight Singularity", 5186, {
        { map = "whitehole", monster = "Mehensi Serpent",
            item = "Mehen Slain", qty = 1 },
    })
end

-- 7724's Conquered Past only drops with the chaos chain opened at
-- quest 3880's value, which would clobber the account's real Lord of
-- Chaos progress in slot 182: save it, open 3880, hunt, restore.
local function huntConqueredPast()
    local saved = bot.questValue(182)
    Shared.updateChain(3880)
    local ok, err = Shared.huntItem("chaoslord", {
        cell = "r2", pad = "Left", item = "Conquered Past", qty = 1,
    }, { timeout = false })
    if saved ~= nil then
        setSlot(182, saved)
    end
    return ok, err
end

local QUESTS = {
    { id = 7716, pre = ensureCruxShip, steps = {
        { run = function() return Shared.updateChain(4614) end },
        { map = "mummies", cell = "Enter", pad = "Spawn",
            item = "Lost Hieroglyphic", qty = 30 },
        { run = function() return Loremaster.main(4) end },
        { run = function()
            return buyById(651, "librarium", 56794, "Myths of Lore")
        end },
        { map = "timelibrary", cell = "FrameAQ", pad = "Left",
            item = "Historia Page", qty = 100 },
        { map = "kingcoal", monster = "Frost King",
            item = "Frost King's Story", qty = 1 },
        { map = "baconcatyou", cell = "Enter", pad = "Spawn",
            item = "Your Own Memories", qty = 1 },
    }, opts = { bank = { "Dragon of Time Helm", "Dragon of Time Ponytail" } } },
    { id = 7717, steps = {
        { map = "dragonchallenge", monster = "Desoloth the Final",
            item = "Desoloth's Destructive Aura", qty = 1 },
        { run = function() return Shared.updateChain(899) end },
        { map = "blindingsnow", monster = "Nythera",
            item = "Nythera's Patience", qty = 1 },
        { run = function()
            bot.drop.add("Key of Greed")
            return true
        end },
        { map = "greed", monster = "Goregold",
            item = "Goregold's Luck", qty = 1 },
        { map = "darkplane", monster = "Victorious",
            item = "Victorious's Dignity", qty = 1 },
        { run = killTrigoras },
    }, opts = { bank = {
        "Dragon of Time Runes", "Dragon of Time Wings", "Dragon of Time Tail",
    } } },
    { id = 7718, gate = 31, steps = {
        { run = function() return GBoF.main() end },
        { run = function() return PBoD.main() end },
        { map = "underworld", monster = "Laken",
            item = "Cross-Era Stabilizer", qty = 1 },
        { run = ensureCodex },
        { map = "arena", monster = "Timestream Rider",
            item = "Timestream String", qty = 100 },
    }, opts = { bank = {
        "Dragon of Time FangBlade", "Dual Dragon of Time FangBlades",
    } } },
    { id = 7719, gate = 40, steps = {
        { map = "cathedral", monster = "Incarnation of Time",
            item = "Time Loop Broken", qty = 1 },
        { map = "portalwar", cell = "r4", pad = "Right",
            item = "Anomaly Silenced", qty = 100 },
        { map = "portalmaze", monster = "ChronoLord",
            item = "Chronolord Stopped", qty = 50 },
        { map = "ubear", monster = "Cornholio",
            item = "Is This a Wormhole?", qty = 1 },
    } },
    { id = 7720, gate = 60, steps = {
        { map = "lairdefend", monster = "Dragon Summoner",
            item = "Dimensional Dragon Portal", qty = 2 },
        { map = "bosschallenge", monster = "Grievous Inbunche",
            item = "Brutal Slash Studied", qty = 10 },
        { map = "hydrachallenge", cell = "h90", pad = "Left",
            item = "Epic Hydra Fang", qty = 125 },
    }, opts = { bank = { "Dragon of Time Daggers", "Dragon of Time Cleaver" } } },
    { id = 7721, gate = 60, steps = {
        { map = "ivoliss", monster = "Ivoliss", item = "Sword of Voids", qty = 1 },
        { run = function() return Darkon.farmReceipt(100) end },
        { run = ensureReshaper },
        { run = ensureFeather },
        { map = "aqw3d", cell = "r13", pad = "Bottom",
            item = "Cross-Dimensional Weapons", qty = 300 },
        { run = ensureShiftingPyramid },
        { run = ensureSingularity },
        { run = function() return Collector.main() end },
        { run = function()
            return buyById(325, "collection", 56815, "Collectible Collector")
        end },
    }, opts = { bank = { "Ascended Dragon of Time Runes", "Runes Of Time" } } },
    { id = 7722, gate = 65, steps = {
        { map = "moonlab", monster = "Slime Mold",
            item = "Unyielding Slime", qty = 300 },
        { map = "bosschallenge", monster = "Mutated Void Dragon",
            item = "Omnipotent Cells", qty = 20 },
        { map = "underlair", monster = "ArchFiend DragonLord",
            item = "Dragon's Plasma", qty = 20 },
        { map = "chaoskraken", monster = "Chaos Kraken",
            item = "Chaotic Invertebrae", qty = 20 },
        { run = function() return updateSlotForward(159, 9) end },
        { run = function()
            return huntTowerBoss(9, "Dread Fang", "Cryostatic Essence", 20)
        end },
        { map = "castleroof", monster = "Ultra Chaos Dragon",
            item = "Salvaged Chaos Dragon Biomass", qty = 20 },
    }, opts = { bank = { "Dragon of Time Reaper", "Dragon of Time WingBlade" } } },
    { id = 7723, gate = 70, steps = {
        { map = "volcano", cell = "r10", pad = "Left", monster = "Fire Imp",
            item = "Fire Essence", qty = 3000 },
        { map = "charredplains", monster = "Akriloth",
            item = "Akriloth's Flametongue", qty = 100 },
        { map = "ultraphedra", monster = "Ultra Phedra",
            item = "Immortal Embers", qty = 50 },
        { map = "thevoid", monster = "Reaper",
            item = "Ashes from the Void Realm", qty = 50 },
    }, opts = { bank = { "Ascended Dragon of Time" } } },
    { id = 7724, gate = 75,
        pre = function() return BoA.main() end,
        steps = {
            { run = function() return Egg.main() end },
            { run = huntConqueredPast },
            { run = function() return updateSlotForward(159, 10) end },
            { run = function()
                return huntTowerBoss(10, "Slugbutter", "Slugbutter Trophy", 100)
            end },
            { map = "icewing", monster = "Warlord Icewing",
                item = "Icewing's Laurel", qty = 30 },
        },
        opts = { bank = {
            "Ascended Dragon of Time Morph", "Ascended Dragon of Time Wings",
        } } },
}

local function farmBurgerBuns()
    bot.drop.add(BUNS)
    while bot.inventory.count(BUNS) < BUNS_QTY do
        -- 7522's own turn-in advances slot 353 to its value, so every
        -- round after the first needs the forced re-run too.
        local ok, err = runQuest(7522, {
            { map = "borgars", monster = "Burglinster",
                item = "Burglinster Cured", qty = 1 },
        }, { skipCompleted = false })
        if not ok then return false, err end
        print("DragonOfTime: Burger Buns " .. bot.inventory.count(BUNS)
            .. "/" .. BUNS_QTY)
    end
    return true
end

-- I'm Loving It My Way (7725), once per missing extra: farm the buns,
-- merge the Borgar, turn in on the extra still needed.
local function getExtras()
    if not Borgars.main() then
        return false, "Borgars storyline did not complete"
    end
    if not Leveling.main(75) then
        return false, "level 75 not reached"
    end
    for _, extra in ipairs(EXTRAS) do
        if bot.inventory.owns(extra) then
            print("DragonOfTime: extra already owned: " .. extra)
        else
            local q, acceptErr = Shared.acceptQuest(7725)
            if not q then
                return false, "quest 7725 did not accept: " .. tostring(acceptErr)
            end
            local ok, err = farmBurgerBuns()
            if not ok then return false, err end
            ok, err = buyById(1884, "borgars", 54650, "Borgar")
            if not ok then return false, err end
            local turned, turnErr = Shared.turnIn(q, {
                choice = q.rewardChoice(extra),
                register_rewards = true,
            })
            if not turned then
                return false, "quest 7725 turn-in failed: " .. tostring(turnErr)
            end
            if not Shared.waitFor(extra, 1, { timeout = 10000 }) then
                return false, extra .. " did not arrive after the 7725 turn-in"
            end
            print("DragonOfTime: extra acquired: " .. extra)
        end
    end
    for _, extra in ipairs(EXTRAS) do
        if bot.inventory.count(extra) > 0 then
            bot.inventory.bankDeposit(extra)
        end
    end
    return true
end

function M.getDoT(opts)
    opts = opts or {}
    if opts.rankUp == nil then opts.rankUp = true end
    if opts.doExtra == nil then opts.doExtra = true end

    if bot.inventory.owns(CLASS)
        and (opts.armorOnly or not opts.doExtra or ownsAll(EXTRAS)) then
        print("DragonOfTime: already owned")
        return true
    end

    for _, entry in ipairs(QUESTS) do
        if entry.gate and not Leveling.main(entry.gate) then
            print("DragonOfTime: not acquired")
            return false
        end
        if entry.pre then
            local ok, err = entry.pre()
            if not ok then
                print("DragonOfTime: " .. tostring(err))
                print("DragonOfTime: not acquired")
                return false
            end
        end
        local qopts = {}
        for key, value in pairs(entry.opts or {}) do
            qopts[key] = value
        end
        if entry.id == 7724 and not bot.inventory.owns(CLASS) then
            -- Skua re-runs Hero's Heartbeat when the class itself is
            -- missing even though the chain slot already advanced.
            qopts.skipCompleted = false
        end
        local ok, err = runQuest(entry.id, entry.steps, qopts)
        if not ok then
            print("DragonOfTime: not acquired")
            return false
        end
        if opts.armorOnly and entry.id == 7719 then
            if bot.inventory.owns("Dragon of Time Armor") then
                print("DragonOfTime: armor acquired")
                return true
            end
            print("DragonOfTime: Dragon of Time Armor did not arrive after 7719")
            return false
        end
    end

    if not bot.inventory.owns(CLASS) then
        print("DragonOfTime: not acquired")
        return false
    end
    print("DragonOfTime: acquired")

    if opts.rankUp and not RankUp.rankUpClass(CLASS, { label = "DragonOfTime" }) then
        return false, "Dragon of Time acquired but rank 10 not reached"
    end

    if opts.doExtra then
        local ok, err = getExtras()
        if not ok then
            print("DragonOfTime: " .. tostring(err))
            return false, "Dragon of Time acquired but extras incomplete"
        end
        print("DragonOfTime: extras acquired")
    end
    return true
end

M.acquire = M.getDoT

function M.main()
    local ok, err = M.getDoT({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
        doExtra = input("Extras", "Yes") == "Yes",
    })
    if not ok then
        print("DragonOfTime: " .. tostring(err))
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
