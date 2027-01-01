--- name: Sin of the Underworld
--- keywords: sin of the underworld, sin of the undying, ultra dage, dage the evil insignia, legion, fatal keraunos, wrath of the legion blade, dual legion soul devourers, undead champion blade, yami no ronin katana, corrupted dragon slayer, 10147

-- Sin of the Underworld, ported from
-- Other/Various/SinoftheUnderworld(NoInsignia).cs in
-- refs/skua-scripts. Quest 10147 turns in Wrath of the Legion Blade,
-- Fatal Keraunos, Dual Legion Soul Devourers, Undead Champion Blade,
-- Legion Token x25000, Dage the Evil Insignia x30, Yami no Ronin
-- Katana and Corrupted Dragon Slayer for Sin Of the Underworld.
-- Cross-checked against the wiki (tools/aqw-wiki) and Skua's
-- QuestData.json.
--
-- The quest also requires Sin of the Undying to accept it (accept
-- requirement, from the earlier Undying Fealty quest 10146 and the
-- Atlas Falls storyline). That item is a gate here, not a farm: a
-- missing copy stops the script with a message, matching Skua's
-- script, which only calls the Atlas Falls storyline.
--
-- Dage the Evil Insignia x30 is a gate, not a farm, matching Skua:
-- they come from the weekly Ultra Dage turn-in (quest 8547, 5 per
-- week), which no Minerva bot runs. All the other requirements are
-- farmed first, then a shortfall stops the script with the held count
-- and the weeks still missing.
--
-- Reused instead of reimplemented: Legion joining
-- (bots/join-legion), the Legion Token farm
-- (bots/farm/legion/legion-token), the Dage PvP trophy farm
-- (bots/farm/legion/dage-pvp), Dage's Favor
-- (bots/farm/legion/dages-favor), SoulForge Hammer
-- (bots/items/soulforge-hammer), Soul Sand and Soul Essence
-- (bots/farm/materials), the Yami no Ronin quest 7445 helper
-- (bots/class/yami-no-ronin), leveling (bots/farm/leveling), and the
-- hunt/quest/merge helpers (lib/shared).
--
-- What each requirement comes from:
--   Undead Champion Blade    quest 821 (Legion Exercise Number 1),
--                              choice reward
--   Corrupted Dragon Slayer  quest 824 (Legion Exercise Number 4),
--                              choice reward
--   Wrath of the Legion Blade Underworld Team Merge (shop 1695 in
--                              legionpvp) for 300 Legion Combat Trophy
--   Fatal Keraunos           SoulForge (shop 577 in underworld) for
--                              Dage's Favor x1, Obsidian Rock x333,
--                              Solidified Soul x333 (quests 2742/2743)
--   Dual Legion Soul Devourers Vulcar's Merge (shop 1985 in underworld)
--                              from Legion Soul Devourer (2 Soul Sand)
--                              and Soul Essence x10
--   Yami no Ronin Katana     quest 7445 (The Edge of an Era)
--   Legion Token x25000      bots/farm/legion/legion-token
--   Dage the Evil Insignia x30 Ultra Dage weekly (quest 8547, 5 each)
--
-- M.getSinOfTheUnderworld(opts) is exported; M.acquire is an alias.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local JoinLegion = require("bots.join-legion")
local LegionToken = require("bots.farm.legion.legion-token")
local DagePvP = require("bots.farm.legion.dage-pvp")
local DagesFavor = require("bots.farm.legion.dages-favor")
local SoulForgeHammer = require("bots.items.soulforge-hammer")
local SoulSand = require("bots.farm.materials.soul-sand")
local SoulEssence = require("bots.farm.materials.soul-essence")
local YamiNoRonin = require("bots.class.yami-no-ronin")
local GoldFarm = require("bots.farm.gold-farm")

