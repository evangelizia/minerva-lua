--- name: Super-Fan Swag Token
--- keywords: super-fan swag token, swag token, token a, token b, token c, token d, collector, malorie, terrarium, collectorlab
--- select[Token]: A, B, C, D
--- input[Quantity]: number, 1

-- Super-Fan Swag Token farm, ported from CoreFarms.SwagTokenA
-- in refs/skua-scripts: the tokens are Collector quest turn-in
-- rewards, not monster drops. Accept the token quests, kill any
-- monster in the farm cell (collectorlab r2 for members, quests
-- 1310/1312/1313/1314; terrarium Enter otherwise, quests
-- 1304/1307) so their turn-in items drop, turn each quest in the
-- moment it is ready and re-accept it for the next cycle, then
-- merge upward at the Super Fan Token Shop (325 in collection):
-- 10 D -> C, 10 C -> B, 20 B -> A, with Skua's tier caps
-- (C 500, B 200, A 100). The selected Token input is the tier to
-- end with; Quantity is how many of it to hold in the bag.
-- The daily Bugged by Rares! (1331) turn-in is not farmed here.
-- Fights use the equipped class, so bring a farm-capable one.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")

local SHOP = 325
local SHOP_MAP = "collection"
local LABEL = "SwagToken"

local TOKENS = {
    D = "Super-Fan Swag Token D",
    C = "Super-Fan Swag Token C",
    B = "Super-Fan Swag Token B",
    A = "Super-Fan Swag Token A",
}
local ORDER = { "D", "C", "B", "A" }
local DIVISOR = { C = 10, B = 10, A = 20 }
local CAP = { C = 500, B = 200, A = 100 }
local MEMBER_QUESTS = { 1310, 1312, 1313, 1314 }
local FREE_QUESTS = { 1304, 1307 }

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function tokenName(token)
    local key = tostring(token or ""):upper():gsub("^SUPER%-FAN SWAG TOKEN ", "")
    return TOKENS[key], key
end

local function count(letter)
    return bot.inventory.count(TOKENS[letter])
end

local function withdrawAllTokens()
    for _, letter in ipairs(ORDER) do
        Shared.withdrawBank(TOKENS[letter])
    end
end

