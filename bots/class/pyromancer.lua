--- name: Pyromancer Class
--- keywords: pyromancer, class, tier 1, xancave, ruins of shurpu, shurpu blaze token, warlic
--- select[Rank up to 10]: Yes, No

-- Pyromancer class unlock, ported from CoreDailies.Pyromancer in
-- refs/skua-scripts (no longer a daily there): farm 84 Shurpu Blaze
-- Tokens off any monster in xancave r9, then buy the merge class
-- (item 12812) from Warlic's shop 447 in the Ruins of Shurpu, and
-- rank it to 10. Cross-checked against the wiki (tools/aqw-wiki:
-- Pyromancer (Class) (Merge), Pyromancer Shop): the merge row is
-- 84 tokens with no gold or AC cost, and the item's base level is
-- 30. Owning the merge class is what opens the Pyromancer Sigils
-- shop on the way to Blaze Binder (bots/class/blaze-binder); the AC
-- copy (item 12811) counts as owned too, as in Skua.
--
-- Reused instead of reimplemented: leveling to 30
-- (bots/farm/leveling) when below the item's base level, the
-- hunt-in-cell token farm (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class). Leftover tokens are sold after the
-- buy, as Skua sells them. Skua's EquipClass(Farm) swap for the
-- token hunt is not ported, as in the other class ports: fights
-- use the equipped class.
--
-- M.getPyromancer(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy. Blaze Binder passes
-- rankUp = false, since ownership alone opens the sigils shop.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local RankUp = require("bots.farm.rank-up-class")

local CLASS = "Pyromancer"
local MERGE_ITEM = 12812
local AC_ITEM = 12811
local SHOP = 447
local SHOP_MAP = "xancave"
local TOKEN = "Shurpu Blaze Token"
local TOKEN_QTY = 84
local TOKEN_CELL = "r9"
local TOKEN_PAD = "Down"
local BASE_LEVEL = 30

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(MERGE_ITEM) or bot.inventory.owns(AC_ITEM)
end

local function ensureTokens()
    if Shared.ensureBag(TOKEN, TOKEN_QTY) then return true end
    print("Pyromancer: hunting " .. TOKEN_QTY .. " Shurpu Blaze Tokens in xancave")
    local ok, err = Shared.huntInCell(SHOP_MAP, TOKEN_CELL, TOKEN_PAD, nil,
        TOKEN, TOKEN_QTY, { timeout = false })
    if not ok then return false, err end
    return true
end

local function buyClass()
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, SHOP_MAP):buyId(MERGE_ITEM, 1)
    end)
    if not called then
        return false, "shop " .. SHOP .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    local spent = 0
    while not bot.inventory.owns(MERGE_ITEM) and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(MERGE_ITEM) then
        return false, "the class did not arrive after buying it"
    end
    return true
end

function M.getPyromancer(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Pyromancer: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Pyromancer" }) then
            return false, "Pyromancer owned but rank 10 not reached"
        end
        return true
    end

    if (bot.player.level or 0) < BASE_LEVEL then
        if not Leveling.main(BASE_LEVEL) then
            return false, "level " .. BASE_LEVEL .. " not reached"
        end
    end

    local ok, err = ensureTokens()
    if not ok then return false, "Shurpu Blaze Token hunt: " .. tostring(err) end

    local bought, buyErr = buyClass()
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Pyromancer: acquired")

    local leftover = bot.inventory.count(TOKEN)
    if leftover > 0 then
        pcall(bot.inventory.sell, TOKEN, leftover)
    end

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Pyromancer" }) then
        return false, "Pyromancer acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getPyromancer

function M.main()
    local ok, err = M.getPyromancer({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Pyromancer: " .. tostring(err))
        print("Pyromancer: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
