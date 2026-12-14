--- name: Alchemy REP
--- keywords: alchemy, rep, reputation, rank, potion

-- Alchemy rank farm, a port of CoreFarms.AlchemyREP's gold method: buy Dragon
-- Scales and Ice Vapor at the alchemy shop, then mix them with a rune at the
-- alchemy table until the faction reaches the rank. One mix takes sixteen
-- seconds and is three packets the engine does not model (alchStart, alchDone,
-- alchError), so the answers come back through bot.packet().
--
-- Skua buys the Dragon Runestones a mix consumes with gold vouchers from the
-- Alchemy Academy, and there is no voucher or gold farm here, so the account
-- has to bring its own runestones. The bot says so and stops rather than
-- standing at the table without them. Skua's non-gold method farms the
-- reagents in /lair first, which is the same craft loop with a hunt in front.

local IS_MAIN = bot.isMain()

local M = {}

local SHOP = 397
local SHOP_MAP = "alchemy"
local DRAGON_SCALE = 11475
local ICE_VAPOR = 11478
local RUNESTONE = 7132
local BATCH = 10
local MIX_MS = 16000
local ANSWER_MS = 10000

-- The alchemy table's rune numbers, by the rank they are worth using at.
local RUNE_JERA = 1
local RUNE_FEHU = 3
local RUNE_GEBO = 4
local TRAIT_HEALER = 5

local function bagQty(item)
    local row = engine.inventory.items[item]
    return row and (row.qty or 0) or 0
end

local function runeFor(rank)
    if rank < 5 then return RUNE_JERA end
    if rank < 8 then return RUNE_FEHU end
    return RUNE_GEBO
end

local function restock()
    local shop = bot.shop(SHOP, SHOP_MAP)
    for _, item in ipairs({ DRAGON_SCALE, ICE_VAPOR }) do
        if bagQty(item) < BATCH then
            local ok, err = shop:buyId(item, BATCH)
            if not ok then
                return false, "could not buy reagent " .. item .. ": " .. tostring(err)
            end
        end
    end
    return true
end

-- One mix: start it, wait out the countdown, then tell the table it is done.
-- A refusal arrives as alchError and ends the mix early.
local function mix(rune)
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

function M.main(rank)
    rank = rank or 10
    local standing = bot.faction("Alchemy")
    if standing.rank >= rank then
        print("Alchemy REP: already rank " .. standing.rank)
        return true
    end
    if bagQty(RUNESTONE) < 1 then
        print("Alchemy REP: no Dragon Runestone (" .. RUNESTONE .. ") in the bag. Skua buys"
            .. " them with Gold Voucher 100k at the Alchemy Academy; get some first")
        return false
    end
    bot.travel(SHOP_MAP)
    bot.checkpoint()
    while bot.faction("Alchemy").rank < rank do
        local stocked, stock_err = restock()
        if not stocked then
            print("Alchemy REP: " .. stock_err)
            return false
        end
        if bagQty(RUNESTONE) < 1 then
            print("Alchemy REP: out of Dragon Runestones, stopping")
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
