--- name: Super-Fan Swag Token
--- keywords: super-fan swag token, swag token, token a, token b, token c, token d, collector, malorie, terrarium, collectorlab
--- select[Token]: A, B, C, D
--- input[Quantity]: number, 1

-- Super-Fan Swag Token farm, ported from CoreFarms.SwagTokenA
-- in refs/skua-scripts: accept the Collector token quests so
-- monsters drop tokens directly (members: any monster in
-- collectorlab r2 drops Token C while quests 1310/1312/1313/
-- 1314 are accepted; otherwise any monster in terrarium drops
-- Token D while 1304/1307 are accepted), then merge upward at
-- the Super Fan Token Shop (325 in collection): 10 D -> C,
-- 10 C -> B, 20 B -> A, with Skua's tier caps (C 500, B 200,
-- A 100). The selected Token input is the tier to end with;
-- Quantity is how many of it to hold in the bag.
-- Cross-checked live against shop 325's rows and QuestData
-- (8919-style itemsS merges): each buy grants one token per
-- merge. The daily Bugged by Rares! (1331) turn-in is not
-- farmed here; the monster-drop loop is the farm, as in Skua.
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
    for _, questId in ipairs(quests) do
        local q, err = Shared.acceptQuest(questId, { skip_once = true })
        if not q and err then
            print(LABEL .. ": quest " .. questId .. " did not accept: "
                .. tostring(err))
        end
    end
end

local function farmBatch(letter, batchTarget, memberFarm)
    bot.drop.add(TOKENS[letter])
    if memberFarm then
        return Shared.huntInCell("collectorlab", "r2", "Left", nil,
            TOKENS[letter], batchTarget, { timeout = false })
    end
    return Shared.huntInCell("terrarium", "Enter", "Spawn", nil,
        TOKENS[letter], batchTarget, { timeout = false })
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
    acceptTokenQuests(memberFarm)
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
        local hunted, huntErr = farmBatch(batchLetter, batchTarget, memberFarm)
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
