--- name: DragonFable Origins
--- keywords: story, dragonfable, dragon fable origins, firewar, northmountain, charredplains, drakonnan

-- Ported from Story/DragonFableOrigins.cs: Great Fire War (6294-6299),
-- North Mountain (6301-6307), Charred Plains (6308-6311) and Drakonnan
-- (6312-6325), in order. Fights use the equipped class; Skua's Solo class
-- swaps before Uriax and 6299 are not ported, so bring a solo-capable class.
-- 6297 is its own quest (Perfect Pyritium x1); Skua re-accepts 6296 there.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local BOSS_TIMEOUT = 600000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("DragonFable Origins: quest " .. id .. " did not accept: "
            .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("DragonFable Origins: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("DragonFable Origins: quest " .. q.id .. " turn-in failed: "
            .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("DragonFable Origins: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function mapQuest(id, map, collect)
    completeQuest(id, map, { { collect = collect } })
end

-- 6299 pays on getting defeated by Akriloth, so the fight repeats until
-- the temporary item lands instead of expecting a kill. Basic attacks
-- only, in short bursts: a real rotation can out-heal the scripted defeat
-- and stalemate at full HP (Skua attacks with "*" and waits for the temp
-- item). No checkpoint is armed, so a death revives at spawn and the loop
-- jumps back in instead of bot.kill reviving us into the same unkillable
-- boss forever.
local function confrontAkriloth()
    if completedBefore(6299) then return end
    local q = accept(6299)
    if not q then return end
    if not bot.travel("firewar", "r10", "Left") then
        error("DragonFable Origins: could not reach firewar r10", 0)
    end
    bot.checkpoint(nil)
    bot.drop.add("Akriloth Faced")
    local function faced()
        return bot.inventory.count("Akriloth Faced", { temp = true }) >= 1
            or q.isCompleted() or Shared.chainCompleted(q)
    end
    local started = engine.now()
    while engine.now() - started < BOSS_TIMEOUT do
        if faced() then
            bot.drop.pickup({ "Akriloth Faced" })
            turnIn(q)
            return
        end
        local hp = engine.player.hp
        if hp ~= nil and hp <= 0 then
            -- The temp item may land through the death wait; bot.wait
            -- revives us, then the loop jumps back in if it did not.
            while not faced() and engine.now() - started < BOSS_TIMEOUT do
                bot.wait(250)
                local nowHp = engine.player.hp
                if nowHp ~= nil and nowHp > 0 then break end
            end
        else
            if tostring(bot.cell() or ""):lower() ~= "r10" then
                bot.travel("firewar", "r10", "Left")
            end
            bot.combat.fight("Akriloth", function() return "aa" end,
                { timeout = 10000 })
            bot.drop.pickup({ "Akriloth Faced" })
            bot.wait(500)
        end
    end
    if faced() then
        bot.drop.pickup({ "Akriloth Faced" })
        turnIn(q)
        return
    end
    error("DragonFable Origins: Akriloth Faced did not arrive", 0)
end

function M.greatFireWar()
    if completedBefore(6299) then return true end

    killQuest(6294, "firewar", {
        { monster = "Fire Dragon", item = "Fire Dragon Scale", qty = 5 },
    })
    killQuest(6295, "firewar", {
        { monster = "Fire Dragon", item = "Fire Dragon Heart", qty = 3 },
    })
    killQuest(6296, "firewar", {
        { monster = "Inferno Dragon", item = "Pyritium Shards", qty = 5,
            cell = "r8", pad = "Right" },
    })
    killQuest(6297, "firewar", {
        { monster = "Inferno Dragon", item = "Perfect Pyritium", qty = 1,
            cell = "r8", pad = "Right" },
    })
    killQuest(6298, "firewar", {
        { monster = "Uriax", item = "Uriax Slain", qty = 1 },
    })
    -- 6300 is commented out in Skua ("Quest not required!") and not ported.
    confrontAkriloth()

    print("DragonFable Origins: Great Fire War complete")
    return true
end

function M.northMountain()
    if completedBefore(6307) then return true end

    completeQuest(6301, "northmountain", {
        { monster = "Ice Elemental", item = "Monsters Defeated", qty = 8 },
        { collect = { { send = 5812, item = "Mountain Explored", qty = 1 } } },
    })
    killQuest(6302, "northmountain", {
        { monster = "Ice Elemental", item = "First Rune", qty = 1 },
    })
    killQuest(6303, "northmountain", {
        { monster = "Ursice Savage", item = "Second Rune", qty = 1 },
    })
    killQuest(6304, "northmountain", {
        { monster = "Ice Spitter", item = "Third Rune", qty = 1 },
    })
    killQuest(6305, "northmountain", {
        { monster = "Ice Elemental", item = "Final Rune", qty = 1 },
    })
    mapQuest(6306, "northmountain", {
        { send = 5813, item = "Runes Placed", qty = 4 },
        { send = 5814, item = "Cave Unlocked", qty = 1 },
    })
    killQuest(6307, "northmountain", {
        { monster = "Izotz", item = "Izotz Defeated", qty = 1 },
    })

    print("DragonFable Origins: North Mountain complete")
    return true
end

function M.charredPlains()
    if completedBefore(6311) then return true end

    killQuest(6308, "charredplains", {
        { monster = "Fire Dragon", item = "Akriloth's Ally Defeated", qty = 8 },
    })
    mapQuest(6309, "charredplains", {
        { send = 5815, item = "Meet With The Brothers", qty = 1 },
    })
    killQuest(6310, "charredplains", {
        { monster = "Akriloth", item = "Akriloth Slain", qty = 1 },
    })
    killQuest(6311, "northmountain", {
        { monster = "Izotz", item = "Ice Crystal", qty = 1 },
    })

    print("DragonFable Origins: Charred Plains complete")
    return true
end

function M.drakonnan()
    if completedBefore(6325) then return true end

    mapQuest(6312, "drakonnan", {
        { send = 5827, item = "Lava Nuggets", qty = 5 },
    })
    killQuest(6313, "drakonnan", {
        { monster = "Fire Dragon", item = "Pristine Dragon Scales", qty = 4 },
    })
    killQuest(6314, "drakonnan", {
        { monster = "Living Lava", item = "Lava Steel", qty = 4 },
    })
    killQuest(6315, "drakonnan", {
        { monster = "Fire Dragon", item = "Shards of the Frozen Claymore", qty = 10 },
    })
    killQuest(6316, "northmountain", {
        { monster = "Ice Elemental", item = "Ice Essences", qty = 8 },
    })
    mapQuest(6317, "northmountain", {
        { send = 5826, item = "Cryogenic Decacrystals", qty = 6 },
    })
    killQuest(6318, "drakonnan", {
        { monster = "Fire Elemental", item = "Fire Gems", qty = 5 },
    })
    killQuest(6319, "drakonnan", {
        { monster = "Living Fire", item = "Inferno Heart", qty = 1 },
    })
    killQuest(6320, "drakonnan", {
        { monster = "Fire Dragon", item = "Dragons Slain", qty = 6 },
    })
    killQuest(6321, "drakonnan", {
        { monster = "Living Lava", item = "Area Cooled", qty = 4 },
    })
    killQuest(6322, "drakonnan", {
        { monster = "Fire Elemental", item = "Enemies Defeated", qty = 10 },
    })
    killQuest(6323, "drakonnan", {
        { monster = "Fire Elemental", item = "Key Piece", qty = 4 },
    })
    killQuest(6324, "drakonnan", {
        { monster = "Drakonnan", item = "Drakonnan Defeated", qty = 1 },
    })
    killQuest(6325, "drakonnan", {
        { monster = "Ultra Drakonnan", item = "Ultra Drakonnan Defeated", qty = 1 },
    })

    print("DragonFable Origins: Drakonnan complete")
    return true
end

function M.main()
    M.greatFireWar()
    M.northMountain()
    M.charredPlains()
    M.drakonnan()
    return true
end

if IS_MAIN then
    M.main()
end

return M