local LABEL = "Sin of the Underworld"
local ITEM = "Sin Of the Underworld"
local QUEST = 10147
local LEVEL = 95
local UNDYING = "Sin of the Undying"
local INSIGNIA = "Dage the Evil Insignia"
local INSIGNIA_QTY = 30
local INSIGNIA_PER_WEEK = 5
local TOKEN = "Legion Token"
local TOKEN_QTY = 25000
local UNDEAD_CHAMPION = "Undead Champion"
local UNDEAD_CHAMPION_BLADE = "Undead Champion Blade"
local CORRUPTED_DRAGON_SLAYER = "Corrupted Dragon Slayer"
local WRATH_BLADE = "Wrath of the Legion Blade"
local FATAL_KERAUNOS = "Fatal Keraunos"
local YAMI_KATANA = "Yami no Ronin Katana"
local DUAL_DEVOURERS = "Dual Legion Soul Devourers"
local LEGION_SOUL_DEVOURER = "Legion Soul Devourer"
local SHOP_MAP = "underworld"

local function ensureCarried(item, qty)
    qty = qty or 1
    if bot.inventory.count(item) >= qty then return true end
    local ok, err = Shared.ensureBag(item, qty)
    if ok then return true end
    if bot.inventory.count(item, "equipped") > 0 then
        local unequipped, unequipErr = bot.inventory.unequip(item)
        if not unequipped then
            return false, "could not unequip " .. item .. ": "
                .. tostring(unequipErr)
        end
        local spent = 0
        while bot.inventory.count(item) < qty and spent < 5000 do
            spent = spent + bot.wait(100)
        end
        if bot.inventory.count(item) >= qty then return true end
    end
    return false, tostring(err or "not in the bag")
end

local function ensureLegion()
    if not JoinLegion.join() then return false, "could not join the Legion" end
    return true
end

local function ensureUndeadChampion()
    if ensureCarried(UNDEAD_CHAMPION, 1) then return true end
    if (tonumber(bot.player.gold) or 0) < 50000 then
        local ok = GoldFarm.farm(50000)
        if not ok then return false, "gold farm stopped short of 50,000" end
    end
    print(LABEL .. ": buying " .. UNDEAD_CHAMPION .. " (50,000 gold)")
    local bought, buyErr = Shared.buyAndWait(216, SHOP_MAP,
        UNDEAD_CHAMPION, 1)
    if not bought then
        return false, UNDEAD_CHAMPION .. " buy failed: " .. tostring(buyErr)
    end
    return ensureCarried(UNDEAD_CHAMPION, 1)
end

local function ensureSoulForgeHammer()
    local ok, err = SoulForgeHammer.getSoulForgeHammer()
    if not ok then return false, "SoulForge Hammer: " .. tostring(err) end
    local carried, carryErr = ensureCarried("SoulForge Hammer", 1)
    if not carried then
        return false, "SoulForge Hammer: " .. tostring(carryErr)
    end
    return true
end

local function ensureLegionTokens()
    if ensureCarried(TOKEN, TOKEN_QTY) then return true end
    local ok, err = LegionToken.main(TOKEN_QTY)
    if not ok then return false, TOKEN .. ": " .. tostring(err) end
    return ensureCarried(TOKEN, TOKEN_QTY)
end

