--- name: Potions
--- keywords: potion, brew, craft, alchemy, tonic, elixir, judgment tonic, fortitude tonic
--- select[Potion]: Judgment Tonic, Fortitude Tonic, Fate Tonic, Sage Tonic, Potent Battle Elixir, Potent Malevolence Elixir, Potent Honor Potion, Unstable Divine Elixir, Potent Revitalize Elixir, Endurance Draught, Felicitous Philtre, Potent Destruction Elixir, Body Tonic, Soul Potion, Unstable Battle Elixir, Unstable Body Tonic, Unstable Fate Tonic, Unstable Keen Elixir, Unstable Mastery Tonic, Unstable Might Tonic, Unstable Wise Tonic, Might Tonic, Malice Potion, Potent Life Potion, Max all
--- input[Quantity]: number, 300
--- select[Reagents]: Farm, Buy

-- Potion brewing, ported from Other/Various/Potions.cs
-- (PotionBuyer.INeedYourStrongestPotions). Each potion is an
-- alchemy mix of two reagents with a trait and rune (see
-- RECIPES); reagents are hunted in their source maps or
-- bought at the Alchemy Academy (Buy mode), Dragon
-- Runestones are bought with Gold Voucher 100ks, and mixes
-- run at the alchemy table through lib.alchemy until the
-- quantity is held. Alchemy and Good rep are raised to 10
-- first when short, as Skua does. Felicitous Philtre and
-- Endurance Draught have no brew recipe and are bought.
-- Exported as a module: M.brew(name, quant, opts) returns
-- true, or false and why, for merge ingredient specs
-- (the Arcana Invoker tonics).

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Alchemy = require("lib.alchemy")
local AlchemyRep = require("bots.rep.alchemy")
local GoodRep = require("bots.rep.good")

local RUNE = Alchemy.RUNE
local TRAIT = Alchemy.TRAIT
local STOCK = 30

local RECIPES = {
    ["Judgment Tonic"] = { trait = TRAIT.WIS, rune = RUNE.JERA,
        reagents = { "Dragon Scale", "Moglin Tears" } },
    ["Fortitude Tonic"] = { trait = TRAIT.END, rune = RUNE.FEHU,
        reagents = { "Necrot", "Roc Tongue" } },
    ["Fate Tonic"] = { trait = TRAIT.LUC,
        reagents = { "Arashtite Ore", "Dried Slime" } },
    ["Sage Tonic"] = { trait = TRAIT.INT,
        reagents = { "Arashtite Ore", "Dried Slime" } },
    ["Potent Battle Elixir"] = { trait = TRAIT.APW,
        reagents = { "Doomatter", "Chaoroot" } },
    ["Potent Malevolence Elixir"] = { trait = TRAIT.SPW,
        reagents = { "Doomatter", "Chaoroot" } },
    ["Potent Honor Potion"] = { trait = TRAIT.DAM,
        reagents = { "Chaoroot", "Chaos Entity" } },
    ["Malice Potion"] = { trait = TRAIT.DAM,
        reagents = { "Chaoroot", "Chaos Entity" } },
    ["Potent Life Potion"] = { trait = TRAIT.HEA,
        reagents = { "Dragon Scale", "Searbush" } },
    ["Might Tonic"] = { trait = TRAIT.DAM,
        reagents = { "Chaos Entity", "Rhison Blood" } },
    ["Unstable Divine Elixir"] = { trait = TRAIT.HOU, cap = 99,
        reagents = { "Dragon Scale", "Lemurphant Tears" } },
    ["Potent Revitalize Elixir"] = { trait = TRAIT.HRE,
        reagents = { "Chaoroot", "Lemurphant Tears" } },
    ["Felicitous Philtre"] = { buyOnly = true },
    ["Endurance Draught"] = { buyOnly = true },
    ["Potent Destruction Elixir"] = { trait = TRAIT.MRE,
        reagents = { "Dried Slime", "Arashtite Ore" } },
    ["Body Tonic"] = { trait = TRAIT.END,
        reagents = { "Roc Tongue", "Chaoroot" } },
    ["Soul Potion"] = { trait = TRAIT.DAM,
        reagents = { "Necrot", "Nimblestem" } },
    ["Unstable Battle Elixir"] = { trait = TRAIT.APW,
        reagents = { "Doomatter", "Nimblestem" } },
    ["Unstable Body Tonic"] = { trait = TRAIT.END,
        reagents = { "Nimblestem", "Roc Tongue" } },
    ["Unstable Fate Tonic"] = { trait = TRAIT.LUC,
        reagents = { "Dried Slime", "Trollola Nectar" } },
    ["Unstable Keen Elixir"] = { trait = TRAIT.CRI,
        reagents = { "Trollola Nectar", "Doomatter" } },
    ["Unstable Mastery Tonic"] = { trait = TRAIT.DEX,
        reagents = { "Chaos Entity", "Dried Slime" } },
    ["Unstable Might Tonic"] = { trait = TRAIT.STR,
        reagents = { "Chaos Entity", "Fish Oil" } },
    ["Unstable Wise Tonic"] = { trait = TRAIT.WIS,
        reagents = { "Moglin Tears", "Rhison Blood" } },
}

