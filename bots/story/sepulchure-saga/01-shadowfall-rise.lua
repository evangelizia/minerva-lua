--- name: Shadowfall's Rise
--- keywords: story, sepulchure saga, shadowfall, noxus tower, luma fortress

-- Shadowfall's Rise, ported from CoreSepulchure.ShadowfallRise.
-- Quests 6539-6592 infiltrate Noxus Tower, break the Lightguard
-- siege and stem the corruption at Luma Fortress.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local POTION_SHOP = 2467
local POTION_NAME = "Bananach's Last Will"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("ShadowfallRise: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ShadowfallRise: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ShadowfallRise: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("ShadowfallRise: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

-- Send the room's map items until the accepted quest has every turn-in item;
-- map rooms hand out several quest items or changed counts. Hunts run first.
local function collectForQuest(q, map, sends)
    local arrived, joinErr = bot.travel(map)
    if arrived == false then
        return false, "could not join " .. tostring(map) .. ": " .. tostring(joinErr)
    end
    if bot.player.map == nil
        or tostring(bot.player.map):lower() ~= tostring(map):lower() then
        return false, "could not join " .. tostring(map)
    end
    local started = engine.now()
    while not q.isReady() do
        if engine.now() - started >= MAP_ITEM_TIMEOUT then
            return false, "map items did not arrive in " .. tostring(map)
        end
        local problem = q.turnInProblem()
        for _, send in ipairs(sends) do
            if q.isReady() then return true end
            engine.send("getMapItem", send)
            bot.wait(MAP_ITEM_PACE)
            if q.isReady() or q.turnInProblem() ~= problem then break end
        end
    end
    return true
end

local function mapItemQuest(id, map, sends, hunts)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, need in ipairs(hunts or {}) do
        local ok, err = Shared.huntItem(map, need)
        if not ok then
            error("ShadowfallRise: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("ShadowfallRise: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end


local function run()
    if completedBefore(6592) then
        print("ShadowfallRise: already complete")
        return
    end

    killQuest(6539, "noxustower", {
        { monster = "Slimeskull", item = "Embalming Fluid", qty = 8 },
    })
    killQuest(6540, "noxustower", {
        { monster = "Doomwood Treeant", item = "Lichmoss", qty = 6 },
    })
    killQuest(6541, "noxustower", {
        { monster = "Sanguine Souleater", item = "Eldritch Gore", qty = 1 },
    })
    killQuest(6542, "noxustower", {
        { monster = "Lightguard Caster", item = '"Raw Material"', qty = 10 },
    })
    killQuest(6543, "noxustower", {
        { monster = "Lightguard Caster", item = "Lightguard Slain", qty = 6 },
    })
    mapItemQuest(6544, "noxustower", { 6018 }, {
        { monster = "Lightguard Caster", item = "Lightguard Scroll", qty = 4 },
    })
    killQuest(6545, "noxustower", {
        { monster = "Lightguard Wolf", item = "Lightguard Wolf Slain", qty = 6 },
    })
    killQuest(6546, "noxustower", {
        { monster = "Lightguard Paladin", item = "Lightguard Intel", qty = 3 },
    })
    killQuest(6547, "noxustower", {
        { monster = "Slimeskull", item = "Necrotic Ooze", qty = 3 },
        { monster = "Lightguard Caster", item = "Lightguard Armor", qty = 4 },
        { monster = "Doomwood Treeant", item = "Arcane Energy", qty = 3 },
    })
    mapItemQuest(6548, "noxustower", { 6019 })
    mapItemQuest(6549, "noxustower", { 6020 })
    killQuest(6550, "noxustower", {
        { monster = "General Goldhammer", item = "General Goldhammer Defeated", qty = 1 },
    })
    killQuest(6560, "lightguardwar", {
        { monster = "Citadel Crusader", item = "Lightguard Medals", qty = 5 },
    })
    killQuest(6561, "lightguardwar", {
        { monster = "Citadel Crusader", item = "Mega Lightguard Medals", qty = 3 },
    })
    killQuest(6562, "lightguardwar", {
        { monster = "Citadel Crusader", item = "Bone Marrow", qty = 3 },
    })
    killQuest(6563, "lightguardwar", {
        { monster = "Slimeskull", item = "Arcane Ooze", qty = 5 },
    })
    killQuest(6564, "lightguardwar", {
        { monster = "Lightguard Engine", item = "Lightguard Siege Engine Battled", qty = 1 },
    })
    killQuest(6565, "lightguardwar", {
        { monster = "Scorching Flame", item = "Extinguish the Light", qty = 5 },
    })
    killQuest(6566, "lightguardwar", {
        { monster = "Citadel Crusader", item = "Gunpowder", qty = 3 },
    })
    killQuest(6567, "lightguardwar", {
        { monster = "Sigrid Sunshield", item = "Sigrid Sunshield Defeated", qty = 1 },
    })
    mapItemQuest(6581, "lumafortress", { 6098 }, {
        { monster = "Invasive Shadow", item = "Shadows Defeated", qty = 8 },
    })
    mapItemQuest(6582, "lumafortress", { 6099 }, {
        { monster = "Light Treeant", item = "Glowmoss", qty = 6 },
    })
    killQuest(6583, "lumafortress", {
        { monster = "Light Elemental", item = "Elemental Light", qty = 6 },
    })
    killQuest(6584, "lumafortress", {
        { monster = "Hapless Skeleton", item = "Test the Spell", qty = 1 },
    })
    killQuest(6585, "lumafortress", {
        { monster = "Light Treeant", item = "Sun Apples", qty = 6 },
    })
    mapItemQuest(6586, "lumafortress", { 6100 }, {
        { monster = "Lightwing", item = "Brilliant Feather", qty = 1 },
    })
    mapItemQuest(6587, "lumafortress", { 6101 })
    killQuest(6588, "lumafortress", {
        { monster = "Light Elemental", item = "Light Energy", qty = 10 },
    })
    killQuest(6589, "lumafortress", {
        { monster = "Living Shadow", item = "Shadows Banished", qty = 10 },
    })
    killQuest(6590, "lumafortress", {
        { monster = "Skeleton Minion", item = "Minion Subdued", qty = 10 },
    })
    killQuest(6591, "lumafortress", {
        { cell = "r4", pad = "Left", monster = "Corrupted Luma",
          item = "Luma Defeated", qty = 1 },
    })
    killQuest(6592, "lumafortress", {
        { monster = "Light Elemental", item = "Light Particles", qty = 5 },
    })
    print("ShadowfallRise: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
