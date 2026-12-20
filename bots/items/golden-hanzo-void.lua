--- name: Golden Hanzo Void
--- keywords: golden hanzo void, ghv, hanzo, evilwarnul, nulgath demands work

-- Golden Hanzo Void, ported from Nation/Various/
-- GoldenHanzoVoid.cs: stock the shop 456 (evilwarnul) row --
-- 50 Nulgath's Approval hunted in evilwarnul (Archfiend's Favor
-- drops and is picked up along the way), 45 Tainted Gem and 75
-- Diamond of Nulgath through Supplies, 45 Dark Crystal Shard
-- through the Assistant, one non-member Voucher of Nulgath --
-- then buy item 27843. Nulgath Demands Work turns one in per
-- cycle, so callers keep a bag copy ready with ensureBag.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "GoldenHanzoVoid"
local ITEM = "Golden Hanzo Void"
local ITEM_ID = 27843
local SHOP = 456
local SHOP_MAP = "evilwarnul"

local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Assistant = require("bots.farm.nation.the-assistant")

local function acquire(boss)
    if bot.inventory.owns(ITEM) then
        print(LABEL .. ": already owned")
        return true
    end
    boss = boss or "Escherion"

    if bot.inventory.count("Nulgath's Approval") < 50 then
        bot.drop.add({ "Nulgath's Approval", "Archfiend's Favor" })
        print(LABEL .. ": farming 50 Nulgath's Approval in evilwarnul r9")
        local ok, err = Shared.huntInCell("evilwarnul", "r9", "Left", nil,
            "Nulgath's Approval", 50, { timeout = false })
        if not ok then
            return false, "Nulgath's Approval hunt failed: "
                .. tostring(err)
        end
    end

    local ok, err = Supplies.ensureMaterial("Tainted Gem", 45, boss)
    if not ok then return false, err end
    ok, err = Assistant.spinFor("Dark Crystal Shard", 45, {})
    if not ok then return false, err end
    ok, err = Supplies.ensureMaterial("Diamond of Nulgath", 75, boss)
    if not ok then return false, err end
    ok, err = Supplies.ensureMaterial("Voucher of Nulgath (non-mem)", 1, boss)
    if not ok then return false, err end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, ITEM_ID)
    if not bought then
        return false, ITEM .. " buy failed: " .. tostring(buyErr)
    end
    if not bot.inventory.owns(ITEM) then
        return false, ITEM .. " did not arrive after buying it"
    end
    print(LABEL .. ": acquired")
    return true
end

M.getGoldenHanzoVoid = acquire
M.acquire = acquire

function M.main()
    local ok, err = acquire()
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
