--- name: Blacksmithing REP
--- keywords: blacksmithing, blacksmith, rep, reputation, rank
--- select[Method]: Hydra Bosses, Easy Route, Gold

-- Blacksmithing rank farm, a port of CoreFarms.BlacksmithingREP.
-- Hydra Bosses (the default) farms quest 8736's monster parts
-- through lib.rep from rank 0: the quest has no rank gate, and
-- its turn-ins pay far more rep than anything else here. Easy
-- Route is Skua's non-gold start instead: the lost socks of
-- Greenguard (quest 2777) until rank 4, then the hydra quest.
--
-- Gold turns in quest 8737 (Intrepid Investing) once per 500k
-- Gold Voucher bought at the Alchemy Academy (1,000 rep each),
-- farming gold in chunks of up to 20 vouchers whenever the bag
-- cannot afford one. Skua's BulkFarmGold option is not ported:
-- its parameter is unused in the CoreFarms body.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")
local Shared = require("lib.shared")
local GoldFarm = require("bots.farm.gold-farm")
local TowerOfDoom = require("bots.story.tower-of-doom")

local M = {}

local HYDRA_PHASE = { map = "hydrachallenge", quests = {
    { id = 8736, items = {
        { "Hydra Scale Piece", 75, "Hydra Head 25", "hydrachallenge" },
        { "Creature Shard", 1, "Creature Creation", "maul" },
        { "Monster Trophy", 15, "Dread Klunk", "towerofdoom" },
    } },
} }

local PHASES_HYDRA = { HYDRA_PHASE }

-- Socks listed last so they are picked while usable; maxRank 4
-- hands over to the hydra phase once rank 4 lands.
local PHASES_EASY = {
    HYDRA_PHASE,
    { map = "greenguardeast", maxRank = 4, quests = {
        { id = 2777, items = {
            { "Furry Lost Sock", 2, "Wolf", "greenguardeast" },
            { "Slimy Lost Sock", 5, "Slime", "greenguardwest" },
        } },
    } },
}

local VOUCHER = "Gold Voucher 500k"
local VOUCHER_COST = 500000
local VOUCHER_REP = 1000
local VOUCHER_STACK = 300

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function voucherCount()
    return bot.inventory.count(VOUCHER)
end

-- Gold method: buy vouchers (farming gold when broke) and turn
-- them in through quest 8737 in batches, one rank's worth at a
-- time, until the target rank lands.
function M.gold(rank)
    local target = rank or 10
    while bot.faction("Blacksmithing").rank < target do
        Shared.withdrawBank(VOUCHER)
        local standing = bot.faction("Blacksmithing")
        -- An unlisted faction reports remaining 0; one voucher
        -- still turns in and puts it on the board at 1,000 rep.
        local itemsNeeded = math.max(1,
            math.ceil((standing.remaining or 0) / VOUCHER_REP))
        local have = voucherCount()
        local toBuy = math.max(0,
            math.min(itemsNeeded - have, 200, VOUCHER_STACK - have))
        if toBuy > 0 then
            local gold = bot.player.gold or 0
            if gold < VOUCHER_COST then
                local chunk = math.min(toBuy, 20)
                print("Blacksmithing REP: not enough gold for a voucher, "
                    .. "farming " .. chunk * VOUCHER_COST .. " gold")
                GoldFarm.farm(gold + chunk * VOUCHER_COST)
                gold = bot.player.gold or 0
            end
            toBuy = math.min(toBuy, math.floor(gold / VOUCHER_COST))
            if toBuy > 0 then
                local before = voucherCount()
                local called, bought, err = pcall(function()
                    return bot.shop(2036, "alchemyacademy")
                        :buy(VOUCHER, toBuy)
                end)
                if not called then
                    print("Blacksmithing REP: voucher buy failed: "
                        .. tostring(bought))
                    return false
                end
                if not bought then
                    print("Blacksmithing REP: " .. VOUCHER .. ": "
                        .. tostring(err))
                    return false
                end
                if not Shared.waitFor(VOUCHER, before + toBuy,
                    { timeout = 5000 }) then
                    print("Blacksmithing REP: " .. VOUCHER
                        .. " did not arrive after buying it")
                    return false
                end
                have = voucherCount()
            end
        end
        local turnIns = math.min(itemsNeeded, have)
        if turnIns < 1 then
            print("Blacksmithing REP: needs " .. VOUCHER
                .. " for quest 8737 (have " .. have
                .. ", gold " .. tostring(bot.player.gold or 0) .. ")")
            return false
        end
        local q, err = Shared.acceptQuest(8737)
        if not q then
            print("Blacksmithing REP: quest 8737 did not accept: "
                .. tostring(err))
            return false
        end
        local turned, turnErr = Shared.turnIn(q, {
            times = turnIns, register_rewards = true })
        if not turned then
            print("Blacksmithing REP: quest 8737 turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        local now = bot.faction("Blacksmithing")
        print("Blacksmithing REP: rank " .. now.rank .. ", rep " .. now.rep)
    end
    print("Blacksmithing REP: rank " .. target .. " reached")
    return true
end

local function nonGold(rank, method)
    local towerOk, towerErr = TowerOfDoom.towerProgress(1)
    if not towerOk then
        print("Blacksmithing REP: Tower of Doom floor 1 not complete: "
            .. tostring(towerErr))
        return false
    end
    return Rep.farm({
        name = "Blacksmithing REP",
        faction = "Blacksmithing",
        rank = rank,
        phases = method == "Easy Route" and PHASES_EASY or PHASES_HYDRA,
    })
end

function M.main(rank, method)
    method = method or input("Method", "Hydra Bosses")
    if method == "Gold" then
        return M.gold(rank or 10)
    end
    return nonGold(rank, method)
end

if IS_MAIN then
    M.main()
end

return M
