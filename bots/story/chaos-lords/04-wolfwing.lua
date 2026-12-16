--- name: Wolfwing
--- keywords: story, chaos, wolfwing, darkovia, 13 lords of chaos

-- Wolfwing, the fourth Lord of Chaos, ported from Core13LoC.Wolfwing.
-- The later quests share one chain slot; the final ending slot is advanced
-- the same way Skua does it so the alignment change is not forced.

local IS_MAIN = bot.isMain()

local M = {}

local COLLECT_TIMEOUT = 30000
local COLLECT_PACE = 1000
local REWARD_TIMEOUT = 20000
local REWARD_POLL = 250
local CHAIN_TIMEOUT = 5000
local HUNT_TIMEOUT = 600000
local BOSS_TIMEOUT = 600000

local function lower(text)
    return tostring(text or ""):lower()
end

local function nameKey(text)
    local collapsed = tostring(text or ""):gsub("%s+", " ")
    return collapsed:match("^%s*(.-)%s*$"):lower()
end

local function bagQty(item)
    if type(item) == "number" then
        local row = engine.inventory.items[item]
        return row and (row.qty or 0) or 0
    end
    local wanted = nameKey(item)
    local total = 0
    for _, row in pairs(engine.inventory.items or {}) do
        if nameKey(row.name) == wanted then total = total + (row.qty or 1) end
    end
    return total
end

local function questData(id)
    local q = bot.quest(id)
    if not q.ensureKnown() then return nil end
    return q.data()
end

-- A chain quest is done once its slot has reached the quest's own value.
local function completedBefore(id)
    local data = questData(id)
    if not data or not data.slot or data.slot < 0 then return false end
    return bot.questValue(data.slot) >= (data.value or 0)
end

local function waitChain(id, timeout)
    local data = questData(id)
    if not data or not data.slot or data.slot < 0 then return true end
    local target = data.value or 0
    if target <= 0 then return true end
    local spent = 0
    local limit = timeout or CHAIN_TIMEOUT
    while bot.questValue(data.slot) < target do
        if spent >= limit then return false end
        spent = spent + bot.wait(100)
    end
    return true
end

local function markQuest(id)
    local data = questData(id)
    if not data or not data.slot or data.slot < 0 or not data.value then
        error("Wolfwing: quest " .. id .. " has no chain slot", 0)
    end
    if engine.player.mode ~= "host" then return end
    local ok, err = pcall(engine.call, "call", "world.setQuestValue", { data.slot, data.value })
    if not ok then
        error("Wolfwing: quest " .. id .. " chain value did not update: " .. tostring(err), 0)
    end
end

local function waitFor(item, qty, timeout)
    local spent = 0
    local limit = timeout or REWARD_TIMEOUT
    while bagQty(item) < qty do
        if spent >= limit then return false end
        spent = spent + bot.wait(REWARD_POLL)
    end
    return true
end

local function joinMap(map)
    bot.travel(map)
    if not engine.player.map or lower(engine.player.map) ~= lower(map) then
        error("Wolfwing: could not join " .. map, 0)
    end
end

