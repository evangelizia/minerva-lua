--- name: Roentgenium of Nulgath
--- keywords: roentgenium of nulgath, roentgenium, roent, nation, nulgath, void highlord, vhl, void highlord's challenge, tercessuinotlim, elders blood
--- input[Quantity]: number, 25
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
-- Elders' Blood is the gate: daily 802 (Experiment 107) pays 1 per day,
-- so a run with no stock stops after that turn-in instead of failing.
-- M.farm then answers false with a third value of true, and M.main
-- reports the partial progress as a normal stopping point. Skua's
-- Sparrow's Blood method (extra Elders' Blood through Assisting Crag
-- and Bamboozle, which exports no farm to call) and its FarmExtra
-- stockpile for tomorrow are not ported.
--
-- M.farm(quantity, opts) farms up to quantity in the bag (the 25 stack);
-- opts.boss is a Relic of Chaos boss name for the Supplies spins, with
-- the same values as the select above.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local NWNO = require("bots.farm.nation.new-worlds-new-opportunities")
local Relic = require("bots.farm.materials.relic-of-chaos")
local Supplies = require("bots.farm.nation.supplies")
local Tercessuinotlim = require("bots.story.nation.tercessuinotlim")
local Uni13 = require("bots.farm.nation.unidentified-13")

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

local ELDERS_QUEST = 802
local EMBLEM_QUEST = 4748
local ORB_QUEST = 318

local PER_TURNIN = {
    { item = GEM, qty = 20, max = 1000 },
    { item = TAINTED_GEM, qty = 100, max = 1000 },
    { item = EMBLEM, qty = 20, max = 500 },
    { item = ESSENCE, qty = 50, max = 100 },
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
        { item = "Draconic Doomknight", qty = 10, monster = "Draconic Doomknight" },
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

local eldersDailyRun = false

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

local function huntTo(map, monster, item, qty, cell, pad)
    if Shared.ensureBag(item, qty) then return true end
    local ok, err
    if cell then
        ok, err = Shared.huntInCell(map, cell, pad or "Left", monster, item, qty)
    else
        ok, err = Shared.huntMonster(map, monster, item, qty)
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
        wait_rewards = false,
    })
    if not turned then
        return false, "quest " .. q.id .. " turn-in failed: " .. tostring(err)
    end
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

local function ensureEssence(qty, boss)
    if Shared.ensureBag(ESSENCE, qty) then return true end
    print("Roentgenium of Nulgath: hunting " .. qty .. " " .. ESSENCE
        .. " (holding " .. bot.inventory.count(ESSENCE) .. ")")
    local ok, err = huntTo("tercessuinotlim", "Dark Makai", ESSENCE, qty,
        "m2", "Left")
    if ok then return true end
    print("Roentgenium of Nulgath: Dark Makai hunt could not farm "
        .. ESSENCE .. ": " .. tostring(err))
    ok, err = Supplies.spinFor(ESSENCE, qty, boss)
    if not ok then return false, err end
    return Shared.ensureBag(ESSENCE, qty)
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
    return Shared.turnIn(q)
end

-- Emblem of Nulgath (4748) needs the Nation Round 4 Medal chain first,
-- the way Assisting Crag and Bamboozle's Fiend Seal farm does.
local function ensureNationRound4()
    if Shared.ensureBag(MEDALS[4], 1) then return true end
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

-- 1 Elders' Blood from daily 802. Once that daily has run (this session
-- or earlier today), further turn-ins have to wait for fresh stock.
local function ensureEldersBlood()
    if Shared.ensureBag(ELDERS_BLOOD, 1) then return true end
    if eldersDailyRun then
        return false, "no " .. ELDERS_BLOOD .. " left; daily "
            .. ELDERS_QUEST .. " already ran", true
    end
    local q = bot.quest(ELDERS_QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. ELDERS_QUEST .. " did not load: "
            .. tostring(why)
    end
    if q.isCompleted() then
        eldersDailyRun = true
        return false, "no " .. ELDERS_BLOOD
            .. "; daily " .. ELDERS_QUEST .. " is already done today", true
    end
    local accepted, err = q.accept()
    if not accepted then
        local text = tostring(err):lower()
        if q.status() == "completed"
            or text:find("already completed", 1, true)
            or text:find("today", 1, true)
            or text:find("tomorrow", 1, true)
            or text:find("once a day", 1, true)
            or text:find("daily", 1, true) then
            eldersDailyRun = true
            return false, "no " .. ELDERS_BLOOD
                .. "; daily " .. ELDERS_QUEST .. " is not available now", true
        end
        return false, "daily " .. ELDERS_QUEST .. " did not accept: "
            .. tostring(err)
    end
    print("Roentgenium of Nulgath: running daily " .. ELDERS_QUEST
        .. " for " .. ELDERS_BLOOD)
    bot.drop.add({ ELDERS_BLOOD, "Slain Gorillaphant" })
    local ok, huntErr = Shared.huntInCell("arcangrove", "LeftBack", "Left",
        "Gorillaphant", "Slain Gorillaphant", 50)
    if not ok then
        return false, "daily " .. ELDERS_QUEST .. " hunt failed: "
            .. tostring(huntErr)
    end
    local turned, turnErr = Shared.turnIn(q)
    if not turned then
        return false, "daily " .. ELDERS_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    eldersDailyRun = true
    if bot.inventory.count(ELDERS_BLOOD) < 1 then
        return false, ELDERS_BLOOD .. " did not arrive after daily "
            .. ELDERS_QUEST, true
    end
    return true
end

local function ensureBulkMaterials(remaining, boss)
    for _, need in ipairs(PER_TURNIN) do
        local qty = need.qty * remaining
        if qty > need.max then qty = need.max end
        local ok, err
        if need.item == GEM or need.item == TAINTED_GEM then
            ok, err = ensureMaterial(need.item, qty, boss)
        elseif need.item == EMBLEM then
            ok, err = ensureEmblem(qty)
        else
            ok, err = ensureEssence(qty, boss)
        end
        if not ok then return false, err end
    end
    local favorQty = 300 * remaining
    if favorQty > 5000 then favorQty = 5000 end
    return ensureApprovalAndFavor(favorQty)
end

local function ensureSingleMaterials(remaining, boss)
    local ok, err = Uni13.farmUni13(math.min(remaining, 13), { boss = boss })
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
        .. "/" .. quantity)
    while bot.inventory.count(ROENTGENIUM) < quantity do
        local remaining = quantity - bot.inventory.count(ROENTGENIUM)

        local bloodOk, bloodErr, capped = ensureEldersBlood()
        if not bloodOk then
            return false, "out of " .. ELDERS_BLOOD .. " at "
                .. bot.inventory.count(ROENTGENIUM) .. "/" .. quantity
                .. " (" .. tostring(bloodErr) .. ")", capped
        end

        local ok, err = ensureBulkMaterials(remaining, boss)
        if not ok then return false, err end
        ok, err = ensureSingleMaterials(remaining, boss)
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
