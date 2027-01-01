--- name: Soul Sand
--- keywords: soul sand, soulsand, legion, underworld, another one bites the dust, bone dust, dark token, dage's favor, vulcar, material
--- input[Quantity]: number, 50

-- Soul Sand, ported from Legion/LegionMaterials/SoulSand.cs.
-- Quest 7991 "Another One Bites the Dust!" (level 65) turns 333
-- Bone Dust, 400 Dage's Favor and 80 Dark Token into one Soul
-- Sand per round. The Dark Token farm needs the Seraphic War
-- questline, so it runs first. Reused: Seraphic War, Dage's Favor
-- (bots/farm/legion/dages-favor), the Dark Token farm in Legion
-- Fealty 3 (bots/class/legion-revenant/legion-fealty-3), and
-- Bone Dust in battleunderb. Fights with the equipped class.
-- M.farm(qty) is exported for other scripts.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local SeraphicWar = require("bots.story.legion.seraphic-war")
local DagesFavor = require("bots.farm.legion.dages-favor")
local Fealty3 = require("bots.class.legion-revenant.legion-fealty-3")

local ITEM = "Soul Sand"
local QUEST = 7991
local DEFAULT_QTY = 50
local MAX_QTY = 50
local BONE_DUST = "Bone Dust"
local FAVOR = "Dage's Favor"
local DARK_TOKEN = "Dark Token"
local PER_ROUND = 1

local function roundNeeds()
    return {
        { item = BONE_DUST, qty = 333 },
        { item = FAVOR, qty = 400 },
        { item = DARK_TOKEN, qty = 80 },
    }
end

local function ensureItem(item, need, hunt)
    local target = bot.inventory.count(item) + need
    if bot.inventory.count(item) >= target then return true end
    Shared.ensureBag(item, target)
    if bot.inventory.count(item) >= target then return true end
    local ok, err = hunt(target)
    if not ok then return false, item .. ": " .. tostring(err) end
    if bot.inventory.count(item) < target then
        return false, item .. " did not reach " .. target
            .. " (holding " .. bot.inventory.count(item) .. ")"
    end
    return true
end

local function runRound(q)
    local needs = roundNeeds()
    local ok, err = ensureItem(BONE_DUST, needs[1].qty, function(target)
        return Shared.huntInCell("battleunderb", "Enter", "Spawn", nil,
            BONE_DUST, target, { timeout = false, quest = q })
    end)
    if not ok then return false, err end
    local favorTarget = bot.inventory.count(FAVOR) + needs[2].qty
    ok, err = DagesFavor.farm(favorTarget)
    if not ok then return false, FAVOR .. ": " .. tostring(err) end
    local tokenTarget = bot.inventory.count(DARK_TOKEN) + needs[3].qty
    ok, err = Fealty3.darkToken(tokenTarget)
    if not ok then return false, DARK_TOKEN .. ": " .. tostring(err) end
    return true
end

function M.farm(qty)
    qty = math.floor(tonumber(qty) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    if qty > MAX_QTY then qty = MAX_QTY end
    if Shared.ensureBag(ITEM, qty) then return true end
    local ok, err = SeraphicWar.questline()
    if not ok then return false, "Seraphic War did not complete" end
    bot.drop.add({ ITEM, BONE_DUST, FAVOR, DARK_TOKEN })
    print("SoulSand: farming " .. qty .. " (holding "
        .. bot.inventory.count(ITEM) .. ")")
    while bot.inventory.count(ITEM) < qty do
        local q, acceptErr = Shared.acceptQuest(QUEST)
        if not q then
            return false, "quest " .. QUEST .. " did not accept: "
                .. tostring(acceptErr)
        end
        ok, err = runRound(q)
        if not ok then return false, err end
        local before = bot.inventory.count(ITEM)
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            return false, "quest " .. QUEST .. " turn-in failed: "
                .. tostring(turnErr)
        end
        if not Shared.waitFor(ITEM, before + PER_ROUND, { timeout = 5000 }) then
            return false, ITEM .. " did not arrive after the turn-in"
        end
        print("SoulSand: " .. bot.inventory.count(ITEM) .. "/" .. qty)
    end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    if qty > MAX_QTY then qty = MAX_QTY end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("SoulSand: already have " .. have .. "/" .. qty)
        return true
    end
    print("SoulSand: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("SoulSand: " .. tostring(err))
        return false
    end
    print("SoulSand: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
