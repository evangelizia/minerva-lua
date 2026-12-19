-- sdka.lua: Dark Spirit Orb farming, ported from CoreSDKA.Penny,
-- CoreSDKA.DSO and CoreSDKA.FarmDSO in refs/skua-scripts/Evil/SDKA.
--
--   local SDKA = require("lib.sdka")
--   SDKA.farmDSO(qty, method)  -- method "dark" farms quest 2065,
--                              -- anything else A Penny for Your
--                              -- Foughts (2089)
--   SDKA.pennyOrbs(qty)        -- quest 2089 loop
--   SDKA.darkOrbs(qty)         -- quest 2065 loop
--
-- Penny (2089): sell held DoomCoins first (a stale stack sticks
-- the quest counter), then per turn-in hunt 20 DoomCoin off
-- Shelleton in maul r7 and turn in for 5 Dark Spirit Orbs.
-- Dark (2065): Shadow Creeper Enchant (bludrut2), Shadow Serpent
-- Scythe (bludrut4) and 6 Shadow Whiskers (ruins) a turn-in; the
-- turn-in pays Dark Energy, and at 5,000 Dark Energy the Doom
-- Merge (necropolis 423) buys Dark Spirit Orbs in stacks of 100.
--
-- No Hard Core Metals unlock runs here: Skua's Penny calls it,
-- but the unlock chain itself needs these farms (2089 in the
-- chain, DSO for 2090), so Minerva's port dropped the call. A
-- locked quest surfaces as the accept failure instead. Counts
-- are bag only, and fights use the equipped class (no EquipClass
-- swaps, as in the other ports).

local Shared = require("lib.shared")

local M = {}

local DSO = "Dark Spirit Orb"
local DARK_ENERGY = "Dark Energy"
local DOOM_SHOP = 423
local DOOM_MAP = "necropolis"
local DEFAULT_QTY = 10500

local function have(item, qty)
    return bot.inventory.count(item) >= (qty or 1)
end

local function huntStep(step)
    print("SDKA: hunting " .. tostring(step.item)
        .. " x" .. (step.qty or 1) .. " in " .. tostring(step.map)
        .. " (" .. bot.inventory.count(step.item) .. "/" .. (step.qty or 1) .. ")")
    local ok, err = Shared.huntMonster(step.map, step.monster, step.item,
        step.qty or 1, { timeout = false })
    if not ok then return false, err end
    return true
end

local function runHunts(steps)
    for _, step in ipairs(steps) do
        local ok, err = huntStep(step)
        if not ok then return false, err end
    end
    return true
end

function M.pennyOrbs(quant)
    quant = quant or DEFAULT_QTY
    if have(DSO, quant) then return true end
    -- A stale DoomCoin stack sticks the quest counter, so sell
    -- held DoomCoins before starting (Skua does the same).
    pcall(function()
        local held = bot.inventory.count("DoomCoin")
        if held > 0 then
            bot.shop(276, "doomwood"):open()
            bot.inventory.sell("DoomCoin", held)
        end
    end)
    bot.drop.add(DSO)
    bot.drop.add("DoomCoin")
    print("SDKA: Dark Spirit Orbs via "
        .. "A Penny for Your Foughts (2089) to " .. quant)
    return Shared.cycleQuest(2089, DSO, quant, nil, function()
        local q = bot.quest(2089)
        local target = bot.inventory.count("DoomCoin") + 20
        local ok, err = Shared.huntInCell("maul", "r7", "Left", "Shelleton",
            "DoomCoin", target, { timeout = false, quest = q })
        if not ok then return false, err end
        return true
    end)
end

function M.darkOrbs(quant)
    quant = quant or DEFAULT_QTY
    print("SDKA: Dark Spirit Orbs via "
        .. "Dark Spirit Orbs (2065) to " .. quant)
    bot.drop.add(DSO)
    bot.drop.add(DARK_ENERGY)
    while not have(DSO, quant) do
        local q, acceptErr = Shared.acceptQuest(2065)
        if not q then
            return false, "quest 2065 did not accept: "
                .. tostring(acceptErr)
        end
        local before = bot.inventory.count(DSO) + bot.inventory.count(DARK_ENERGY)
        local ok, err = runHunts({
            { map = "bludrut2", monster = "Shadow Creeper",
                item = "Shadow Creeper Enchant", qty = 1 },
            { map = "bludrut4", monster = "Shadow Serpent",
                item = "Shadow Serpent Scythe", qty = 1 },
            { map = "ruins", monster = "Dark Witch",
                item = "Shadow Whiskers", qty = 6 },
        })
        if not ok then return false, err end
        if q.isReady() then
            local turned, turnErr = Shared.turnIn(q,
                { register_rewards = true })
            if not turned then
                return false, "quest 2065 turn-in failed: "
                    .. tostring(turnErr)
            end
        end
        local boughtDso = false
        if have(DARK_ENERGY, 5000) and not have(DSO, quant) then
            local bought, buyErr = Shared.buyAndWait(DOOM_SHOP, DOOM_MAP, DSO, 100)
            if not bought then return false, buyErr end
            boughtDso = true
        end
        if not boughtDso
            and bot.inventory.count(DSO) + bot.inventory.count(DARK_ENERGY) <= before
            and not have(DSO, quant) then
            return false, "Dark Spirit Orbs (2065) made no progress at "
                .. bot.inventory.count(DSO) .. "/" .. quant
        end
    end
    return true
end

function M.farmDSO(quant, method)
    quant = quant or DEFAULT_QTY
    if have(DSO, quant) then return true end
    if method == "dark" then return M.darkOrbs(quant) end
    return M.pennyOrbs(quant)
end

M.farm = M.farmDSO

return M
