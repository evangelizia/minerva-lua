--- name: Fire Avatar Merge
--- keywords: fire avatar, fireavatar, merge, avatar tyndarius, tyndarius, infernal flame pyromancer, fire avatar's favor, favor, insignia
--- select[Item]: Infernal Flame Pyromancer, Infernal Flame Khopesh, Onslaught Knight's Blade, Embersea Overlord, Onslaught Knight (Armor), Embersea King's Crown, Embersea King's Crown + Morph, Embersea Overlord's Crown, Embersea Queen's Crown, Embersea Queen's Crown + Morph, Infernal Flame Hood, Infernal Flame Horns, Onslaught Knight's Helm, Embersea Overlord's Cape, Infernal Claws + Runes, Infernal Flame Claws, Infernal Flame Runes, Onslaught Knight's Cloak, Everlight Flame
--- input[Quantity]: number, 1

-- Fire Avatar merge shop (2038 in fireavatar). There is no merge
-- script for this shop in the Skua scripts, only its ingredient
-- farm (Other/FireAvatarFavorFarm.cs), so the rows are bought
-- through lib.merge with both costs taught: Fire Avatar's Favor
-- through Avatar's Rage (8244), and Avatar Tyndarius Insignia
-- through the Ultra Avatar Tyndarius daily (8245, two a day --
-- a shortfall stops with the days remaining instead of buying).
-- The Infernal Flame Horns and Infernal Claws + Runes rows
-- merge through this shop's own Hood/Claws/Runes rows first.
-- Quest 8244 sits at the end of the Tyndarius chain (slot 412),
-- so the story has to be unlocked first. Fights with the
-- equipped class, so bring a solo-capable class for the bosses.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")

local FAVOR_ID = 62876
local INSIGNIA_ID = 62880
local INSIGNIA_ITEM = "Avatar Tyndarius Insignia"
local INSIGNIA_PER_DAY = 2

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function insigniaFarm(item, quant)
    quant = quant or 20
    bot.drop.add(item)
    while owned(item) < quant do
        Shared.withdrawBank(item)
        if owned(item) >= quant then break end
        local q, err = Shared.acceptQuest(8245)
        if not q then
            local missing = quant - owned(item)
            local days = math.ceil(missing / INSIGNIA_PER_DAY)
            print("FireAvatarMerge: quest 8245 did not accept: "
                .. tostring(err) .. " (holding " .. owned(item)
                .. "/" .. quant .. "; the daily is done, about "
                .. days .. " more day(s))")
            return false
        end
        local ok, huntErr = Shared.huntMonster("fireavatar",
            "Ultra Avatar Tyndarius", "Ultra Avatar Tyndarius Defeated",
            1, { timeout = false, quest = q })
        if not ok then
            print("FireAvatarMerge: hunt for " .. item .. " failed: "
                .. tostring(huntErr))
            return false
        end
        local before = bot.inventory.count(item)
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            print("FireAvatarMerge: quest 8245 turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        if not Shared.waitFor(item, before + INSIGNIA_PER_DAY,
            { timeout = 5000 }) then
            print("FireAvatarMerge: " .. item
                .. " did not arrive after turn-in")
            return false
        end
        print("FireAvatarMerge: " .. item .. " " .. owned(item)
            .. "/" .. quant)
    end
    return true
end

local M = require("lib.merge").create({
    label = "Fire Avatar Merge",
    shop = 2038,
    map = "fireavatar",
    defaultItem = "Infernal Flame Pyromancer",
    ingredients = {
        [FAVOR_ID] = { item = "Fire Avatar's Favor", kind = "quest", quest = 8244,
            lockedHint = "complete the Tyndarius story first",
            registerDrops = "item", needs = {
            { item = "Onslaught Defeated", qty = 6, map = "fireavatar", cell = "r4", pad = "Right" },
            { item = "Elemental Defeated", qty = 6, map = "fireavatar", cell = "r6", pad = "Left" },
        } },
        [INSIGNIA_ID] = { item = INSIGNIA_ITEM, kind = "farm",
            farm = insigniaFarm },
    },
})

function M.farmFavor(quant)
    return M.farmIngredient(FAVOR_ID, quant or 300)
end

function M.farmInsignia(quant)
    return M.farmIngredient(INSIGNIA_ID, quant or 20)
end

if IS_MAIN then
    M.main()
end

return M
