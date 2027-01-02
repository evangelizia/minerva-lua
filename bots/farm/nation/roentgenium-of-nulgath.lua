--- name: Roentgenium of Nulgath
--- keywords: roentgenium of nulgath, roentgenium, roent, nation, nulgath, void highlord, vhl, void highlord's challenge, tercessuinotlim, elders blood
--- input[Quantity]: number, 25
--- select[Essence source]: Dark Makai, Supplies
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90

-- Roentgenium of Nulgath from Void HighLord's Challenge (5660), ported
-- from CoreVHL.VHLChallenge in refs/skua-scripts. Each turn-in takes
-- 20 Gem of Nulgath, 100 Tainted Gem, 1 Elders' Blood, 20 Emblem of
-- Nulgath, 1 Nulgath Shaped Chocolate, 300 Nulgath's Approval, 1 Black
-- Knight Orb, 300 Archfiend's Favor, 1 Unidentified 13, 50 Essence of
-- Nulgath and 1 Aelita's Emerald, and needs Voucher of Nulgath (non-mem)
-- and a Hadean Onyx of Nulgath to accept. The Roentgenium is the reward
-- choice; the other choices (Void Highlord Armor, Helm of the Highlord,
-- Highlord's Void Wrap) are never picked.
--
-- Elders' Blood is the gate: daily 802 (Experiment 107, in
-- bots/dailies/elders-blood) pays 1 per day, so a run with no stock
-- stops after that turn-in instead of failing. M.farm then answers
-- false with a third value of true, and M.main reports the partial
-- progress as a normal stopping point. Skua's
-- Sparrow's Blood method (extra Elders' Blood through Assisting Crag
-- and Bamboozle, which exports no farm to call) and its FarmExtra
-- stockpile for tomorrow are not ported.
--
-- M.farm(quantity, opts) farms up to quantity in the bag (the 25 stack);
-- opts.boss is a Relic of Chaos boss name for the Supplies spins, with
-- the same values as the select above.
--
-- M.prefarmMaterials(quantity, opts) stockpiles the bulk turn-in
-- materials for that many turn-ins up front, bounded by stack caps,
-- so a caller gated on the Roentgeniums (the finale storyline, on
-- Elders' Blood) spends from the stockpile instead of refarming one
-- turn-in's worth every day.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local NWNO = require("bots.farm.nation.new-worlds-new-opportunities")
local Relic = require("bots.farm.materials.relic-of-chaos")
local Supplies = require("bots.farm.nation.supplies")
local Tercessuinotlim = require("bots.story.nation.tercessuinotlim")
local Uni13 = require("bots.farm.nation.unidentified-13")
local EldersBlood = require("bots.dailies.elders-blood")

local ROENTGENIUM = "Roentgenium of Nulgath"
local ROENTGENIUM_MAX = 25
local QUEST = 5660
local LEVEL = 80

local GEM = "Gem of Nulgath"
local TAINTED_GEM = "Tainted Gem"
local ELDERS_BLOOD = "Elders' Blood"
local EMBLEM = "Emblem of Nulgath"
local CHOCOLATE = "Nulgath Shaped Chocolate"
local CHOCOLATE_ID = 38316
local CHOCOLATE_SHOP = 44
local APPROVAL = "Nulgath's Approval"
local FAVOR = "Archfiend's Favor"
local BLACK_KNIGHT_ORB = "Black Knight Orb"
local ESSENCE = "Essence of Nulgath"
local EMERALD = "Aelita's Emerald"
local VOUCHER_NONMEM = "Voucher of Nulgath (non-mem)"
local HADEAN = "Hadean Onyx of Nulgath"

local EMBLEM_QUEST = 4748
local ORB_QUEST = 318

-- One turn-in's worth at a time, like Skua's loop: farming mats for
-- every remaining turn-in up front would delay the first turn-in, and
-- Essence (a quick Makai hunt) goes first within the turn-in.
local PER_TURNIN = {
    { item = ESSENCE, qty = 50 },
    { item = GEM, qty = 20 },
    { item = TAINTED_GEM, qty = 100 },
    { item = EMBLEM, qty = 20 },
    -- Approval and Favor (300 each) are farmed together below.
}

local MEDALS = {
    "Nation Round 1 Medal",
    "Nation Round 2 Medal",
    "Nation Round 3 Medal",
    "Nation Round 4 Medal",
}

local MEDAL_QUESTS = {
    { id = 4744, hunts = {
        { item = "Legion Rookie Defeated", qty = 5, monster = "Legion AirStrike" },
        { item = "Shadowscythe Rookie Defeated", qty = 5, monster = "Shadowrise Guard" },
    } },
    { id = 4745, hunts = {
        { item = "Legion Veteran Defeated", qty = 7, monster = "Legion Fenrir" },
        { item = "Shadowscythe Veteran Defeated", qty = 7, monster = "Doombringer" },
    } },
    { id = 4746, hunts = {
        { item = "Legion Elite Defeated", qty = 10, monster = "Legion Cannon" },
        { item = "Shadowscythe Elite Defeated", qty = 10, monster = "Draconic Doomknight" },
    } },
    { id = 4747, hunts = {
        { item = "Grimlord Vanquished", qty = 1, monster = "Grimlord Boss" },
    } },
}

local ORB_STEPS = {
    { map = "well", monster = "Gell Oh No", item = "Black Knight Leg Piece" },
    { map = "greendragon", monster = "Greenguard Dragon",
        item = "Black Knight Chest Piece" },
    { map = "deathgazer", monster = "Deathgazer",
        item = "Black Knight Shoulder Piece" },
    { map = "trunk", monster = "GreenGuard Basilisk",
        item = "Black Knight Arm Piece" },
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function acceptQuest(id)
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if q.isAccepted() then return q end
    local accepted, err = q.accept()
    if not accepted then
        return nil, "quest " .. id .. " did not accept: " .. tostring(err)
    end
    return q
end

local function huntTo(map, monster, item, qty, cell, pad, opts)
    if Shared.ensureBag(item, qty) then return true end
    local ok, err
    if cell then
        ok, err = Shared.huntInCell(map, cell, pad or "Left", monster, item,
            qty, opts)
    else
        ok, err = Shared.huntMonster(map, monster, item, qty, opts)
    end
    if not ok then
        return false, item .. " hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(item) < qty then
        return false, item .. " did not reach " .. qty
    end
    return true
end

local function turnInFor(q, choice, item, gain, cap)
    local before = bot.inventory.count(item)
    local turned, err = Shared.turnIn(q, {
        choice = choice,
        register_rewards = true,
        wait_rewards = false,
    })
    if not turned then
        return false, "quest " .. q.id .. " turn-in failed: " .. tostring(err)
    end
    -- The reward may have landed on the floor; claim it now rather than
    -- letting the wait below race the next pickup sweep.
    bot.drop.pickup({ item })
    local expected = before + gain
    if cap and expected > cap then expected = cap end
    if not Shared.waitFor(item, expected, { timeout = 10000 }) then
        return false, item .. " did not arrive after quest " .. q.id
    end
    return true
end

-- Gem and Tainted Gem, in ArchFiend's order: Swindle's Return pays the
-- chosen reward in bulk, then the New Worlds pet quest, then spinning
-- Supplies. Both are rewards of all three.
local function ensureMaterial(item, qty, boss)
    if Shared.ensureBag(item, qty) then return true end
    print("Roentgenium of Nulgath: farming " .. qty .. " " .. item
        .. " (holding " .. bot.inventory.count(item) .. ")")
    local ok, err = Supplies.spinReturnFor(item, qty, boss)
    if ok then return true end
    print("Roentgenium of Nulgath: Swindle's Return could not farm "
        .. item .. ": " .. tostring(err))
    if NWNO.petQuest() then
        ok, err = NWNO.farm(item, qty)
        if ok then return true end
        print("Roentgenium of Nulgath: New Worlds could not farm "
            .. item .. ": " .. tostring(err))
    end
    ok, err = Supplies.spinFor(item, qty, boss)
    if ok then return true end
    return false, "could not farm " .. qty .. " " .. item
        .. ": " .. tostring(err)
end

local function ensureEssence(qty, boss, essenceSource)
    if Shared.ensureBag(ESSENCE, qty) then return true end
    local function huntMakais()
        print("Roentgenium of Nulgath: hunting " .. qty .. " " .. ESSENCE
            .. " from Dark Makai (holding "
            .. bot.inventory.count(ESSENCE) .. ")")
        return huntTo("tercessuinotlim", "Dark Makai", ESSENCE, qty,
            "m2", "Left", { timeout = false })
    end
    local function spinSupplies()
        print("Roentgenium of Nulgath: spinning Supplies for " .. qty
            .. " " .. ESSENCE .. " (holding "
            .. bot.inventory.count(ESSENCE) .. ")")
        return Supplies.spinFor(ESSENCE, qty, boss)
    end
    -- Dark Makai first is the default (defeating Makais in
    -- Tercessuinotlim); Supplies spins first when chosen. Either way
    -- the other method backs up a failed first try.
    local methods = essenceSource == "Supplies"
        and { { spinSupplies, "Supplies spin" },
            { huntMakais, "Dark Makai hunt" } }
        or { { huntMakais, "Dark Makai hunt" },
            { spinSupplies, "Supplies spin" } }
    local ok, err
    for _, method in ipairs(methods) do
        ok, err = method[1]()
        if ok then return Shared.ensureBag(ESSENCE, qty) end
        print("Roentgenium of Nulgath: " .. method[2]
            .. " could not farm " .. ESSENCE .. ": " .. tostring(err))
    end
    return false, err
end

local function ensureApprovalAndFavor(qty)
    Shared.ensureBag(APPROVAL, qty)
    Shared.ensureBag(FAVOR, qty)
    if bot.inventory.count(APPROVAL) >= qty
        and bot.inventory.count(FAVOR) >= qty then
        return true
    end
    bot.drop.add({ APPROVAL, FAVOR })
    print("Roentgenium of Nulgath: hunting " .. qty .. " " .. APPROVAL
        .. " and " .. FAVOR)
    local ok, err
    if bot.inventory.count(APPROVAL) < qty then
        ok, err = Shared.huntInCell("evilwarnul", "r9", "Left", nil,
            APPROVAL, qty)
        if not ok then
            return false, "Nulgath's Approval hunt failed: " .. tostring(err)
        end
    end
    if bot.inventory.count(FAVOR) < qty then
        ok, err = Shared.huntInCell("evilwarnul", "r9", "Left", nil,
            FAVOR, qty)
        if not ok then
            return false, "Archfiend's Favor hunt failed: " .. tostring(err)
        end
    end
    if bot.inventory.count(APPROVAL) < qty
        or bot.inventory.count(FAVOR) < qty then
        return false, APPROVAL .. " or " .. FAVOR .. " did not reach " .. qty
    end
    return true
end

local function buyById(shopId, map, itemId, item, qty)
    if bot.inventory.count(item) >= qty then return true end
    local before = bot.inventory.count(item)
    local called, bought, err = pcall(function()
        return bot.shop(shopId, map):buyId(itemId, qty)
    end)
    if not called then
        return false, "shop " .. shopId .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    if not Shared.waitFor(item, before + qty, { timeout = 10000 }) then
        return false, item .. " did not arrive after buying it"
    end
    return true
end

local function ensureChocolate()
    if Shared.ensureBag(CHOCOLATE, 1) then return true end
    local ok, err = buyById(CHOCOLATE_SHOP, "citadel", CHOCOLATE_ID,
        CHOCOLATE, 1)
    if not ok then return false, "could not buy " .. CHOCOLATE
        .. ": " .. tostring(err) end
    return true
end

local function ensureEmerald()
    if Shared.ensureBag(EMERALD, 1) then return true end
    local ok, err = Shared.buyIfMissing(16, "yulgar", EMERALD)
    if not ok then return false, "could not buy " .. EMERALD
        .. ": " .. tostring(err) end
    return true
end

local function ensureBlackKnightOrb()
    if Shared.ensureBag(BLACK_KNIGHT_ORB, 1) then return true end
    print("Roentgenium of Nulgath: farming " .. BLACK_KNIGHT_ORB)
    local q, err = acceptQuest(ORB_QUEST)
    if not q then return false, err end
    for _, step in ipairs(ORB_STEPS) do
        local ok, huntErr = huntTo(step.map, step.monster, step.item, 1)
        if not ok then return false, huntErr end
    end
    return turnInFor(q, nil, BLACK_KNIGHT_ORB, 1, nil)
end

local function ensureVoucher(boss)
    if Shared.ensureBag(VOUCHER_NONMEM, 1) then return true end
    print("Roentgenium of Nulgath: farming " .. VOUCHER_NONMEM)
    local ok, err
    if NWNO.petQuest() then
        ok, err = NWNO.farm(VOUCHER_NONMEM, 1)
        if ok then return true end
        print("Roentgenium of Nulgath: New Worlds could not farm "
            .. VOUCHER_NONMEM .. ": " .. tostring(err))
    end
    ok, err = Supplies.spinFor(VOUCHER_NONMEM, 1, boss)
    if not ok then return false, err end
    return Shared.ensureBag(VOUCHER_NONMEM, 1)
end

local function ensureHadean()
    if Shared.ensureBag(HADEAN, 1) then return true end
    print("Roentgenium of Nulgath: hunting " .. HADEAN)
    return huntTo("tercessuinotlim", "Shadow of Nulgath", HADEAN, 1,
        "m4", "Right")
end

-- Shadowblast hunts go through the engine hunt with a checkpoint, the
-- way Assisting Crag and Bamboozle hunts its medal and Fiend Seal items.
local function huntShadowblast(monster, item, qty)
    if Shared.ensureBag(item, qty) then return true end
    local ok, err = Shared.huntWithCheckpoint({
        map = "shadowblast",
        monster = monster,
        item = item,
        qty = qty,
    }, { timeout = false })
    if not ok then
        return false, item .. " hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(item) < qty then
        return false, item .. " did not reach " .. qty
    end
    return true
end

local function runMedalQuest(step)
    local q, err = acceptQuest(step.id)
    if not q then return false, err end
    for _, hunt in ipairs(step.hunts) do
        local ok, huntErr = huntShadowblast(hunt.monster, hunt.item,
            hunt.qty)
        if not ok then
            return false, "quest " .. step.id .. " " .. hunt.item
                .. " hunt failed: " .. tostring(huntErr)
        end
    end
    -- Medal rewards land on the floor (the Round 1 Medal popup in
    -- shadowblast), so register them for pickup or the wait in
    -- ensureNationRound4 never sees the medal in the bag.
    return Shared.turnIn(q, { register_rewards = true })
end

-- Emblem of Nulgath (4748) needs the Nation Round 4 Medal chain first,
-- the way Assisting Crag and Bamboozle's Fiend Seal farm does.
local function ensureNationRound4()
    if bot.inventory.owns(MEDALS[4]) then return true end
    for index, medal in ipairs(MEDALS) do
        if Shared.ensureBag(medal, 1) then
            -- already held
        else
            if index > 1 and not Shared.ensureBag(MEDALS[index - 1], 1) then
                return false, "missing " .. MEDALS[index - 1]
                    .. " for quest " .. MEDAL_QUESTS[index].id
            end
            print("Roentgenium of Nulgath: acquiring " .. medal)
            local ok, err = runMedalQuest(MEDAL_QUESTS[index])
            if not ok then return false, err end
            bot.drop.pickup({ medal })
            Shared.waitFor(medal, 1, { timeout = 5000 })
            if not Shared.ensureBag(medal, 1) then
                return false, medal .. " did not arrive"
            end
        end
    end
    return true
end

local function ensureEmblem(qty)
    if Shared.ensureBag(EMBLEM, qty) then return true end
    local ready, readyErr = ensureNationRound4()
    if not ready then return false, readyErr end
    print("Roentgenium of Nulgath: farming " .. qty .. " " .. EMBLEM
        .. " (holding " .. bot.inventory.count(EMBLEM) .. ")")
    while bot.inventory.count(EMBLEM) < qty do
        local q, err = acceptQuest(EMBLEM_QUEST)
        if not q then
            return false, "quest " .. EMBLEM_QUEST .. " did not accept"
                .. " (Nation Round 4 Medal required): " .. tostring(err)
        end
        local ok, huntErr = huntShadowblast("Legion Fenrir",
            "Fiend Seal", 25)
        if not ok then return false, huntErr end
        ok, huntErr = huntShadowblast("Shadowrise Guard",
            "Gem of Domination", 1)
        if not ok then return false, huntErr end
        ok, err = turnInFor(q, nil, EMBLEM, 1, 500)
        if not ok then return false, err end
        print("Roentgenium of Nulgath: " .. EMBLEM .. " "
            .. bot.inventory.count(EMBLEM) .. "/" .. qty)
        bot.wait(250)
    end
    return true
end

-- Stack caps from the wiki: Essence 100 (so beyond two turn-ins'
-- worth the farm hunts it per turn-in anyway), Gem and Tainted Gem
-- 1000, Emblem 500, Approval and Favor 5000.
local ESSENCE_CAP = 100
local GEM_CAP = 1000
local TAINTED_GEM_CAP = 1000
local EMBLEM_CAP = 500
local APPROVAL_FAVOR_CAP = 5000

-- Stockpiles the bulk turn-in materials for `quantity` turn-ins.
-- Each ensure checks the bag first, so rerunning tops the depleted
-- ones back up instead of refarming everything. Answers true, or
-- false and why.
function M.prefarmMaterials(quantity, opts)
    opts = opts or {}
    local boss = opts.boss or "Escherion"
    if not Relic.bosses[boss] then
        return false, "unknown Relic of Chaos boss: " .. tostring(boss)
    end
    quantity = math.floor(tonumber(quantity) or 1)
    if quantity < 1 then quantity = 1 end
    local essenceSource = opts.essenceSource or "Dark Makai"

    local function capped(qty, cap)
        return math.min(qty, cap)
    end

    local ok, err = Supplies.ensureMaterial(GEM,
        capped(PER_TURNIN[2].qty * quantity, GEM_CAP), boss)
    if not ok then return false, err end
    ok, err = Supplies.ensureMaterial(TAINTED_GEM,
        capped(PER_TURNIN[3].qty * quantity, TAINTED_GEM_CAP), boss)
    if not ok then return false, err end
    ok, err = ensureEmblem(capped(PER_TURNIN[4].qty * quantity, EMBLEM_CAP))
    if not ok then return false, err end
    ok, err = ensureEssence(capped(PER_TURNIN[1].qty * quantity, ESSENCE_CAP),
        boss, essenceSource)
    if not ok then return false, err end
    ok, err = ensureApprovalAndFavor(capped(300 * quantity,
        APPROVAL_FAVOR_CAP))
    if not ok then return false, err end
    return true
end

local function ensureBulkMaterials(boss, essenceSource)
    for _, need in ipairs(PER_TURNIN) do
        local ok, err
        if need.item == GEM or need.item == TAINTED_GEM then
            ok, err = ensureMaterial(need.item, need.qty, boss)
        elseif need.item == EMBLEM then
            ok, err = ensureEmblem(need.qty)
        else
            ok, err = ensureEssence(need.qty, boss, essenceSource)
        end
        if not ok then return false, err end
    end
    return ensureApprovalAndFavor(300)
end

local function ensureSingleMaterials(boss)
    local ok, err = Uni13.farmUni13(1, { boss = boss })
    if not ok then return false, "Unidentified 13 farm failed: "
        .. tostring(err) end
    ok, err = ensureBlackKnightOrb()
    if not ok then return false, err end
    ok, err = ensureChocolate()
    if not ok then return false, err end
    ok, err = ensureEmerald()
    if not ok then return false, err end
    ok, err = ensureVoucher(boss)
    if not ok then return false, err end
    return ensureHadean()
end

-- Farms Roentgeniums up to quantity in the bag (clamped to the 25 stack).
-- opts.boss is a Relic of Chaos boss name, used when spinning Supplies.
-- opts.essenceSource is "Dark Makai" (defeat Makais in Tercessuinotlim,
-- the default) or "Supplies" (spin the wheel first); either way the
-- other method backs up a failed first try.
-- When Elders' Blood runs out, answers false, a reason, and true; the
-- turn-ins already banked stay banked for tomorrow's run.
function M.farm(quantity, opts)
    opts = opts or {}
    quantity = math.floor(tonumber(quantity) or ROENTGENIUM_MAX)
    if quantity < 1 then quantity = 1 end
    if quantity > ROENTGENIUM_MAX then quantity = ROENTGENIUM_MAX end
    local boss = opts.boss or "Escherion"
    if not Relic.bosses[boss] then
        return false, "unknown Relic of Chaos boss: " .. tostring(boss)
    end
    local essenceSource = opts.essenceSource or "Dark Makai"
    if essenceSource ~= "Dark Makai" and essenceSource ~= "Supplies" then
        return false, "unknown Essence source: " .. tostring(essenceSource)
    end

    Shared.ensureBag(ROENTGENIUM, quantity)
    if bot.inventory.count(ROENTGENIUM) >= quantity then return true end

    if not Leveling.farm(LEVEL) then
        return false, "level " .. LEVEL .. " not reached for quest "
            .. QUEST
    end
    if not Tercessuinotlim.ensureUnlocked() then
        return false, "Tercessuinotlim not unlocked"
    end

    print("Roentgenium of Nulgath: " .. bot.inventory.count(ROENTGENIUM)
        .. "/" .. quantity .. " (" .. essenceSource .. " essence)")
    while bot.inventory.count(ROENTGENIUM) < quantity do
        local bloodOk, bloodErr, capped = EldersBlood.ensure()
        if not bloodOk then
            return false, "out of " .. ELDERS_BLOOD .. " at "
                .. bot.inventory.count(ROENTGENIUM) .. "/" .. quantity
                .. " (" .. tostring(bloodErr) .. ")", capped
        end

        local ok, err = ensureSingleMaterials(boss)
        if not ok then return false, err end
        ok, err = ensureBulkMaterials(boss, essenceSource)
        if not ok then return false, err end

        local q, acceptErr = acceptQuest(QUEST)
        if not q then return false, acceptErr end
        ok, err = turnInFor(q, ROENTGENIUM, ROENTGENIUM, 1, ROENTGENIUM_MAX)
        if not ok then return false, err end
        print("Roentgenium of Nulgath: "
            .. bot.inventory.count(ROENTGENIUM) .. "/" .. quantity)
        bot.wait(250)
    end
    return true
end

M.farmRoentgenium = M.farm

function M.main()
    local quantity = math.floor(tonumber(input("Quantity", "25")) or 25)
    if quantity < 1 then quantity = 1 end
    if quantity > ROENTGENIUM_MAX then quantity = ROENTGENIUM_MAX end

    Shared.ensureBag(ROENTGENIUM, quantity)
    local have = bot.inventory.count(ROENTGENIUM)
    if have >= quantity then
        print("Roentgenium of Nulgath: already have " .. have
            .. "/" .. quantity)
        return true
    end
    print("Roentgenium of Nulgath: " .. have .. "/" .. quantity)

    local ok, err, capped = M.farm(quantity, {
        boss = input("Relic of Chaos boss", "Escherion"),
        essenceSource = input("Essence source", "Dark Makai"),
    })
    if not ok then
        print("Roentgenium of Nulgath: " .. tostring(err))
        return capped == true
    end
    print("Roentgenium of Nulgath: done "
        .. bot.inventory.count(ROENTGENIUM) .. "/" .. quantity)
    return true
end

if IS_MAIN then
    M.main()
end

return M
