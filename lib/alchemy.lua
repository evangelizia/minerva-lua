-- alchemy.lua: shared alchemy-table helpers, the Lua shape
-- of CoreFarms.AlchemyPacket. One mix is three packets the
-- engine does not model (alchStart, alchDone, alchError)
-- sent on room 1 by engine.send's crafting rule; answers
-- come back through bot.packet(). A mix takes sixteen
-- seconds, consumes one of each reagent and one Dragon
-- Runestone, and yields one item.
--
--   local Alchemy = require("lib.alchemy")
--   Alchemy.mix(reagent1Id, reagent2Id, rune, trait) -- true or false, why
--   Alchemy.ensureRunestones(quant)                  -- buy missing runestones
--   Alchemy.RUNE = { JERA = "Jera", FEHU = "Fehu", GEBO = "Gebo" }
--   Alchemy.TRAIT = { DAM = "Dam", END = "End", WIS = "Wis", ... }
--
-- bots/rep/alchemy.lua keeps its own copy of the mix for the
-- rep farm; this module is the generic one potion brewing
-- (bots/farm/potions.lua) drives, and both share the runestone
-- buying above.

local Shared = require("lib.shared")
local Voucher = require("lib.gold-voucher")

local M = {}

M.RUNESTONE = 7132

M.RUNE = { DRAGON = "Dragon", JERA = "Jera", URUZ = "Uruz", FEHU = "Fehu", GEBO = "Gebo" }

M.TRAIT = {
    DAM = "Dam", APW = "APw", LUC = "Luc", INT = "Int", SPW = "SPw",
    HOU = "hOu", HRE = "hRe", MRE = "mRe", END = "End", EVA = "Eva",
    STR = "Str", CRI = "Cri", DEX = "Dex", WIS = "Wis", HEA = "Hea",
}

local MIX_MS = 17000
local MIX_RETRIES = 2
local ANSWER_MS = 10000

-- Buys Dragon Runestones (Gold Voucher 100k at the Alchemy
-- Academy, shop 395) until at least quant are held.
function M.ensureRunestones(quant)
    local missing = quant - bot.inventory.count(M.RUNESTONE)
    if missing <= 0 then return true end
    local ok, err = Voucher.buy("100k", missing)
    if not ok then return false, err end
    if bot.inventory.count("Gold Voucher 100k") < missing
        and bot.inventory.count("Gold Voucher 100k", "bank") > 0 then
        local pulled, pullErr = Shared.withdrawBank("Gold Voucher 100k")
        if not pulled then return false, pullErr end
    end
    local bought, buyErr = bot.shop(395, "alchemyacademy")
        :buy("Dragon Runestone", missing)
    if not bought then
        return false, "could not buy Dragon Runestone: " .. tostring(buyErr)
    end
    if Shared.waitFor(M.RUNESTONE, quant, { timeout = 10000 }) then
        return true
    end
    return false, "Dragon Runestone did not arrive after buying"
end

-- One mix at the alchemy table. The caller stands in
-- alchemy with both reagents and a runestone held.
local function mixOnce(reagent1Id, reagent2Id, rune, trait)
    local after = bot.packetSeq()
    engine.send("crafting", "alchStart", reagent1Id, reagent2Id, rune, 1, trait)
    local started, startErr = bot.packet("alchStart", ANSWER_MS, after)
    if not started then return false, startErr end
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
    local done, doneErr = bot.packet("alchDone", ANSWER_MS, after)
    if not done then return false, doneErr end
    if done.ok ~= 1 then return false, "the mix was refused: " .. tostring(done.msg) end
    return true
end

function M.mix(reagent1Id, reagent2Id, rune, trait)
    local attempts = 0
    while true do
        local ok, err = mixOnce(reagent1Id, reagent2Id, rune, trait)
        if ok then return true end
        if attempts >= MIX_RETRIES
            or not tostring(err):lower():find("too quickly", 1, true) then
            return false, err
        end
        attempts = attempts + 1
        bot.wait(500)
    end
end

return M