local SHOP_MAP = "alchemyacademy"

-- Reagent sources from PotionBuyer.GetIngredient. hunt is
-- {map, monster} or {map, cell, pad} with monster nil for
-- anywhere in the cell; buy is {shopId, shopItemId}. memberOnly
-- hunts need a member account (Moglin Tears); Doomatter hunts
-- a member map for members and the non-member map otherwise.
local REAGENTS = {
    ["Dragon Scale"] = { id = 11475,
        hunt = { map = "lair", cell = "Hole", pad = "Center" },
        buy = { 397, 1232 } },
    ["Moglin Tears"] = { memberOnly = true,
        hunt = { map = "twig", monster = "Sweetish Fish" },
        buy = { 397, 1229 } },
    ["Lemurphant Tears"] = {
        hunt = { map = "ravinetemple", monster = "Lemurphant" },
        buy = { 397, 1236 } },
    ["Dried Slime"] = {
        hunt = { map = "orecavern", monster = "Crashroom" },
        buy = { 397, 1231 } },
    ["Arashtite Ore"] = {
        hunt = { map = "orecavern", monster = "Deathmole" },
        buy = { 397, 1230 } },
    ["Chaos Entity"] = { buyOnly = true, buy = { 2114, 9740 } },
    ["Fish Oil"] = { buyOnly = true, buy = { 397, 1224 } },
    ["Doomatter"] = {
        hunt = { map = "maul", monster = "Creature Creation" },
        huntMember = { map = "creepy", monster = "Fear Feeder" },
        buy = { 397, 1234 } },
    ["Chaoroot"] = {
        hunt = { map = "orecavern", monster = "Naga Baas" },
        buy = { 1951, 7911 } },
    ["Nimblestem"] = {
        hunt = { map = "mudluk", monster = "Swamp Frogdrake" },
        buy = { 397, 1226 } },
    ["Trollola Nectar"] = {
        hunt = { map = "bloodtusk", monster = "Trollola Plant" },
        buy = { 397, 1233 } },
    ["Searbush"] = {
        hunt = { map = "mafic", monster = "Living Fire" },
        buy = { 397, 1225 } },
    ["Roc Tongue"] = {
        hunt = { map = "roc", monster = "Rock Roc" },
        buy = { 397, 1228 } },
    ["Necrot"] = {
        hunt = { map = "deathsrealm", monster = "Skeleton Fighter" },
        buy = { 397, 1237 } },
    ["Rhison Blood"] = {
        hunt = { map = "bloodtusk", monster = "Rhison" },
        buy = { 397, 1227 } },
}

local function reagentCount(name, src)
    if src.id then return bot.inventory.count(src.id) end
    return bot.inventory.count(name)
end

local function stockReagent(name, want, buyReagents)
    local src = REAGENTS[name]
    if not src then return false, "unknown reagent " .. tostring(name) end
    local have = reagentCount(name, src)
    if have >= want then return true end
    local upgraded = engine.player.upgraded == true
    local buyMode = buyReagents or src.buyOnly
        or (src.memberOnly and not upgraded)
    local item = src.id or name
    if buyMode then
        local shopId, shopItemId = src.buy[1], src.buy[2]
        local bought, buyErr = bot.shop(shopId, SHOP_MAP)
            :buyShopItemId(shopItemId, want - have)
        if not bought then
            return false, "could not buy " .. name .. ": " .. tostring(buyErr)
        end
        local spent = 0
        while reagentCount(name, src) < want and spent < 10000 do
            spent = spent + bot.wait(250)
        end
        return reagentCount(name, src) >= want,
            name .. " did not arrive after buying"
    end
    local hunt = src.hunt
    if src.huntMember and upgraded then hunt = src.huntMember end
    bot.drop.add(item)
    local ok, err
    if hunt.cell then
        ok, err = Shared.huntInCell(hunt.map, hunt.cell, hunt.pad,
            hunt.monster, item, want, { timeout = false })
    else
        ok, err = Shared.huntMonster(hunt.map, hunt.monster, item, want,
            { timeout = false })
    end
    if not ok then return false, err end
    return true