local function accept(id)
    local q = bot.quest(id)
    local ok, err = q.accept()
    if not ok then
        local data = q.data()
        if data and data.once and lower(err):find("one time quest only", 1, true) then
            return nil
        end
        error("Wolfwing: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function registerRewards(q)
    local data = q.data()
    local rewards = data and data.reward_items and data.reward_items.itemsS
    for _, reward in ipairs(rewards or {}) do
        if not reward.coins then
            if reward.item_id and reward.item_id > 0 then bot.drop.add(reward.item_id) end
            if reward.name and reward.name ~= "" then bot.drop.add(reward.name) end
        end
    end
end

local function waitRewards(q)
    local data = q.data()
    local rewards = data and data.reward_items and data.reward_items.itemsS
    for _, reward in ipairs(rewards or {}) do
        local id = reward.item_id
        if id and id > 0 and not reward.coins and not waitFor(id, reward.qty or 1) then
            error("Wolfwing: quest " .. q.id .. " reward "
                .. tostring(reward.name or id) .. " did not arrive", 0)
        end
    end
end

local function turnIn(q, wait_rewards)
    registerRewards(q)
    local ok, err = q.turnIn()
    if not ok then
        error("Wolfwing: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    if wait_rewards ~= false then waitRewards(q) end
    waitChain(q.id)
end

-- Kills in one named cell, staying there; no monster means anything alive in
-- the cell. An armed checkpoint lets the wait tick revive and walk back.
local function huntInCell(map, cell, pad, monster, item, qty)
    if bagQty(item) >= qty then return true end
    bot.travel(map, cell, pad)
    if not engine.player.map or lower(engine.player.map) ~= lower(map) then
        return false, "could not join " .. map
    end
    local here = bot.cell()
    if here and lower(here) ~= lower(cell) then
        return false, "could not reach " .. cell
    end
    bot.checkpoint()
    bot.drop.add(item)
    local query
    if type(monster) == "number" then
        local id = monster
        query = function(found) return found == id end
    elseif monster then
        local wanted = nameKey(monster)
        query = function(_, row) return nameKey(row.name) == wanted end
    else
        query = function() return true end
    end
    local started = engine.now()
    while bagQty(item) < qty do
        local remaining = HUNT_TIMEOUT - (engine.now() - started)
        if remaining <= 0 then
            bot.checkpoint(nil)
            return false, "hunt timed out: " .. tostring(item)
        end
        if bot.monster(query) then
            local result = bot.kill(query, { timeout = remaining })
            bot.drop.pickup({ item })
            if result ~= "killed" then bot.wait(250) end
        else
            bot.wait(250)
        end
    end
    bot.checkpoint(nil)
    return true
end

local function monsterCell(monster)
    local wanted = nameKey(monster)
    local rows = {}
    for id, row in pairs(engine.placements()) do
        if row.cell and row.name and nameKey(row.name) == wanted then
            rows[#rows + 1] = { id = id, cell = row.cell }
        end
    end
    table.sort(rows, function(a, b) return a.id < b.id end)
    return rows[1] and rows[1].cell
end

-- Quest-objective temp items can be granted on a kill without appearing in
-- the monster's drop table. Kill the placed monster directly and watch the
-- bag instead of searching drop tables.
local function huntMonster(map, monster, item, qty)
    if not engine.player.map or lower(engine.player.map) ~= lower(map) then
        joinMap(map)
    end
    local cell = monsterCell(monster)
    if not cell then
        return false, "no placement for " .. tostring(monster)
    end
    return huntInCell(map, cell, nil, monster, item, qty)
end

local function huntItem(map, need)
    if need.cell then
        return huntInCell(map, need.cell, need.pad or "Left", need.monster, need.item, need.qty)
    end
    if need.monster then
        return huntMonster(map, need.monster, need.item, need.qty)
    end
    return false, "no monster for " .. tostring(need.item)
end

local function collectMapItems(id, map, items)
    joinMap(map)
    local spent = 0
    while true do
        local missing = false
        for _, need in ipairs(items) do
            if bagQty(need.item) < need.qty then
                missing = true
                if spent >= COLLECT_TIMEOUT then
                    error("Wolfwing: quest " .. id .. " map item " .. need.send
                        .. " did not arrive", 0)
                end
                engine.send("getMapItem", need.send)
                spent = spent + bot.wait(COLLECT_PACE)
            end
        end
        if not missing then break end
    end
end

local function completeQuest(id, map, steps, wait_rewards)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, step in ipairs(steps) do
        if step.collect then
            collectMapItems(id, map, step.collect)
        elseif step.kill then
            local ok, err = huntItem(map, step.kill)
            if not ok then
                error("Wolfwing: quest " .. id .. " hunt "
                    .. tostring(step.kill.item) .. " failed: " .. tostring(err), 0)
            end
        end
    end
    turnIn(q, wait_rewards)
end

local function killQuest(id, map, kills, wait_rewards)
    local steps = {}
    for _, kill in ipairs(kills) do steps[#steps + 1] = { kill = kill } end
    completeQuest(id, map, steps, wait_rewards)
end

local function mapQuest(id, map, collect)
    completeQuest(id, map, { { collect = collect } })
end

local function chainQuest(id)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    turnIn(q)
end

local function killOnce(map, cell, pad, monster)
    bot.travel(map, cell, pad)
    if not engine.player.map or lower(engine.player.map) ~= lower(map) then
        error("Wolfwing: could not join " .. map, 0)
    end
    local here = bot.cell()
    if here and lower(here) ~= lower(cell) then
        error("Wolfwing: could not reach " .. cell, 0)
    end
    bot.checkpoint()
    local started = engine.now()
    while not bot.monster(monster) do
        if engine.now() - started >= BOSS_TIMEOUT then
            bot.checkpoint(nil)
            error("Wolfwing: " .. monster .. " did not appear", 0)
        end
        bot.wait(250)
    end
    local remaining = BOSS_TIMEOUT - (engine.now() - started)
    local result = bot.kill(monster, { timeout = remaining })
    bot.checkpoint(nil)
    if result ~= "killed" then
        error("Wolfwing: " .. monster .. " fight ended: " .. tostring(result), 0)
    end
end

local function lilRed()
    if completedBefore(514) then return end
    bot.drop.add("Red's Big Wolf Slaying Axe")
    if bagQty("Red's Big Wolf Slaying Axe") < 1 then
        bot.drop.pickup({ "Red's Big Wolf Slaying Axe" })
        waitFor("Red's Big Wolf Slaying Axe", 1, 1500)
    end
    local q514 = accept(514)
    if not q514 then return end
    if bagQty("Red's Big Wolf Slaying Axe") < 1 then
        local q515 = accept(515)
        if not q515 then return end
        local docs = {
            { map = "greenguardeast", monster = "Spider", item = "Spider Documentation" },
            { map = "greenguardeast", monster = "Wolf", item = "Wolf Documentation" },
            { map = "greenguardwest", monster = "Slime", item = "Slime Documentation" },
            { map = "greenguardwest", monster = "Frogzard", item = "Frogzard Documentation" },
            { map = "greenguardwest", monster = "Big Bad Boar", item = "Wereboar Documentation",
                cell = "West12", pad = "Up" },
        }
        for _, need in ipairs(docs) do
            local ok, err = huntItem(need.map, {
                monster = need.monster,
                item = need.item,
                qty = 1,
                cell = need.cell,
                pad = need.pad,
            })
            if not ok then
                error("Wolfwing: quest 515 hunt " .. need.item .. " failed: " .. tostring(err), 0)
            end
        end
        turnIn(q515)
        if not waitFor("Red's Big Wolf Slaying Axe", 1) then
            error("Wolfwing: Red's Big Wolf Slaying Axe did not arrive", 0)
        end
    end
    turnIn(q514)
end

local function searchAndReport()
    if completedBefore(564) then return end
    local q = accept(564)
    if not q then return end
    killOnce("lycanwar", "Boss", "Left", "Edvard")
    bot.wait(5000)
    collectMapItems(564, "chaoscave", {
        { send = 107, item = "Chaos Gate Investigation", qty = 1 },
    })
    turnIn(q)
end

local function dracowerepyre()
    if completedBefore(567) then
        markQuest(597)
        return
    end
    local q = accept(567)
    if not q then
        markQuest(597)
        return
    end
    local ok, err = huntInCell("chaoscave", "r5", "Left", "DracoWerePyre",
        "Dracowerepyre Defeated", 1)
    if not ok then
        error("Wolfwing: quest 567 hunt failed: " .. tostring(err), 0)
    end
    turnIn(q)
    markQuest(597)
end

local function run()
    if completedBefore(597) or completedBefore(598) then
        print("Wolfwing: already complete")
        return
    end

    mapQuest(494, "darkoviagrave", {
        { send = 97, item = "Mausoleum Homage", qty = 1 },
    })
    killQuest(495, "darkoviagrave", {
        { monster = "Skeletal Fire Mage", item = "Scorched Metacarpal", qty = 8 },
    })
    killQuest(496, "darkoviagrave", {
        { monster = "Rattlebones", item = "Rattlebone Mandible", qty = 10 },
    })
    killQuest(497, "darkoviagrave", {
        { monster = "Albino Bat", item = "Caged Albino Bat", qty = 6 },
    })
    killQuest(498, "darkoviagrave", {
        { monster = "Blightfang", item = "Blightfang's Skull", qty = 1 },
    })

    if not completedBefore(514) then
        local q514 = bot.quest(514)
        q514.ensureKnown()
        local atLilRed = q514.isAccepted() or bagQty("Red's Big Wolf Slaying Axe") >= 1
        if not atLilRed then
            killQuest(308, "greenguardeast", {
                { monster = "Wolf", item = "Wolf Pelts", qty = 6 },
            })
            killQuest(309, "greenguardwest", {
                { monster = "Slime", item = "Jars of Ooze", qty = 6 },
            })
            killQuest(310, "greenguardwest", {
                { monster = "Frogzard", item = "Zard's Teeth", qty = 6 },
            })
            killQuest(311, "greenguardeast", {
                { monster = "Spider", item = "Spider Fangs", qty = 6 },
            })
        end
        lilRed()
    end

    killQuest(516, "darkoviaforest", {
        { monster = "Dire Wolf", item = "Dire Pelt", qty = 8 },
    })
    killQuest(517, "darkoviaforest", {
        { monster = "Blood Maggot", item = "Vial of Blood", qty = 3 },
        { monster = "Blood Maggot", item = "Vial of Sweat", qty = 2 },
        { monster = "Blood Maggot", item = "Vial of Tears", qty = 1 },
    })
    killQuest(518, "darkoviaforest", {
        { monster = "Lich of the Stone", item = "Necrompendium", qty = 1 },
    })
    killQuest(519, "safiria", {
        { monster = "Blood Maggot", item = "Maggot's Dentures", qty = 8 },
    })
    killQuest(520, "safiria", {
        { monster = "Albino Bat", item = "Bat Soothed", qty = 6 },
    })
    killQuest(521, "safiria", {
        { monster = "Chaos Lycan", item = "Lycan Ears", qty = 4 },
    })
    killQuest(522, "safiria", {
        { monster = "Twisted Paw", item = "Twisted Paw's Head", qty = 1 },
    }, false)
    killQuest(534, "lycan", {
        { monster = "Dire Wolf", item = "Hunks of Meat", qty = 6 },
    })
    killQuest(535, "lycan", {
        { monster = "Lycan Knight", item = "Lycan Knight Defeated", qty = 2 },
        { monster = "Lycan", item = "Lycan Defeated", qty = 5 },
    })
    killQuest(536, "lycan", {
        { monster = "Chaos Vampire Knight", item = "Chaos Vampire Defeated", qty = 10 },
    })
    killQuest(537, "lycan", {
        { monster = "Sanguine", item = "Sanguine Mask", qty = 1 },
    })
    chainQuest(552)
    searchAndReport()
    killQuest(565, "chaoscave", {
        { monster = "Werepyre", item = "Chaos Gate Key", qty = 1 },
    })
    completeQuest(566, "chaoscave", {
        { kill = { monster = "Werepyre", item = "Secret Words", qty = 1,
            cell = "r3", pad = "Left" } },
    })
    dracowerepyre()
    print("Wolfwing: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
