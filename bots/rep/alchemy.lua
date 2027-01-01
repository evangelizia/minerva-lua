--- name: Alchemy REP
--- keywords: alchemy, rep, reputation, rank, potion

-- Alchemy rank farm, a port of CoreFarms.AlchemyREP's gold method: buy Dragon
-- Scales and Ice Vapor at the alchemy shop, then mix them with a rune at the
-- alchemy table until the faction reaches the rank. One mix takes sixteen
-- seconds and is three packets the engine does not model (alchStart, alchDone,
-- alchError), so the answers come back through bot.packet().
--
-- Dragon Runestones are bought here with Gold Voucher 100k at the Alchemy
-- Academy (lib.alchemy), so gold is the entry ticket: an account with no
-- runestone or voucher needs at least 100k gold to start, and each stone is
-- another 100k. Reagents at the alchemy shop are two to a runestone,
-- so a mix takes three stones from empty and two a mix once reagent stock
-- carries over. The top-up stops at what the gold on hand affords and the
-- batch shrinks to fit, instead of demanding stones up front. Skua's
-- non-gold method farms the reagents in /lair first, which is the same
-- craft loop with a hunt in front.

local IS_MAIN = bot.isMain()

local M = {}
local Alchemy = require("lib.alchemy")
local Voucher = require("lib.gold-voucher")

local SHOP = 397
local SHOP_MAP = "alchemy"
local DRAGON_SCALE = 11475
local ICE_VAPOR = 11478
local RUNESTONE = 7132
local BATCH = 10
local GOLD_VOUCHER_VALUE = 100000
local MIX_MS = 17000
local MIX_RETRIES = 2
local ANSWER_MS = 10000

-- The alchemy table's rune names, by the rank they are worth using at.
local RUNE_JERA = "Jera"
local RUNE_FEHU = "Fehu"
local RUNE_GEBO = "Gebo"
local TRAIT_HEALER = "hOu"

local function runeFor(rank)
    if rank < 5 then return RUNE_JERA end
    if rank < 8 then return RUNE_FEHU end
    return RUNE_GEBO
end

-- Stones the next cycle needs: one for the mix, plus one per pair of
-- reagents short of a full batch (the shop sells reagents two to a stone).
local function stonesForCycle()
    local want = 1
    for _, item in ipairs({ DRAGON_SCALE, ICE_VAPOR }) do
        local missing = BATCH - bot.inventory.count(item)
        if missing > 0 then want = want + math.ceil(missing / 2) end
    end
    return want
end

-- Tops Dragon Runestones up to want, capped at what the account can pay
-- for: stones and vouchers already held, plus one stone per 100k gold.
-- A thin purse buys a smaller cycle instead of failing outright. Below
-- one stone there is nothing to mix with, which is the 100k minimum.
local function topUpRunestones(want)
    local gold = engine.player.gold or 0
    local affordable = bot.inventory.count(RUNESTONE)
        + Voucher.owned("100k")
        + math.floor(gold / GOLD_VOUCHER_VALUE)
    local target = math.min(want, affordable)
    if target < 1 then
        return false, "needs at least 100k gold for a Gold Voucher 100k to buy"
            .. " a Dragon Runestone, holding " .. gold
            .. " gold and no runestone or voucher"
    end
    if target < want and target > bot.inventory.count(RUNESTONE) then
        print("Alchemy REP: gold covers " .. target .. " Dragon Runestone(s)"
            .. " of the " .. want .. " needed for this cycle; smaller batch")
    end
    return Alchemy.ensureRunestones(target)
end