end

local function reagentId(name, src)
    if src.id then return src.id end
    local row = engine.inventory.lookup(name, "bag")
    return row and row.item_id
end

local function prerequisites()
    local function ensure(label, factionName, run)
        local standing = bot.faction(factionName)
        if standing and (standing.rank or 0) >= 10 then return end
        local ok, err = pcall(run)
        if not ok then
            print("Potions: " .. label .. " rep did not reach 10: "
                .. tostring(err) .. " (continuing)")
        end
    end
    ensure("Alchemy", "Alchemy", function() return AlchemyRep.main(10) end)
    ensure("Good", "Good", function() return GoodRep.main() end)
end

function M.brew(name, quant, opts)
    opts = opts or {}
    local recipe = RECIPES[name]
    if not recipe then return false, "unknown potion " .. tostring(name) end
    quant = math.floor(quant or 1)
    if quant < 1 or quant > 300 then
        return false, "potion quantity must be 1-300"
    end
    if recipe.cap and quant > recipe.cap then
        print("Potions: max quant for " .. name .. " is " .. recipe.cap
            .. "; adjusting")
        quant = recipe.cap
    end
    if bot.inventory.count(name) >= quant then return true end

    prerequisites()

    Shared.withdrawBank(name)
    if bot.inventory.count(name) >= quant then return true end

    if recipe.buyOnly then
        local missing = quant - bot.inventory.count(name)
        local bought, buyErr = bot.shop(2036, SHOP_MAP):buy(name, missing)
        if not bought then
            return false, "could not buy " .. name .. ": " .. tostring(buyErr)
        end
        if Shared.waitFor(name, quant, { timeout = 10000 }) then
            return true
        end
        return false, name .. " did not arrive after buying"
    end

    local runesOk, runesErr = Alchemy.ensureRunestones(
        quant - bot.inventory.count(name))
    if not runesOk then return false, runesErr end

    local r1, r2 = recipe.reagents[1], recipe.reagents[2]
    local s1, s2 = REAGENTS[r1], REAGENTS[r2]
    bot.drop.add(name)
    print("Potions: brewing " .. name .. " to " .. quant
        .. " (" .. r1 .. " + " .. r2 .. ")")
    while bot.inventory.count(name) < quant do
        local ok1, err1 = stockReagent(r1, STOCK, opts.buyReagents)
        if not ok1 then return false, err1 end
        local ok2, err2 = stockReagent(r2, STOCK, opts.buyReagents)
        if not ok2 then return false, err2 end
        local id1, id2 = reagentId(r1, s1), reagentId(r2, s2)
        if not id1 or not id2 then
            return false, "reagent missing from bag: "
                .. tostring(not id1 and r1 or r2)
        end
        local mixes = math.min(reagentCount(r1, s1), reagentCount(r2, s2),
            bot.inventory.count(Alchemy.RUNESTONE),
            quant - bot.inventory.count(name))
        if mixes < 1 then
            return false, "out of reagents or Dragon Runestones brewing "
                .. name
        end
        bot.travel("alchemy")
        bot.checkpoint()
        for _ = 1, mixes do
            if bot.inventory.count(name) >= quant then break end
            local mixed, mixErr = Alchemy.mix(id1, id2,
                recipe.rune or RUNE.GEBO, recipe.trait)
            if not mixed then
                bot.checkpoint(nil)
                return false, "mixing " .. name .. " failed: "
                    .. tostring(mixErr)
            end
        end
        bot.checkpoint(nil)
        local runesOk2, runesErr2 = Alchemy.ensureRunestones(
            quant - bot.inventory.count(name))
        if not runesOk2 then return false, runesErr2 end
    end
    print("Potions: " .. name .. " " .. bot.inventory.count(name)
        .. "/" .. quant)
    return true
end

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

function M.main()
    local potion = tostring(input("Potion", "Judgment Tonic"))
    local quant = math.floor(tonumber(input("Quantity", 300)) or 300)
    local opts = { buyReagents = tostring(input("Reagents", "Farm")) == "Buy" }
    if potion == "Max all" then
        for name, recipe in pairs(RECIPES) do
            local q = recipe.cap or quant
            local ok, err = M.brew(name, q, opts)
            if not ok then
                print("Potions: " .. name .. " failed: " .. tostring(err))
                return false
            end
        end
        print("Potions: max all complete")
        return true
    end
    local ok, err = M.brew(potion, quant, opts)
    if not ok then
        print("Potions: " .. tostring(err))
        return false
    end
    print("Potions: done")
    return true
end

if IS_MAIN then
    M.main()
end

return M