local function ensureUndeadChampionBlade()
    if ensureCarried(UNDEAD_CHAMPION_BLADE, 1) then return true end
    local ok, err = ensureUndeadChampion()
    if not ok then return false, err end
    print(LABEL .. ": farming " .. UNDEAD_CHAMPION_BLADE .. " (quest 821)")
    return Shared.cycleQuest(821, UNDEAD_CHAMPION_BLADE, 1,
        UNDEAD_CHAMPION_BLADE, function()
            local q = bot.quest(821)
            local steps = {
                { map = "lair", monster = "Water Draconian",
                    item = "Flawless DracoHorn", qty = 40 },
                { map = "lair", monster = "Golden Draconian",
                    item = "Golden DracoHeart", qty = 1 },
                { map = "lair", monster = "Dark Draconian",
                    item = "Dark DracoHeart", qty = 1 },
                { map = "lair", monster = "Bronze Draconian",
                    item = "Mammoth DracoHeart", qty = 1 },
                { map = "lair", monster = "Water Draconian",
                    item = "Water DracoHeart", qty = 1 },
                { map = "lair", monster = "Venom Draconian",
                    item = "Venom DracoHeart", qty = 1 },
                { map = "lair", monster = "Purple Draconian",
                    item = "Iron DracoHeart", qty = 1 },
            }
            for _, step in ipairs(steps) do
                local hok, herr = Shared.huntItem(step.map, step,
                    { timeout = false, quest = q })
                if not hok then return false, herr end
            end
            return true
        end)
end

local function ensureCorruptedDragonSlayer()
    if ensureCarried(CORRUPTED_DRAGON_SLAYER, 1) then return true end
    local ok, err = ensureUndeadChampion()
    if not ok then return false, err end
    print(LABEL .. ": farming " .. CORRUPTED_DRAGON_SLAYER .. " (quest 824)")
    return Shared.cycleQuest(824, CORRUPTED_DRAGON_SLAYER, 1,
        CORRUPTED_DRAGON_SLAYER, function()
            local q = bot.quest(824)
            local steps = {
                { map = "doomhaven", cell = "r4", pad = "Down",
                    monster = "Skeletal Ice Mage",
                    item = "Frostbit Skull", qty = 15 },
                { map = "marsh2", monster = "Lesser Shadow Serpent",
                    item = "Potent Viper's Blood", qty = 1 },
                { map = "marsh2", cell = "End", pad = "Left",
                    monster = "Soulseeker", item = "Soul Scythe", qty = 1 },
            }
            for _, step in ipairs(steps) do
                local hok, herr = Shared.huntItem(step.map, step,
                    { timeout = false, quest = q })
                if not hok then return false, herr end
            end
            return true
        end)
end

local function ensureWrathOfTheLegionBlade()
    if ensureCarried(WRATH_BLADE, 1) then return true end
    print(LABEL .. ": farming Legion Combat Trophy x300 for "
        .. WRATH_BLADE)
    local ok, err = DagePvP.farm(300, 0, 0)
    if not ok then
        return false, "Legion Combat Trophy: " .. tostring(err)
    end
    local bagged, bagErr = ensureCarried("Legion Combat Trophy", 300)
    if not bagged then
        return false, "Legion Combat Trophy: " .. tostring(bagErr)
    end
    local bought, buyErr = Shared.buyAndWait(1695, "legionpvp",
        WRATH_BLADE, 1)
    if not bought then
        return false, WRATH_BLADE .. " merge failed: " .. tostring(buyErr)
    end
    local carried, carryErr = ensureCarried(WRATH_BLADE, 1)
    if not carried then
        return false, WRATH_BLADE .. " did not arrive: " .. tostring(carryErr)
    end
    return true
end

local function ensureObsidianRock(qty)
    if ensureCarried("Obsidian Rock", qty) then return true end
    local ok, err = ensureSoulForgeHammer()
    if not ok then return false, err end
    local member = engine.player.upgraded
    if not member then
        local updated, updateErr = Shared.updateChain(1542)
        if not updated then return false, tostring(updateErr) end
        if updateErr then print(LABEL .. ": " .. tostring(updateErr)) end
    end
    print(LABEL .. ": farming Obsidian Rock x" .. qty .. " (quest 2742)")
    return Shared.cycleQuest(2742, "Obsidian Rock", qty, nil, function()
        local q = bot.quest(2742)
        if member then
            return Shared.huntInCell("hydra", "Rune2", "Right", "Fire Imp",
                "Obsidian Deposit", 10, { timeout = false, quest = q })
        end
        return Shared.huntInCell("firestorm", "r8", "Left",
            "Firestorm Hatchling", "Obsidian Deposit", 10,
            { timeout = false, quest = q })
    end)