-- Buys reagents up to a full batch, spending runestones two at a time and
-- reserving one stone for the mix. The first reagent may only spend half
-- the budget so the second is not starved when the purse is thin.
local function restock()
    local shop = bot.shop(SHOP, SHOP_MAP)
    local budget = bot.inventory.count(RUNESTONE) - 1
    local items = { DRAGON_SCALE, ICE_VAPOR }
    for i, item in ipairs(items) do
        local missing = BATCH - bot.inventory.count(item)
        if missing > 0 and budget > 0 then
            local reserve = i < #items and math.floor(budget / 2) or 0
            local spendable = budget - reserve
            if spendable > 0 then
                local qty = math.min(missing, spendable * 2)
                local ok, err = shop:buyId(item, qty)
                if not ok then
                    return false, "could not buy reagent " .. item .. ": " .. tostring(err)
                end
                budget = budget - math.ceil(qty / 2)
            end
        end
    end
    return true
end

-- One mix: start it, wait out the countdown, then tell the table it is done.
-- A refusal arrives as alchError and ends the mix early.
local function mixOnce(rune)
    local after = bot.packetSeq()
    engine.send("crafting", "alchStart", DRAGON_SCALE, ICE_VAPOR, rune, 1, TRAIT_HEALER)
    local started, start_err = bot.packet("alchStart", ANSWER_MS, after)
    if not started then return false, start_err end
    if started.ok ~= 1 then
        return false, "the table refused the mix: " .. tostring(started.msg)
    end
    local spent = 0
    while spent < MIX_MS do
        spent = spent + bot.wait(500)
        local failed = bot.packet("alchError", 0, after)
        if failed then return false, "alchemy error: " .. tostring(failed.msg) end
    end
    after = bot.packetSeq()
    engine.send("crafting", "alchDone")
    local done, done_err = bot.packet("alchDone", ANSWER_MS, after)
    if not done then return false, done_err end
    if done.ok ~= 1 then return false, "the mix was refused: " .. tostring(done.msg) end
    return true
end

-- The server cancels a mix finished too early and consumes nothing, so that
-- refusal is retried from alchStart instead of ending the farm.
local function mix(rune)
    local attempts = 0
    while true do
        local ok, err = mixOnce(rune)
        if ok then return true end
        if attempts >= MIX_RETRIES
            or not tostring(err):lower():find("too quickly", 1, true) then
            return false, err
        end
        attempts = attempts + 1
        bot.wait(500)
    end
end

function M.main(rank)
    rank = rank or 10
    local standing = bot.faction("Alchemy")
    if standing.rank >= rank then
        print("Alchemy REP: already rank " .. standing.rank)
        return true
    end
    bot.travel(SHOP_MAP)
    bot.checkpoint()
    while bot.faction("Alchemy").rank < rank do
        -- Buy a full batch of stones only when the next cycle is short, so
        -- a rich account is not travelling to the Academy after every mix.
        if bot.inventory.count(RUNESTONE) < stonesForCycle() then
            local topped, top_err = topUpRunestones(2 * BATCH)
            if not topped then
                print("Alchemy REP: " .. tostring(top_err))
                return false
            end
        end
        local stocked, stock_err = restock()
        if not stocked then
            print("Alchemy REP: " .. stock_err)
            return false
        end
        if bot.inventory.count(DRAGON_SCALE) < 1
            or bot.inventory.count(ICE_VAPOR) < 1
            or bot.inventory.count(RUNESTONE) < 1 then
            print("Alchemy REP: cannot mix, out of reagents or Dragon"
                .. " Runestones with " .. (engine.player.gold or 0)
                .. " gold left; each runestone is a Gold Voucher 100k"
                .. " (100k gold) and reagents are two to a runestone")
            return false
        end
        local rune = runeFor(bot.faction("Alchemy").rank)
        local mixed, mix_err = mix(rune)
        if not mixed then
            print("Alchemy REP: " .. tostring(mix_err))
            return false
        end
        local now = bot.faction("Alchemy")
        print("Alchemy REP: rank " .. now.rank .. ", rep " .. now.rep
            .. ", " .. now.remaining .. " to next")
    end
    print("Alchemy REP: rank " .. rank .. " reached")
    return true
end

if IS_MAIN then
    M.main()
end

return M
