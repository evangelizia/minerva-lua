--- name: Ledgermayne
--- keywords: story, chaos, ledgermayne, arcangrove, 13 lords of chaos

-- Ledgermayne, the sixth Lord of Chaos, ported from Core13LoC.Ledgermayne.
-- Quests 805-847 run in order across Arcangrove and the elemental planes,
-- ending with quest 846 and the Ledgermayne fight under the shared boss rules.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function questData(id)
    local q = bot.quest(id)
    if not q.ensureKnown() then return nil end
    return q.data()
end

local function setChainValue(id)
    if not bot.isHost() then return end
    local data = questData(id)
    if not data or not data.slot or data.slot < 0 or not data.value then
        error("Ledgermayne: quest " .. id .. " has no chain slot", 0)
    end
    local ok, err = pcall(engine.call, "call", "world.setQuestValue", { data.slot, data.value })
    if not ok then
        error("Ledgermayne: quest " .. id .. " chain value did not update: " .. tostring(err), 0)
    end
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Ledgermayne: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q, wait_rewards)
    if not q then return end
    local ok, err = Shared.turnIn(q,
        { wait_rewards = wait_rewards, register_rewards = true })
    if not ok then
        error("Ledgermayne: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Ledgermayne: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function mapQuest(id, map, collect)
    completeQuest(id, map, { { collect = collect } })
end

local function multiMapQuest(id, steps)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, need in ipairs(steps) do
        local ok, err = Shared.huntItem(need.map, need)
        if not ok then
            error("Ledgermayne: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    turnIn(q)
end

local function boughQuest()
    if completedBefore(810) then return end
    local q = accept(810)
    if not q then return end
    local shop = bot.shop(1100, "embersea")
    shop:open()
    local old = engine.inventory.lookup(43280, "bag")
    if old then
        local sold, err = bot.inventory.sell(old.name, 1)
        if not sold then
            error("Ledgermayne: could not sell item 43280: " .. tostring(err), 0)
        end
    end
    local bought, err = shop:buyId(5572, 1)
    if not bought then
        error("Ledgermayne: Mana Potion did not buy: " .. tostring(err), 0)
    end
    if not Shared.waitFor(5572, 1, { timeout = 5000 }) then
        error("Ledgermayne: Mana Potion did not arrive", 0)
    end
    local collected, collectErr = Shared.collectMapItems("cloister", {
        { send = 141, item = "Revived Bough", qty = 3 },
    })
    if not collected then
        error("Ledgermayne: " .. tostring(collectErr), 0)
    end
    turnIn(q)
end

local function greatManaGolem()
    if completedBefore(846) then return end
    local q = accept(846)
    if not q then return end
    -- Skua updates the client's chain value to quest 847 before the Mana Golem
    -- hunt so the ending advances; restore quest 846's value after turn-in.
    setChainValue(847)
    local ok, err = Shared.huntItem("elemental", {
        monster = "Mana Golem",
        item = "Mana Golem Defeated",
        qty = 1,
    })
    if not ok then
        error("Ledgermayne: Mana Golem hunt failed: " .. tostring(err), 0)
    end
    turnIn(q)
    setChainValue(846)
end

local function defeatLedgermayne()
    if completedBefore(847) then return end
    local q = accept(847)
    if not q then return end
    -- Load the rules before travelling so zone events that arrive before the
    -- first attack are not skipped.
    require("rules.ledgermayne")
    bot.combat.rules("Ledgermayne", "rules.ledgermayne")
    local ok, err = Shared.huntItem("ledgermayne", {
        monster = "Ledgermayne",
        item = "Ledgermayne Defeated",
        qty = 1,
    })
    if not ok then
        error("Ledgermayne: Ledgermayne hunt failed: " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(847) then
        print("Ledgermayne: already complete")
        return
    end

    mapQuest(805, "arcangrove", {
        { send = 139, item = "Arcangrove Info", qty = 1 },
    })
    mapQuest(806, "cloister", {
        { send = 142, item = "Found Ewa", qty = 1 },
    })
    mapQuest(807, "cloister", {
        { send = 140, item = "LifeRoot", qty = 1 },
    })
    killQuest(808, "cloister", {
        { monster = "Acornent", item = "Acornent Shell", qty = 10 },
    })
    killQuest(809, "cloister", {
        { monster = "Karasu", item = "Cloister Fruit Bundle", qty = 8 },
    })
    boughQuest()
    killQuest(811, "cloister", {
        { monster = "Wendigo", item = "Defeated Wendigo", qty = 1 },
    })
    mapQuest(813, "mudluk", {
        { send = 143, item = "Found Paddylump", qty = 1 },
    })
    killQuest(814, "mudluk", {
        { monster = "Swamp Lurker", item = "Swamp Lurker Tooth", qty = 10 },
    })
    killQuest(815, "mudluk", {
        { monster = "Swamp Lurker", item = "Slimy Skin", qty = 5 },
    })
    killQuest(816, "arcangrove", {
        { monster = "Gorillaphant", item = "HUGE flea", qty = 12 },
    })
    killQuest(817, "mudluk", {
        { monster = "Swamp Frogdrake", item = "Slain Frogdrake", qty = 12 },
    })
    killQuest(818, "mudluk", {
        { monster = "Tiger Leech", item = "Rod of Defiance", qty = 1 },
    })
    mapQuest(825, "natatorium", {
        { send = 144, item = "Nisse Found", qty = 1 },
    })
    mapQuest(826, "natatorium", {
        { send = 145, item = "Chaorrupted Coral", qty = 12 },
    })
    killQuest(827, "natatorium", {
        { monster = "Anglerfish", item = "Angler Filet", qty = 20 },
    })
    killQuest(828, "natatorium", {
        { monster = "Merdraconian", item = "Rescued Merfolk", qty = 12 },
    })
    multiMapQuest(829, {
        { map = "arcangrove", monster = "Seed Spitter", item = "Brain Coral", qty = 5 },
        { map = "cloister", monster = "Acornent", item = "Staghorns", qty = 4 },
        { map = "cloister", monster = "Karasu", item = "Sea Fan", qty = 3 },
        { map = "cloister", monster = "Wendigo", item = "Sea Whip", qty = 1 },
        { map = "mudluk", monster = "Swamp Frogdrake", item = "Anemones", qty = 6 },
    })
    killQuest(830, "natatorium", {
        { monster = "Nessie", item = "Defeated Nessie", qty = 1 },
    })
    mapQuest(831, "gilead", {
        { send = 146, item = "Umbra Found", qty = 1 },
    })
    multiMapQuest(832, {
        { map = "gilead", monster = "Earth Elemental", item = "Dregs Essence", qty = 5 },
        { map = "arcangrove", monster = "Seed Spitter", item = "Spitter Spirit", qty = 4 },
    })
    multiMapQuest(833, {
        { map = "gilead", monster = "Water Elemental", item = "Aqueous Essence", qty = 5 },
        { map = "natatorium", monster = "Merdraconian", item = "MerCore", qty = 6 },
    })
    multiMapQuest(834, {
        { map = "gilead", monster = "Wind Elemental", item = "Welkin Essence", qty = 5 },
        { map = "cloister", monster = "Karasu", item = "Karasu Soul", qty = 5 },
    })
    multiMapQuest(835, {
        { map = "gilead", monster = "Fire Elemental", item = "Pyre Essence", qty = 5 },
        { map = "mudluk", monster = "Swamp Frogdrake", item = "Fire Salamander", qty = 5 },
    })
    killQuest(836, "gilead", {
        { monster = "Mana Elemental", item = "Defeated Mana Elemental", qty = 1 },
    })
    mapQuest(838, "mafic", {
        { send = 147, item = "Felsic Found", qty = 1 },
    })
    killQuest(839, "mafic", {
        { monster = "Volcanic Maggot", item = "Volcanic Maggot Slain", qty = 8 },
    })
    killQuest(840, "mafic", {
        { monster = "Scoria Serpent", item = "Captured Alpha Serpent", qty = 5 },
    })
    killQuest(841, "mafic", {
        { monster = "Living Fire", item = "Extinguished Living Fire", qty = 10 },
    })
    killQuest(842, "mafic", {
        { monster = "Mafic Dragon", item = "Mafic Dragon Defeated!", qty = 1 },
    })
    killQuest(843, "elemental", {
        { monster = "Mana Imp", item = "Captured Mana Imps", qty = 8 },
    })
    killQuest(844, "elemental", {
        { monster = "Mana Falcon", item = "Astral Feather", qty = 5 },
    })
    multiMapQuest(845, {
        { map = "mafic", monster = "Mafic Dragon", item = "Astral Orb of Mafic", qty = 1 },
        { map = "cloister", monster = "Wendigo", item = "Astral Orb of the Cloister", qty = 1 },
        { map = "mudluk", monster = "Tiger Leech", item = "Astral Orb of Mudluk", qty = 1 },
        { map = "natatorium", monster = "Nessie", item = "Astral Orb of Natatorium", qty = 1 },
        { map = "gilead", monster = "Mana Elemental", item = "Astral Orb of Gilead", qty = 1 },
    })
    greatManaGolem()
    defeatLedgermayne()
    print("Ledgermayne: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
