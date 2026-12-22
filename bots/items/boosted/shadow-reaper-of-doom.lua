--- name: ShadowReaper Of Doom
--- keywords: shadowreaper of doom, shadowreaper, mirror realm token, undead paladin token, mirror portal, verus doomknight

-- ShadowReaper Of Doom, ported from
-- Other/Weapons/ShadowReaperOfDoom.cs (SRoD.ShadowReaperOfDoom)
-- in refs/skua-scripts: the Xiang chapter (13 Lords of Chaos),
-- 300 Mirror Realm Tokens off mirrorportal's first placement,
-- an Undead Paladin Token off Undead Artix in overworld, then
-- the merge buy at shop 618. Cross-checked against the wiki
-- (tools/aqw-wiki: ShadowReaper Of Doom): the merge is Mirror
-- Realm Token x300 + Undead Paladin Token x1, base level 45.
-- The dual-wield alternate recipe is not ported. Verus
-- DoomKnight's Necrotic Blade quest (9414) consumes this item.
--
-- Reused instead of reimplemented: the Xiang chapter
-- (bots/story/chaos-lords/11-xiang), leveling to 45
-- (bots/farm/leveling) when below the item's base level, and
-- the merge buy (lib/shared). Skua's EquipClass(Solo) swap for
-- the Mirror Realm Token hunt is not ported: fights use the
-- equipped class.
--
-- M.getShadowReaperOfDoom() is exported for Verus DoomKnight.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local Xiang = require("bots.story.chaos-lords.11-xiang")

local ITEM = "ShadowReaper Of Doom"
local SHOP = 618
local SHOP_MAP = "overworld"
local MIRROR_TOKEN = "Mirror Realm Token"
local MIRROR_QTY = 300
local PALADIN_TOKEN = "Undead Paladin Token"
local BASE_LEVEL = 45

local function huntMirrorTokens()
    if Shared.ensureBag(MIRROR_TOKEN, MIRROR_QTY) then return true end
    local arrived = bot.travel("mirrorportal")
    if arrived == false then
        return false, "could not join mirrorportal"
    end
    local cell
    for monMapId, row in pairs(engine.placements()) do
        if monMapId == 1 and row.cell then cell = row.cell break end
    end
    if not cell then
        return false, "no MonMapID 1 placement in mirrorportal"
    end
    local ok, err = Shared.huntInCell("mirrorportal", cell, nil, 1,
        MIRROR_TOKEN, MIRROR_QTY, { timeout = false })
    if not ok then return false, err end
    return Shared.ensureBag(MIRROR_TOKEN, MIRROR_QTY)
end

local function getShadowReaperOfDoom()
    if bot.inventory.owns(ITEM) then
        print("ShadowReaperOfDoom: already owned")
        return true
    end
    local called, result, callErr = pcall(Xiang.main)
    if not called then
        return false, "Xiang story: " .. tostring(result)
    end
    if result == false then
        return false, "Xiang story: " .. tostring(callErr)
    end
    if (bot.player.level or 0) < BASE_LEVEL then
        if not Leveling.main(BASE_LEVEL) then
            return false, "level " .. BASE_LEVEL .. " not reached"
        end
    end
    local ok, err = huntMirrorTokens()
    if not ok then return false, err end
    ok, err = Shared.huntInCell(SHOP_MAP, "boss1", "Left", "Undead Artix",
        PALADIN_TOKEN, 1, { timeout = false })
    if not ok then return false, err end
    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, ITEM, 1)
    if not bought then
        return false, "could not buy the item: " .. tostring(buyErr)
    end
    if not bot.inventory.owns(ITEM) then
        return false, "the item did not arrive after buying it"
    end
    print("ShadowReaperOfDoom: acquired")
    return true
end

M.getShadowReaperOfDoom = getShadowReaperOfDoom
M.acquire = getShadowReaperOfDoom

function M.main()
    local ok, err = getShadowReaperOfDoom()
    if not ok then
        print("ShadowReaperOfDoom: " .. tostring(err))
        print("ShadowReaperOfDoom: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