end

local function ensureSolidifiedSoul(qty)
    if ensureCarried("Solidified Soul", qty) then return true end
    local ok, err = ensureSoulForgeHammer()
    if not ok then return false, err end
    print(LABEL .. ": farming Solidified Soul x" .. qty .. " (quest 2743)")
    return Shared.cycleQuest(2743, "Solidified Soul", qty, nil, function()
        local q = bot.quest(2743)
        return Shared.huntMonster("shadowfallinvasion", "Bone Creeper",
            "Shards of a Soul", 10, { timeout = false, quest = q })
    end)
end

local function ensureFatalKeraunos()
    if ensureCarried(FATAL_KERAUNOS, 1) then return true end
    local ok, err = ensureSoulForgeHammer()
    if not ok then return false, err end
    ok, err = DagesFavor.farm(1)
    if not ok then return false, "Dage's Favor: " .. tostring(err) end
    ok, err = ensureObsidianRock(333)
    if not ok then return false, err end
    ok, err = ensureSolidifiedSoul(333)
    if not ok then return false, err end
    print(LABEL .. ": merging " .. FATAL_KERAUNOS)
    local bought, buyErr = Shared.buyAndWait(577, SHOP_MAP,
        FATAL_KERAUNOS, 1)
    if not bought then
        return false, FATAL_KERAUNOS .. " merge failed: " .. tostring(buyErr)
    end
    local carried, carryErr = ensureCarried(FATAL_KERAUNOS, 1)
    if not carried then
        return false, FATAL_KERAUNOS .. " did not arrive: "
            .. tostring(carryErr)
    end
    return true
end

local function ensureYamiNoRoninKatana()
    if ensureCarried(YAMI_KATANA, 1) then return true end
    print(LABEL .. ": farming " .. YAMI_KATANA .. " (quest 7445)")
    local ok, err = YamiNoRonin.ensureYamiNoRoninKatana()
    if not ok then
        return false, YAMI_KATANA .. ": " .. tostring(err)
    end
    local carried, carryErr = ensureCarried(YAMI_KATANA, 1)
    if not carried then
        return false, YAMI_KATANA .. " did not arrive: " .. tostring(carryErr)
    end
    return true
end

local function ensureDualLegionSoulDevourers()
    if ensureCarried(DUAL_DEVOURERS, 1) then return true end
    print(LABEL .. ": farming Soul Sand and Soul Essence for "
        .. DUAL_DEVOURERS)
    local ok, err = SoulSand.farm(2)
    if not ok then return false, "Soul Sand: " .. tostring(err) end
    ok, err = SoulEssence.farm(10)
    if not ok then return false, "Soul Essence: " .. tostring(err) end
    local carried, carryErr = ensureCarried("Soul Sand", 2)
    if not carried then
        return false, "Soul Sand: " .. tostring(carryErr)
    end
    carried, carryErr = ensureCarried("Soul Essence", 10)
    if not carried then
        return false, "Soul Essence: " .. tostring(carryErr)
    end
    print(LABEL .. ": merging " .. LEGION_SOUL_DEVOURER)
    local bought, buyErr = Shared.buyAndWait(1985, SHOP_MAP,
        LEGION_SOUL_DEVOURER, 1)
    if not bought then
        return false, LEGION_SOUL_DEVOURER .. " merge failed: "
            .. tostring(buyErr)
    end
    bought, buyErr = Shared.buyAndWait(1985, SHOP_MAP, DUAL_DEVOURERS, 1)
    if not bought then
        return false, DUAL_DEVOURERS .. " merge failed: " .. tostring(buyErr)
    end
    carried, carryErr = ensureCarried(DUAL_DEVOURERS, 1)
    if not carried then
        return false, DUAL_DEVOURERS .. " did not arrive: "
            .. tostring(carryErr)
    end
    return true
