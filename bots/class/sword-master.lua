--- name: SwordMaster Class
--- keywords: swordmaster, sword master, class, legion token, undead legion merge, underworld, meditation, yami no ronin
--- select[Rank up to 10]: Yes, No

-- SwordMaster class unlock, ported from Legion/SwordMaster.cs
-- (GetSwordMaster) in refs/skua-scripts: farm 2,000 Legion
-- Tokens and buy the merge class (item 53837) from shop 238 in
-- the underworld, then rank it to 10. Cross-checked against the
-- wiki (tools/aqw-wiki: SwordMaster (Class) (Merge)): the merge
-- row is Legion Token x2,000 in the Undead Legion Merge shop.
-- The AC copy (item 53836) counts as owned too, as Yami no
-- Ronin's Meditation quests treat the two variants side by side.
--
-- Reused instead of reimplemented: the Legion Token farm
-- (bots/farm/legion/legion-token, which joins the Legion first), the
-- merge buy (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class). Skua enhances the class Lucky
-- before ranking; there is no Lua enhance verb, so that step is
-- not ported.
--
-- M.getSwordMaster(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy. Yami no Ronin's
-- Meditation fallback (quest 7414) farms this class when the
-- account owns neither BladeMaster nor the AC SwordMaster.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local LegionToken = require("bots.farm.legion.legion-token")
local RankUp = require("bots.farm.rank-up-class")

local CLASS = "SwordMaster"
local MERGE_ITEM = 53837
local AC_ITEM = 53836
local SHOP = 238
local SHOP_MAP = "underworld"
local TOKEN_QTY = 2000

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(MERGE_ITEM) or bot.inventory.owns(AC_ITEM)
end

function M.getSwordMaster(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("SwordMaster: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "SwordMaster" }) then
            return false, "SwordMaster owned but rank 10 not reached"
        end
        return true
    end

    if not LegionToken.main(TOKEN_QTY) then
        return false, "Legion Token " .. TOKEN_QTY .. " not reached"
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, MERGE_ITEM, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("SwordMaster: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "SwordMaster" }) then
        return false, "SwordMaster acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getSwordMaster

function M.main()
    local ok, err = M.getSwordMaster({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("SwordMaster: " .. tostring(err))
        print("SwordMaster: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
