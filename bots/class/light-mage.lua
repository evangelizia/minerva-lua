--- name: LightMage Class
--- keywords: lightmage, class, celestial realm, lightcaster
--- select[Rank up to 10]: Yes, No
--- select[Spend ACs]: No, Yes

-- LightMage class unlock, ported from Other/Classes/LightMage.cs
-- (GetLM): buy the Evolved LightCaster armor (shop 1353), which opens
-- the LightMage Class Token A shop (1613, 0 gold), then merge the class
-- in shop 1612 from the token. The armor costs 1000 AdventureCoins, so
-- buying it needs an explicit opts.coins = true (the Spend ACs input);
-- without it this refuses before anything is spent.
--
-- M.getLightMage(opts) is exported for scripts that need the class;
-- opts.rankUp (default true) ranks it to 10 after merging, and also
-- ranks an already-owned copy. opts.coins (default false) allows the
-- armor purchase.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")

local CLASS = "LightMage"
local MAP = "celestialrealm"
local ARMOR = "Evolved LightCaster"
local ARMOR_SHOP = 1353
local ARMOR_COST = 1000
local TOKEN = "LightMage Class Token A"
local TOKEN_SHOP = 1613
local MERGE_SHOP = 1612
local MERGE_ROW = 4885

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned(name)
    return bot.inventory.owns(name)
end

function M.getLightMage(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned(CLASS) then
        print("LightMage: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "LightMage" }) then
            return false, "LightMage owned but rank 10 not reached"
        end
        return true
    end

    if not owned(ARMOR) then
        local coins = engine.player.coins or 0
        if opts.coins ~= true then
            return false, ARMOR .. " costs " .. ARMOR_COST
                .. " AdventureCoins and is how the LightMage token shop"
                .. " opens; pass { coins = true } to buy it (have "
                .. coins .. ")"
        end
        if coins < ARMOR_COST then
            return false, "need " .. ARMOR_COST .. " AdventureCoins for "
                .. ARMOR .. ", have " .. coins
        end
        local bought, buyErr = bot.shop(ARMOR_SHOP, MAP):buy(ARMOR, 1,
            { coins = true })
        if not bought then
            return false, "could not buy " .. ARMOR .. ": " .. tostring(buyErr)
        end
        if not Shared.waitFor(ARMOR, 1, { timeout = 5000 }) then
            return false, ARMOR .. " did not arrive after buying it"
        end
        print("LightMage: Evolved LightCaster acquired")
    end

    if bot.inventory.count(TOKEN) < 1 then
        local bought, buyErr = Shared.buyAndWait(TOKEN_SHOP, MAP, TOKEN, 1)
        if not bought then
            return false, "could not buy " .. TOKEN .. ": " .. tostring(buyErr)
        end
    end

    local merged, mergeErr = bot.shop(MERGE_SHOP, MAP):buyShopItemId(MERGE_ROW, 1)
    if not merged then
        return false, "could not merge LightMage: " .. tostring(mergeErr)
    end
    if not Shared.waitFor(CLASS, 1, { timeout = 5000 }) then
        return false, "LightMage did not arrive after merging"
    end
    print("LightMage: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "LightMage" }) then
        return false, "LightMage acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getLightMage

function M.main()
    local ok, err = M.getLightMage({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
        coins = input("Spend ACs", "No") == "Yes",
    })
    if not ok then
        print("LightMage: " .. tostring(err))
        print("LightMage: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