end

local function ensureDageInsignia()
    local ok, err = ensureCarried(INSIGNIA, INSIGNIA_QTY)
    if ok then return true end
    local have = bot.inventory.count(INSIGNIA)
    local missing = math.max(0, INSIGNIA_QTY - have)
    local weeks = math.ceil(missing / INSIGNIA_PER_WEEK)
    return false, "need " .. INSIGNIA_QTY .. " " .. INSIGNIA
        .. ", holding " .. have
        .. "; Ultra Dage quest 8547 pays " .. INSIGNIA_PER_WEEK
        .. " per weekly turn-in (" .. weeks .. " more week(s)), then rerun ("
        .. tostring(err) .. ")"
end

local function ensureQuest()
    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. QUEST .. " did not load: " .. tostring(why)
    end
    if q.isAccepted() then return true, q end
    local accepted, acceptErr = Shared.acceptQuest(QUEST)
    if not accepted then
        return false, "quest " .. QUEST .. " did not accept: "
            .. tostring(acceptErr)
    end
    return true, accepted
end

function M.getSinOfTheUnderworld(opts)
    opts = opts or {}
    if bot.inventory.owns(ITEM) then
        print(LABEL .. ": already owned")
        return true
    end

    if (bot.player.level or 0) < LEVEL then
        local ok, err = Leveling.main(LEVEL)
        if not ok then
            return false, "level " .. LEVEL .. " not reached: " .. tostring(err)
        end
    end

    if not bot.inventory.owns(UNDYING) then
        return false, UNDYING .. " is required to accept quest " .. QUEST
            .. " (Sin of the Underworld); get it first"
    end
    local carried, carryErr = ensureCarried(UNDYING, 1)
    if not carried then
        return false, UNDYING .. ": " .. tostring(carryErr)
    end

    local ok, err = ensureLegion()
    if not ok then return false, err end
    local accepted, q = ensureQuest()
    if not accepted then return false, q end

    ok, err = ensureUndeadChampionBlade()
    if not ok then return false, err end
    ok, err = ensureCorruptedDragonSlayer()
    if not ok then return false, err end
    ok, err = ensureWrathOfTheLegionBlade()
    if not ok then return false, err end
    ok, err = ensureFatalKeraunos()
    if not ok then return false, err end
    ok, err = ensureYamiNoRoninKatana()
    if not ok then return false, err end
    ok, err = ensureDualLegionSoulDevourers()
    if not ok then return false, err end
    -- Yami no Ronin and Soul Essence can spend Legion Tokens (Obsidian
    -- Rocks, Legion Bonfire), so top the 25,000 up after them.
    ok, err = ensureLegionTokens()
    if not ok then return false, err end

    local requirements = {
        { TOKEN, TOKEN_QTY },
        { UNDEAD_CHAMPION_BLADE, 1 },
        { CORRUPTED_DRAGON_SLAYER, 1 },
        { WRATH_BLADE, 1 },
        { FATAL_KERAUNOS, 1 },
        { YAMI_KATANA, 1 },
        { DUAL_DEVOURERS, 1 },
    }
    for _, need in ipairs(requirements) do
        local bagged, bagErr = ensureCarried(need[1], need[2])
        if not bagged then
            return false, need[1] .. " not in the bag: " .. tostring(bagErr)
        end
    end

    ok, err = ensureDageInsignia()
    if not ok then return false, err end

    local before = bot.inventory.count(ITEM)
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest " .. QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not Shared.waitFor(ITEM, before + 1, { timeout = 5000 })
        and not bot.inventory.owns(ITEM) then
        return false, ITEM .. " did not arrive after quest " .. QUEST
    end
    print(LABEL .. ": acquired")
    return true
end

M.acquire = M.getSinOfTheUnderworld

function M.main()
    local ok, err = M.getSinOfTheUnderworld()
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
