--- name: Void Highlord (Class)
--- keywords: void highlord, vhl, class, nation, nulgath, roentgenium, void crystal, void crystal a, void crystal b, tercessuinotlim
--- select[Rank up to 10]: Yes, No
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90

-- Void Highlord class unlock, ported from CoreVHL.GetVHL in
-- refs/skua-scripts: farm 15 Roentgenium of Nulgath (quest 5660), farm
-- Void Crystal A and B, then buy the class (item 38259) from shop 1355
-- in Tercessuinotlim and rank it to 10. Farming the Roentgeniums first
-- also banks the 20 Unidentified 10 each turn-in pays toward Crystal A.
-- The skill rotation itself is skills/voidhighlord.json.
--
-- Both farms can stop for the day on Elders' Blood (1 a day from daily
-- 802): M.getVoidHighlord answers false with a third value of true then,
-- and M.main reports the partial progress as a normal stopping point.
-- Re-running tomorrow resumes from the bag and bank.
--
-- M.getVoidHighlord(opts) is exported on its own; opts.boss is a Relic
-- of Chaos boss name for the Supplies spins, and opts.rankUp (default
-- true) ranks the new class to 10 after buying it.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")
local Crystals = require("bots.farm.nation.void-crystals")
local Roentgenium = require("bots.farm.nation.roentgenium-of-nulgath")

local CLASS = "Void Highlord"
local CLASS_ITEM = 38259
local CLASS_SHOP = 1355
local CLASS_MAP = "tercessuinotlim"
local ROENTGENIUM_QTY = 15
local RANK_10_CP = 302500

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function buyClass()
    local called, bought, err = pcall(function()
        return bot.shop(CLASS_SHOP, CLASS_MAP):buyId(CLASS_ITEM)
    end)
    if not called then
        print("Void Highlord: shop " .. CLASS_SHOP .. " failed: "
            .. tostring(bought))
        return false
    end
    if not bought then
        print("Void Highlord: could not buy the class: " .. tostring(err))
        return false
    end
    local spent = 0
    while not bot.inventory.owns(CLASS_ITEM) and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(CLASS_ITEM) then
        print("Void Highlord: the class did not arrive after buying it")
        return false
    end
    return true
end

-- Class points to rank 10 at icestormunder, the loop ArchPaladin and
-- Dragonslayer General use for their classes.
local function rankUpClass()
    Shared.withdrawBank(CLASS)
    if not bot.inventory.owns(CLASS) then
        print("Void Highlord: " .. CLASS .. " is not owned")
        return false
    end
    local equipped, equipErr = Class.equipClass(CLASS)
    if not equipped then
        print("Void Highlord: " .. tostring(equipErr))
        return false
    end
    if (bot.player.cp or 0) >= RANK_10_CP then
        print("Void Highlord: already rank 10")
        return true
    end
    print("Void Highlord: ranking to 10 (" .. tostring(bot.player.cp or 0)
        .. "/" .. RANK_10_CP .. ")")
    local arrived = bot.travel("icestormunder", "r2", "Top")
    if arrived == false then
        print("Void Highlord: could not reach icestormunder")
        return false
    end
    bot.checkpoint()
    while (bot.player.cp or 0) < RANK_10_CP do
        if not bot.inArea("icestormunder") or bot.cell() ~= "r2" then
            bot.travel("icestormunder", "r2", "Top")
            bot.checkpoint()
        end
        local result = bot.kill(function() return true end,
            { timeout = 120000 })
        if result ~= "killed" then bot.wait(500) end
    end
    bot.checkpoint(nil)
    print("Void Highlord: reached rank 10")
    return true
end

function M.getVoidHighlord(opts)
    opts = opts or {}
    if opts.rankUp == nil then opts.rankUp = true end
    local boss = opts.boss or "Escherion"

    if bot.inventory.owns(CLASS_ITEM) then
        print("Void Highlord: already owned")
        return true
    end

    local ok, err, capped = Roentgenium.farm(ROENTGENIUM_QTY,
        { boss = boss })
    if not ok then
        return false, "Roentgenium farm: " .. tostring(err), capped
    end

    ok, err, capped = Crystals.farmCrystals({ boss = boss })
    if not ok then
        return false, "Void Crystals: " .. tostring(err), capped
    end

    Shared.ensureBag("Roentgenium of Nulgath", ROENTGENIUM_QTY)
    Shared.ensureBag("Void Crystal A", 1)
    Shared.ensureBag("Void Crystal B", 1)
    if bot.inventory.count("Roentgenium of Nulgath") < ROENTGENIUM_QTY
        or bot.inventory.count("Void Crystal A") < 1
        or bot.inventory.count("Void Crystal B") < 1 then
        return false, "shop requirements not in the bag (Roentgenium "
            .. bot.inventory.count("Roentgenium of Nulgath") .. "/"
            .. ROENTGENIUM_QTY .. ", Void Crystal A "
            .. bot.inventory.count("Void Crystal A") .. "/1"
            .. ", Void Crystal B "
            .. bot.inventory.count("Void Crystal B") .. "/1)"
    end

    if not buyClass() then
        return false, "Void Highlord not acquired"
    end
    print("Void Highlord: acquired")

    if opts.rankUp and not rankUpClass() then
        return false, "Void Highlord acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getVoidHighlord

function M.main()
    local ok, err, capped = M.getVoidHighlord({
        boss = input("Relic of Chaos boss", "Escherion"),
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Void Highlord: " .. tostring(err))
        return capped == true
    end
    return true
end

if IS_MAIN then
    M.main()
end

return M