local function acceptTokenQuests(memberFarm)
    local quests = memberFarm and MEMBER_QUESTS or FREE_QUESTS
    local accepted = {}
    for _, questId in ipairs(quests) do
        local q, err = Shared.acceptQuest(questId, { skip_once = true })
        if q then
            accepted[#accepted + 1] = questId
        elseif err then
            print(LABEL .. ": quest " .. questId .. " did not accept: "
                .. tostring(err))
        end
    end
    return accepted
end

-- Turns in every accepted token quest whose turn-in items are all
-- held, then re-accepts it (they repeat). Tokens arrive as turn-in
-- rewards, so this loop is the farm, the way Skua's registered
-- quests turn in inside its KillMonster loop.
local function turnInReady(questIds)
    for _, questId in ipairs(questIds) do
        local q = bot.quest(questId)
        if q.isReady() then
            local ok, err = Shared.turnIn(q, {})
            if ok then
                Shared.acceptQuest(questId, { skip_once = true })
            else
                print(LABEL .. ": quest " .. questId
                    .. " turn-in failed: " .. tostring(err))
            end
        end
    end
end

local function farmBatch(letter, batchTarget, memberFarm, questIds)
    if #questIds == 0 then
        return false, "no token quests accepted"
    end
    local map, cell, pad
    if memberFarm then
        map, cell, pad = "collectorlab", "r2", "Left"
    else
        map, cell, pad = "terrarium", "Enter", "Spawn"
    end
    if bot.travel(map, cell, pad) == false then
        return false, "could not join " .. map .. " " .. cell
    end
    bot.checkpoint()
    bot.drop.add(TOKENS[letter])
    local function anyMonster()
        return true
    end
    -- Turn-in items held across the token quests, so a long dry
    -- stretch (quests accepted but their items not dropping)
    -- stops instead of grinding the cell forever.
    local needs = {}
    for _, questId in ipairs(questIds) do
        local q = bot.quest(questId)
        local data = q.data()
        for _, need in ipairs(data and data.turnin or {}) do
            local name = need.item or engine.inventory.nameOf(need.item_id)
            if name then needs[#needs + 1] = name end
        end
    end
    local function progress()
        local total = count(letter) * 100000
        for _, name in ipairs(needs) do
            total = total + bot.inventory.count(name)
        end
        return total
    end
    local lastProgress = progress()
    local dryKills = 0
    turnInReady(questIds)
    while count(letter) < batchTarget do
        if bot.monster(anyMonster) then
            local result = bot.kill(anyMonster, {})
            bot.drop.pickup({ TOKENS[letter] })
            turnInReady(questIds)
            if result == "killed" then
                local now = progress()
                if now ~= lastProgress then
                    lastProgress = now
                    dryKills = 0
                else
                    dryKills = dryKills + 1
                    if dryKills >= 400 then
                        bot.checkpoint(nil)
                        return false, TOKENS[letter]
                            .. " made no progress after 400 kills"
                    end
                end
            else
                bot.wait(250)
            end
        else
            bot.wait(250)
        end
        local now = bot.cell()
        if now and now:lower() ~= cell:lower() then
            if bot.travel(map, cell, pad) == false then
                bot.checkpoint(nil)
                return false, "could not reach " .. cell
            end
            bot.checkpoint()
        end
    end
    bot.checkpoint(nil)
    return true
end

local function mergeTier(fromLetter, toLetter, merges)
    if merges <= 0 then return true end
    local ok, err = Shared.buyAndWait(SHOP, SHOP_MAP, TOKENS[toLetter], merges)
    if not ok then return false, err end
    print(LABEL .. ": merged " .. merges .. "x " .. TOKENS[toLetter]
        .. " from " .. TOKENS[fromLetter])
    return true
end

local function mergeUp(targetLetter, targetQty)
    withdrawAllTokens()
    local targetRank = 0
    for i, letter in ipairs(ORDER) do
        if letter == targetLetter then targetRank = i end
    end
    for i = 2, targetRank do
        local fromLetter = ORDER[i - 1]
        local toLetter = ORDER[i]
        local merges = math.floor(count(fromLetter) / DIVISOR[toLetter])
        if toLetter == targetLetter then
            merges = math.min(merges, targetQty - count(toLetter))
        else
            merges = math.min(merges, CAP[toLetter] - count(toLetter))
        end
        local ok, err = mergeTier(fromLetter, toLetter, merges)
        if not ok then return false, err end
    end
    return true
end

local function score()
    return count("D") + count("C") * 10 + count("B") * 100
        + count("A") * 2000
end

function M.farm(token, quant)
    local _, letter = tokenName(token)
    if not TOKENS[letter] then
        return false, "unknown swag token: " .. tostring(token)
    end
    quant = quant or 1
    if quant < 1 then quant = 1 end
    withdrawAllTokens()
    if count(letter) >= quant then
        print(LABEL .. ": already holding " .. count(letter) .. " "
            .. TOKENS[letter] .. " (target " .. quant .. ")")
        return true
    end
    local memberFarm = engine.player.upgraded == true and letter ~= "D"
    local questIds = acceptTokenQuests(memberFarm)
    local batchLetter = memberFarm and "C" or "D"
    local batchTarget
    if letter == batchLetter then
        batchTarget = quant
    elseif memberFarm then
        batchTarget = 200
    else
        batchTarget = 500
    end
    local stalls = 0
    while count(letter) < quant do
        local beforeScore = score()
        print(LABEL .. ": farming " .. TOKENS[letter] .. " to " .. quant
            .. " (holding " .. count(letter) .. ")")
        local hunted, huntErr = farmBatch(batchLetter, batchTarget,
            memberFarm, questIds)
        if not hunted then return false, huntErr end
        bot.drop.pickup({ TOKENS[batchLetter] })
        local ok, err = mergeUp(letter, quant)
        if not ok then return false, err end
        if score() > beforeScore then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                return false, TOKENS[letter]
                    .. " made no progress (stopping at "
                    .. count(letter) .. "/" .. quant .. ")"
            end
        end
    end
    print(LABEL .. ": " .. TOKENS[letter] .. " " .. quant .. " reached")
    return true
end

function M.main()
    local token = input("Token", "A")
    local quant = math.floor(tonumber(input("Quantity", "1")) or 1)
    local ok, err = M.farm(token, quant)
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not reached")
        return false
    end
    return true
end

if IS_MAIN then
    M.main()
end

return M
