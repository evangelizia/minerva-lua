--- name: ArchMage Class
--- keywords: archmage, arch mage, class, book of magus, book of fire, book of ice, book of aether, book of arcana, lumina elementi, providence, unbound tome, archmage ink, scroll
--- select[Rank up to 10]: Yes, No
--- select[Lumina Elementi (Providence)]: No, Yes
--- select[Get Cosmetics]: No, Yes
--- select[Party mode]: No, Yes

-- ArchMage class unlock, ported from
-- Other/Classes/ArchMage/CoreArchMage.cs (GetAM) in
-- refs/skua-scripts: complete the Shadows of War saga (stopping
-- at the manual dodge-class quest 9126, as Skua does), run The
-- Reshaper, farm SpellCrafting/Embersea/Chaos/Good/Evil/
-- EtherStorm/Loremaster reputation and level 100, then work
-- the five book quests (8913-8917) and turn in Archmage's
-- Ascension (8918) for the class. The optional Lumina Elementi
-- (8919) pays the 51% Providence weapon on top.
-- Cross-checked against the wiki, QuestData in refs, and live
-- reward kinds (the books and both finale quests grant their
-- rewards as itemsS; quest 2163 auras are the itemsR rolls
-- lib.shared cycleQuest retries).
--
-- Materials chain (quests 8909-8912, each first craft unlocks
-- the next): Mystic Scribing Kit, Prismatic Ether, Arcane
-- Locus, then Unbound Tome at one per book -- each tome burns
-- 30 Dragon Runestones (~3M gold in 100k vouchers) plus two
-- seals, so the tome count is the gold sink of this farm.
-- Scrolls (50 per book) come from the spellcrafting scroll
-- quests with ink bought the ArchPaladin way (shops 549/622).
--
-- Boss items: Vital Exanima, Everlight Flame, The Mortal Coil
-- and Void Essentia (direct Flibbitiestgibbet drop, as the
-- Necrotic Sword port hunts it) are solo hunts. Divine Will,
-- Insatiable Hunger, Undying Resolve and Elemental Binding
-- are party-gated as in Skua's army mode: held copies pass,
-- Party mode hunts
-- them, otherwise the run stops with Skua's message.
-- Calamitous Ruin is gated the same way with no hunt: the
-- Dark Carnax solo farm (untargeted attacks, zone movement)
-- is not ported, so bring that item owned.
--
-- Not ported, matching the other class ports: Skua's
-- EquipClass(Solo/Farm/Dodge) swaps and GearStore enhancement
-- handling (fights use the equipped class, so bring a
-- solo-capable class -- a dodge-capable one for Nulgath), its
-- army synchronization, and the Dark Carnax farm above.
--
-- M.getArchMage(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after the
-- turn-in, and also ranks an already-owned copy. opts.lumina
-- (default false) also does quest 8919 for Providence; an
-- already-owned class skips the unlock prerequisites and only
-- levels to 100 for that quest. opts.cosmetics (default false)
-- redoes book/finale quests
-- until every cosmetic reward is owned (banked after each).
-- opts.party (default false) hunts the party-gated boss items
-- instead of stopping for them. Party helpers in follow role
-- mirror the host's target on their own (bot.partyAttack), so
-- Party mode is Minerva's army: bring headless accounts in
-- follow role and they join the hunt automatically.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")
local RankUp = require("bots.farm.rank-up-class")
local Leveling = require("bots.farm.leveling")
local SoWStory = require("bots.story.shadows-of-war.00-shadows-of-war")
local Reshaper = require("bots.story.queen-of-monsters.07-the-reshaper")
local SpellcraftingRep = require("bots.rep.spellcrafting")
local EmberseaRep = require("bots.rep.embersea")
local ChaosRep = require("bots.rep.chaos")
local GoodRep = require("bots.rep.good")
local EvilRep = require("bots.rep.evil")
local EtherStormRep = require("bots.rep.etherstorm")
local LoremasterRep = require("bots.rep.loremaster")
local Blinding = require("bots.items.boosted.blinding-light-of-destiny")
local StreamwarMerge = require("bots.farm.merges.streamwar")
local Alchemy = require("lib.alchemy")
local Voucher = require("lib.gold-voucher")

local LABEL = "ArchMage"
local CLASS = "ArchMage"
local CLASS_ITEM = 73287
local PROVIDENCE = "Providence"
local PROVIDENCE_ITEM = 73301
local BINDING = "Elemental Binding"
local ASCEND_QUEST = 8918
local LUMINA_QUEST = 8919
local MANUAL_QUEST = 9126
local MAX_LEVEL = 100
local REP_RANK = 10

local ARCHMAGE_INK = 13289
local ELEMENTAL_INK = 13284
local FADING_INK = 13283
local QUILL_ID = 17391

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function have(item, qty)
    return bot.inventory.count(item) >= (qty or 1)
end

local function ownedAll(item)
    return bot.inventory.owns(item)
end

local function questUnlocked(id)
    local q = bot.quest(id)
    if not q.ensureKnown() then return false end
    return q.isUnlocked()
end

local function chainDone(id)
    local q = bot.quest(id)
    if not q.ensureKnown() then return false end
    return Shared.chainCompleted(q)
end

local function huntOne(map, cell, pad, monster, item, qty)
    if cell then
        return Shared.huntInCell(map, cell, pad or "Left", monster, item,
            qty or 1, { timeout = false })
    end
    return Shared.huntMonster(map, monster, item, qty or 1,
        { timeout = false })
end

local function huntSteps(steps)
    return function()
        for _, step in ipairs(steps) do
            local ok, err
            if step.run then
                ok, err = step.run()
            else
                ok, err = huntOne(step.map, step.cell, step.pad,
                    step.monster, step.item, step.qty)
            end
            if not ok then return false, err end
        end
        return true
    end
end

local function bankRewards(q, keep)
    local data = q.data()
    local rewards = data and data.reward_items and data.reward_items.itemsS
    for _, reward in ipairs(rewards or {}) do
        if reward.name ~= keep and reward.item_id
            and bot.inventory.count(reward.item_id) > 0 then
            pcall(bot.inventory.bankDeposit, reward.item_id)
        end
    end
end

local function ownsAllRewards(questId, skip)
    local q = bot.quest(questId)
    if not q.ensureKnown() then return false end
    local rewards = q.data().reward_items.itemsS or {}
    for _, reward in ipairs(rewards or {}) do
        if reward.name ~= skip and not bot.inventory.owns(reward.item_id) then
            return false
        end
    end
    return true
end

-- Ink and scrolls, the ArchPaladin pattern generalized by ink id

local function buyInkFrom(shop, map, inkId)
    local before = bot.inventory.count(inkId)
    local called, bought, err = pcall(function()
        return bot.shop(shop, map):buyId(inkId, 5)
    end)
    if not called then
        return false, "shop " .. shop .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    if not Shared.waitFor(inkId, before + 1, { timeout = 5000 }) then
        return false, "ink did not arrive after buying it from shop " .. shop
    end
    return true
end

local function buyQuill()
    if bot.inventory.count("Arcane Quill") >= 1 then return true end
    local ok, err = Voucher.buy("100k", 1)
    if not ok then return false, err end
    local before = bot.inventory.count(QUILL_ID)
    local called, bought, buyErr = pcall(function()
        return bot.shop(693, "spellcraft"):buyId(QUILL_ID, 1)
    end)
    if not called then return false, "shop 693 failed: " .. tostring(bought) end
    if not bought then return false, tostring(buyErr) end
    if not Shared.waitFor(QUILL_ID, before + 1, { timeout = 5000 }) then
        return false, "Arcane Quill did not arrive after buying it"
    end
    return true
end

local function ensureInk(inkId)
    Shared.withdrawBank(inkId)
    if bot.inventory.count(inkId) >= 1 then return true end
    if not SpellcraftingRep.main(8) then
        return false, "SpellCrafting reputation did not reach rank 8"
    end
    local inkErr
    if inkId == ARCHMAGE_INK then
        Shared.withdrawBank("Mystic Shards")
        if bot.inventory.count("Mystic Shards") >= 2 then
            local ok, err = buyInkFrom(549, "spellcraft", inkId)
            if ok then return true end
            inkErr = err
            print(LABEL .. ": Archmage Ink shard-merge failed: "
                .. tostring(err))
        end
    end
    local ok, err = buyQuill()
    if ok then ok, err = buyInkFrom(622, "spellcraft", inkId) end
    if ok then return true end
    inkErr = err or inkErr
    if inkId == ARCHMAGE_INK then
        local hunted, huntErr = Shared.huntMonster("underworld",
            "Skull Warrior", "Mystic Shards", 2, { timeout = false })
        if not hunted then return false, huntErr end
        ok, err = buyInkFrom(549, "dragonrune", inkId)
        if ok then return true end
        inkErr = err or inkErr
    end
    return false, inkErr or "could not buy ink"
end

local function buyScroll(questId, scrollName, inkId, quant)
    quant = quant or 50
    if have(scrollName, quant) then return true end
    bot.drop.add(scrollName)
    return Shared.cycleQuest(questId, scrollName, quant, nil, function()
        return ensureInk(inkId)
    end)
end

-- Materials chain (quests 8909-8912)

local function coresHarvest()
    return huntSteps({
        { map = "gilead", monster = "Water Elemental", item = "Water Core" },
        { map = "gilead", monster = "Fire Elemental", item = "Fire Core" },
        { map = "gilead", monster = "Wind Elemental", item = "Air Core" },
        { map = "gilead", monster = "Earth Elemental", item = "Earth Core" },
        { map = "gilead", monster = "Mana Elemental", item = "Mana Core" },
    })()
end

local function mysticScribingKit(quant)
    quant = quant or 1
    Shared.withdrawBank("Mystic Scribing Kit")
    if have("Mystic Scribing Kit", quant) then return true end
    return Shared.cycleQuest(8909, "Mystic Scribing Kit", quant,
        "Mystic Scribing Kit", function()
            if not chainDone(3052) then
                local ok, err = Class.runQuest(3052, {
                    { map = "dragonrune", collect = {
                        { send = 1921, item = "Speak with Neveya", qty = 1 },
                        { send = 1922, item = "Speak with Warlic", qty = 1 },
                        { send = 1923, item = "Speak with Maedoc", qty = 1 },
                        { send = 1924, item = "Speak with Mueran", qty = 1 },
                    } },
                })
                if not ok then return false, err end
            end
            local ok, err = Shared.cycleQuest(3050, "Mystic Shards", 49,
                nil, coresHarvest)
            if not ok then return false, err end
            if not have("Mystic Quills", 49) then
                ok, err = Shared.cycleQuest(3050, "Mystic Quills", 49,
                    nil, coresHarvest)
                if not ok then return false, err end
            end
            if not Shared.ensureBag("Semiramis Feather", 1) then
                -- 6286 is repeatable and was already completed by The
                -- Reshaper prerequisite, so force the run to earn a fresh
                -- feather for 8909 instead of skipping on chain completion.
                ok, err = Class.runQuest(6286, {
                    { map = "guardiantree", cell = "r12", pad = "Left",
                        monster = "Terrane", item = "Terrane Defeated",
                        qty = 1 },
                }, { skipCompleted = false })
                if not ok then return false, err end
                if not Shared.waitFor("Semiramis Feather", 1,
                    { timeout = 10000 }) then
                    return false,
                        "Semiramis Feather did not arrive after quest 6286"
                end
            end
            return huntOne("deepchaos", nil, nil, "Kathool", "Mystic Ink", 1)
        end)
end

local function prismaticEther(quant)
    quant = quant or 1
    Shared.withdrawBank("Prismatic Ether")
    if have("Prismatic Ether", quant) then return true end
    if not questUnlocked(8910) then
        local ok, err = mysticScribingKit(1)
        if not ok then return false, err end
    end
    return Shared.cycleQuest(8910, "Prismatic Ether", quant,
        "Prismatic Ether", huntSteps({
            { map = "fiendshard", cell = "r9", pad = "Left", monster = 15,
                item = "Infernal Ether" },
            { run = function()
                -- Park at the map entry before the next map: r9's
                -- pack re-aggros on the spot, so a direct transfer
                -- out keeps getting refused while in combat.
                local arrived = bot.travel("fiendshard", "Enter", "Spawn")
                if arrived == false then
                    return false, "could not return to fiendshard entry"
                end
                return true
            end },
            { map = "celestialarenad", monster = "Aranx",
                item = "Celestial Ether" },
            { map = "eternalchaos", monster = "Eternal Drakath",
                item = "Chaotic Ether" },
            { map = "shadowattack", cell = "Boss", pad = "Left",
                monster = "Death", item = "Mortal Ether" },
            { map = "gaiazor", monster = "Gaiazor", item = "Vital Ether" },
        }))
end

local function arcaneLocus(quant)
    quant = quant or 1
    Shared.withdrawBank("Arcane Locus")
    if have("Arcane Locus", quant) then return true end
    if not questUnlocked(8911) then
        local ok, err = prismaticEther(1)
        if not ok then return false, err end
    end
    return Shared.cycleQuest(8911, "Arcane Locus", quant, "Arcane Locus",
        huntSteps({
            { map = "natatorium", monster = "Anglerfish", item = "Sea Locus" },
            { map = "skytower", cell = "r13", pad = "Bottom",
                item = "Sky Locus" },
            { map = "elemental", monster = "Mana Golem",
                item = "Prime Locus Attunement", qty = 30 },
            { map = "ectocave", monster = "Ektorax", item = "Earth Locus" },
            { map = "drakonnan", monster = "Drakonnan", item = "Fire Locus" },
        }))
end

local function unboundTome(quant)
    quant = quant or 1
    Shared.withdrawBank("Unbound Tome")
    if have("Unbound Tome", quant) then return true end
    if not questUnlocked(8912) then
        local ok, err = arcaneLocus(1)
        if not ok then return false, err end
    end
    local remaining = quant - bot.inventory.count("Unbound Tome")
    local ok, err = mysticScribingKit(remaining)
    if not ok then return false, err end
    ok, err = prismaticEther(remaining)
    if not ok then return false, err end
    ok, err = arcaneLocus(remaining)
    if not ok then return false, err end
    return Shared.cycleQuest(8912, "Unbound Tome", quant, "Unbound Tome",
        function()
            local runesOk, runesErr = Alchemy.ensureRunestones(30)
            if not runesOk then return false, runesErr end
            local bought, buyErr = Shared.buyAndWait(1308, "darkthronehub",
                "Exalted Paladin Seal", 1)
            if not bought then return false, buyErr end
            bought, buyErr = Shared.buyAndWait(89, "shadowfall",
                "Forsaken Doom Seal", 1)
            if not bought then return false, buyErr end
            return true
        end)
end

local function unboundThread(quant)
    quant = quant or 1
    Shared.withdrawBank("Unbound Thread")
    if have("Unbound Thread", quant) then return true end
    return Shared.cycleQuest(8869, "Unbound Thread", quant, nil,
        huntSteps({
            { map = "deadlines", monster = "Frenzied Mana",
                item = "Captured Mana", qty = 8 },
            { map = "deadlines", monster = "Shadowfall Warrior",
                item = "Armor Scrap", qty = 8 },
            { map = "deadlines", monster = "Eternal Dragon",
                item = "Eternal Dragon Scale" },
        }))
end

local function prismaticSeams(quant)
    quant = quant or 1
    Shared.withdrawBank("Prismatic Seams")
    if have("Prismatic Seams", quant) then return true end
    if StreamwarMerge.farmIngredient("Prismatic Seams", quant) then
        return true
    end
    return false, "Prismatic Seams did not reach " .. quant
end

-- Boss items

local function gatedItem(item, quant, hunt, party)
    Shared.withdrawBank(item)
    if Shared.ensureBag(item, quant) then return true end
    if party and hunt then
        if #bot.party.members() < 2 then
            print(LABEL .. ": no party members online, attempting "
                .. item .. " solo")
        end
        local ok, err = huntOne(hunt.map, hunt.cell, hunt.pad, hunt.monster,
            item, quant)
        if not ok then return false, err end
        return Shared.ensureBag(item, quant)
    end
    local where = hunt and (" from \"" .. tostring(hunt.monster)
        .. "\" in /" .. tostring(hunt.map):lower()) or ""
    return false, item .. " x" .. quant .. " not found, it can be farmed"
        .. " (with a party)" .. where
end

local function bossItemCheck(item, quant, party)
    quant = quant or 1
    if Shared.ensureBag(item, quant) then return true end
    if item == "Void Essentia" then
        print(LABEL .. ": hunting Flibbitiestgibbet for Void Essentia"
            .. " (bring a party or a strong solo class)")
        bot.drop.add(item)
        local ok, err = huntOne("voidflibbi", nil, nil, "Flibbitiestgibbet",
            item, quant)
        if not ok then return false, err end
        return Shared.ensureBag(item, quant)
    elseif item == "Vital Exanima" then
        bot.drop.add(item)
        local ok, err = huntOne("dage", "Boss", "Right", "Dage the Evil",
            item, quant)
        if not ok then return false, err end
        return Shared.ensureBag(item, quant)
    elseif item == "Everlight Flame" then
        bot.drop.add(item)
        local ok, err = huntOne("fireavatar", "r9", "Left",
            "Avatar Tyndarius", item, quant)
        if not ok then return false, err end
        return Shared.ensureBag(item, quant)
    elseif item == "The Mortal Coil" then
        bot.drop.add(item)
        local ok, err = huntOne("tercessuinotlim", "Boss2", "Right",
            "Nulgath", item, quant)
        if not ok then return false, err end
        return Shared.ensureBag(item, quant)
    elseif item == "The Divine Will" then
        return gatedItem(item, quant,
            { map = "celestialpast", monster = "Azalith" }, party)
    elseif item == "Insatiable Hunger" then
        return gatedItem(item, quant,
            { map = "voidnightbane", monster = "Nightbane" }, party)
    elseif item == "Undying Resolve" then
        if party then Shared.updateChain(8732) end
        return gatedItem(item, quant,
            { map = "theworld", monster = "Encore Darkon" }, party)
    elseif item == "Elemental Binding" then
        return gatedItem(item, quant,
            { map = "archmage", monster = "Prismata" }, party)
    elseif item == "Calamitous Ruin" then
        return gatedItem(item, quant, nil, false)
    end
    return false, "unknown boss item " .. tostring(item)
end

local function bossCheckStep(item, party)
    return function() return bossItemCheck(item, 1, party) end
end

-- Books (quests 8913-8917)

local function iceDiamond(quant)
    quant = quant or 100
    Shared.withdrawBank("Ice Diamond")
    if have("Ice Diamond", quant) then return true end
    bot.drop.add("Ice Diamond")
    return Shared.cycleQuest(7279, "Ice Diamond", quant, nil, function()
        return huntOne("kingcoal", "r1", "Left", nil, "Frozen Coal", 10)
    end)
end

local BOOKS = {
    {
        quest = 8913, book = "Book of Magus",
        scrollQuest = 2344, scrollName = "Scroll of Mystify", ink = ARCHMAGE_INK,
        hunts = {
            { map = "noxustower", monster = "Lightguard Caster",
                item = "Mortal Essence", qty = 100 },
            { map = "portalmazec", monster = "Pactagonal Knight",
                item = "Orthogonal Energy", qty = 150 },
            { map = "timeinn", monster = "Ezrajal", item = "Celestial Magia",
                qty = 50 },
        },
    },
    {
        quest = 8914, book = "Book of Fire",
        scrollQuest = 2343, scrollName = "Scroll of Fire Storm", ink = ARCHMAGE_INK,
        hunts = {
            { map = "fireavatar", monster = "Shadefire Cavalry",
                item = "ShadowFire Wisps", qty = 200 },
            { map = "fotia", monster = "Femme Cult Worshiper",
                item = "Spark of Life", qty = 200 },
            { map = "mafic", monster = "Living Fire",
                item = "Emblazoned Basalt", qty = 200 },
            { map = "underlair", cell = "r6", pad = "Left",
                monster = "Void Draconian", item = "Dense Dragon Crystal",
                qty = 200 },
        },
    },
    {
        quest = 8915, book = "Book of Ice",
        scrollQuest = 2318, scrollName = "Scroll of Frostbite", ink = ELEMENTAL_INK,
        hunts = {
            { map = "icepike", monster = "Chained Kezeroth",
                item = "Rimeblossom", qty = 100 },
            { map = "icepike", monster = "Karok The Fallen",
                item = "Starlit Frost", qty = 100 },
            { map = "icedungeon", monster = "Shade of Kyanos",
                item = "Temporal Floe", qty = 100 },
        },
    },
    {
        quest = 8916, book = "Book of Aether",
        scrollQuest = 2312, scrollName = "Scroll of Eclipse", ink = FADING_INK,
        bossItems = { "Void Essentia", "Vital Exanima", "Everlight Flame" },
        hunts = {
            { map = "streamwar", monster = "Second Speaker",
                item = "A Fragment of the Beginning" },
        },
    },
    {
        quest = 8917, book = "Book of Arcana",
        scrollQuest = 2348, scrollName = "Scroll of Ethereal Curse", ink = ARCHMAGE_INK,
        bossItems = { "The Mortal Coil", "The Divine Will",
            "Insatiable Hunger", "Undying Resolve", "Calamitous Ruin" },
        hunts = {},
    },
}

local function bookDone(spec, cosmetics)
    if cosmetics then
        return ownsAllRewards(spec.quest, spec.book)
            and ownedAll(spec.book)
    end
    return ownedAll(spec.book)
end

local function getBook(spec, opts)
    if bookDone(spec, opts.cosmetics) then
        print(LABEL .. ": " .. spec.book .. " already owned")
        return true
    end
    print(LABEL .. ": farming " .. spec.book)
    local steps = {
        { run = function() return unboundTome(1) end },
    }
    if spec.quest == 8913 then
        steps[#steps + 1] = { run = function()
            return Blinding.getBlindingWeapon("Mace")
        end }
        steps[#steps + 1] = { run = function()
            return Blinding.brilliantAura(200)
        end }
        steps[#steps + 1] = { run = function()
            return prismaticSeams(250)
        end }
    end
    for _, item in ipairs(spec.bossItems or {}) do
        steps[#steps + 1] = { run = bossCheckStep(item, opts.party) }
    end
    steps[#steps + 1] = { run = function()
        return buyScroll(spec.scrollQuest, spec.scrollName, spec.ink, 50)
    end }
    if spec.quest == 8915 then
        steps[#steps + 1] = { run = function() return iceDiamond(100) end }
    end
    for _, hunt in ipairs(spec.hunts) do
        steps[#steps + 1] = hunt
    end
    local book = spec.book
    if not questUnlocked(spec.quest) then
        -- The book quests share slot 483 with the materials chain, and
        -- runQuest accepts before its steps, so a first-time run would
        -- refuse 8913 before the Unbound Tome step below could ever
        -- complete 8912 and open it. Farm the tome up front instead;
        -- the step then finds it already in the bag.
        local tomeOk, tomeErr = unboundTome(1)
        if not tomeOk then return false, tomeErr end
    end
    local ok, err = Class.runQuest(spec.quest, steps, {
        skipCompleted = false,
        register_rewards = true,
        afterTurnIn = function(q)
            bankRewards(q, book)
            if spec.quest == 8913
                and bot.inventory.count("Brilliant Aura") > 0 then
                pcall(bot.inventory.bankDeposit, "Brilliant Aura")
            end
        end,
    })
    if not ok then return false, err end
    -- The book can land on the floor instead of the bag (Skua waits
    -- for pickup here): claim it before judging arrival.
    if not ownedAll(book) then
        bot.drop.pickup({ book })
        Shared.waitFor(book, 1, { timeout = 10000 })
    end
    if not ownedAll(book) then
        return false, book .. " did not arrive after quest " .. spec.quest
    end
    return true
end

-- Lumina Elementi (quest 8919, the Providence weapon)

local function buyForgeItem(itemId, shopItemId)
    if bot.inventory.owns(itemId) then return true end
    local called, bought, err = pcall(function()
        return bot.shop(2142, "forge"):buyShopItemId(shopItemId, 1)
    end)
    if not called then return false, "shop 2142 failed: " .. tostring(bought) end
    if not bought then return false, tostring(err) end
    if not Shared.waitFor(itemId, 1, { timeout = 5000 }) then
        return false, "forge item " .. tostring(itemId) .. " did not arrive"
    end
    return true
end

local function luminaElementi(opts)
    if ownedAll(PROVIDENCE)
        and (not opts.cosmetics or ownsAllRewards(LUMINA_QUEST, PROVIDENCE)) then
        return true
    end
    if not questUnlocked(LUMINA_QUEST) then
        local ok, err = M.getArchMage({
            rankUp = false, lumina = false,
            cosmetics = opts.cosmetics, party = opts.party,
        })
        if not ok then return false, err end
    end
    while true do
        local tomes = ownedAll("Book of Arcana") and 30 or 31
        local ok, err = unboundTome(tomes)
        if not ok then return false, err end
        ok, err = getBook(BOOKS[5], opts)
        if not ok then return false, err end
        ok, err = bossItemCheck(BINDING, 2500, opts.party)
        if not ok then return false, err end
        ok, err = prismaticSeams(2000)
        if not ok then return false, err end
        ok, err = unboundThread(100)
        if not ok then return false, err end
        ok, err = buyForgeItem(70752, 42601)
        if not ok then return false, err end
        ok, err = buyForgeItem(71629, 43050)
        if not ok then return false, err end
        if not Shared.ensureBag("Book of Arcana", 1) then
            return false, "Book of Arcana is not in the bag for quest "
                .. LUMINA_QUEST
        end
        ok, err = Class.runQuest(LUMINA_QUEST, {}, {
            choice = PROVIDENCE_ITEM,
            skipCompleted = false,
            register_rewards = true,
            afterTurnIn = function(q) bankRewards(q, PROVIDENCE) end,
        })
        if not ok then return false, err end
        if not opts.cosmetics or ownsAllRewards(LUMINA_QUEST, PROVIDENCE) then
            break
        end
        print(LABEL .. ": Lumina Elementi cosmetics incomplete, "
            .. "redoing quest " .. LUMINA_QUEST)
    end
    if not ownedAll(PROVIDENCE) then
        return false, PROVIDENCE .. " did not arrive after quest "
            .. LUMINA_QUEST
    end
    return true
end

-- Prerequisites and main flow

local function runSaga(label, main)
    local called, result = pcall(main)
    if not called then
        return false, label .. " did not complete: " .. tostring(result)
    end
    if result == false then
        return false, label .. " did not complete"
    end
    return true
end

local function prerequisites()
    local ok, err = runSaga("Shadows of War", SoWStory.main)
    if not ok then return false, err end
    if not chainDone(MANUAL_QUEST) then
        return false, "quests must be completed up to " .. MANUAL_QUEST
            .. " (9123 > 9126) manually as they require a dodge class"
    end
    ok, err = runSaga("The Reshaper", Reshaper.main)
    if not ok then return false, err end
    for _, rep in ipairs({
        { mod = SpellcraftingRep, name = "SpellCrafting" },
        { mod = EmberseaRep, name = "Embersea" },
        { mod = ChaosRep, name = "Chaos" },
        { mod = GoodRep, name = "Good" },
        { mod = EvilRep, name = "Evil" },
        { mod = EtherStormRep, name = "EtherStorm" },
        { mod = LoremasterRep, name = "Loremaster" },
    }) do
        if (bot.faction(rep.name).rank or 0) < REP_RANK then
            if not rep.mod.main(REP_RANK) then
                return false, rep.name .. " reputation did not reach rank "
                    .. REP_RANK
            end
        end
    end
    if (bot.player.level or 0) < MAX_LEVEL then
        if not Leveling.main(MAX_LEVEL) then
            return false, "level " .. MAX_LEVEL .. " not reached"
        end
    end
    return true
end

local function cosmeticsOwned(opts)
    for _, spec in ipairs(BOOKS) do
        if not ownsAllRewards(spec.quest, spec.book) then return false end
    end
    if not ownsAllRewards(ASCEND_QUEST, CLASS) then return false end
    if opts.lumina
        and not ownsAllRewards(LUMINA_QUEST, PROVIDENCE) then
        return false
    end
    return true
end

function M.getArchMage(opts)
    opts = opts or {}
    opts.rankUp = opts.rankUp ~= false
    opts.lumina = opts.lumina == true
    opts.cosmetics = opts.cosmetics == true
    opts.party = opts.party == true

    local owned = ownedAll(CLASS)
    if owned
        and (not opts.lumina or ownedAll(PROVIDENCE))
        and (not opts.cosmetics or cosmeticsOwned(opts)) then
        print(LABEL .. ": already owned")
        if opts.rankUp
            and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
            return false, LABEL .. " owned but rank 10 not reached"
        end
        return true
    end

    local ok, err
    if not owned then
        ok, err = prerequisites()
        if not ok then return false, err end
    elseif opts.lumina and (bot.player.level or 0) < MAX_LEVEL then
        -- Owning ArchMage already proves the saga, Reshaper and reputation
        -- gates; only the level 100 Lumina Elementi accept gate remains.
        if not Leveling.main(MAX_LEVEL) then
            return false, "level " .. MAX_LEVEL .. " not reached"
        end
    end

    if not owned then
        print(LABEL .. ": farming the five books")
        for _, spec in ipairs(BOOKS) do
            ok, err = getBook(spec, opts)
            if not ok then return false, err end
        end
        ok, err = bossItemCheck(BINDING, 250, opts.party)
        if not ok then return false, err end
        for _, spec in ipairs(BOOKS) do
            if not Shared.ensureBag(spec.book, 1) then
                return false, spec.book .. " is not in the bag for quest "
                    .. ASCEND_QUEST
            end
        end
        ok, err = Class.runQuest(ASCEND_QUEST, {}, {
            choice = CLASS_ITEM,
            skipCompleted = false,
            register_rewards = true,
            afterTurnIn = function(q) bankRewards(q, CLASS) end,
        })
        if not ok then return false, err end
        if not ownedAll(CLASS) then
            return false, LABEL .. " did not arrive after quest "
                .. ASCEND_QUEST
        end
        print(LABEL .. ": acquired")
        if opts.rankUp
            and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
            return false, LABEL .. " acquired but rank 10 not reached"
        end
    end

    if opts.lumina then
        ok, err = luminaElementi(opts)
        if not ok then return false, err end
    end
    if owned and opts.rankUp
        and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
        return false, LABEL .. " owned but rank 10 not reached"
    end
    return true
end

M.acquire = M.getArchMage
M.luminaElementi = luminaElementi

function M.main()
    local ok, err = M.getArchMage({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
        lumina = input("Lumina Elementi (Providence)", "No") == "Yes",
        cosmetics = input("Get Cosmetics", "No") == "Yes",
        party = input("Party mode", "No") == "Yes",
    })
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        if not ownedAll(CLASS) then
            print(LABEL .. ": not acquired")
        end
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
