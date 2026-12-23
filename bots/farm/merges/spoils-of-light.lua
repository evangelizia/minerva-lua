--- name: Spoils of Light Merge
--- keywords: spoils of light, merge, lightguardwar, inquisitor of the light, medal of light, citadel crusader
--- select[Item]: Crusader of the Light, Furred Cape of the Light, Runed Crusader Morph, Runed Crusader Locks, High Crusader, High Crusader Morph, High Crusader Locks, High Crusader Light Blade, Blade + Ruff of the Light, Inquisitor of the Light, Inquisitor's Helm of the Light, Inquisitor's Locks of the Light, Inquisitor's Bright Blade
--- input[Quantity]: number, 1

-- Spoils of Light merge shop (1643 in lightguardwar), a
-- port of Other/MergeShops/SpoilsofLightMerge.cs. Costs
-- come from the shop row at runtime through lib.merge. The
-- eight cost items are reward choices of the Lightguard
-- medal quests. Each medal has sibling quests rewarding
-- it (Medal of Light from 6560/6561, Medal of Honor from
-- 6562/6563, Medal of Justice from 6566), and Skua
-- registers all of them before hunting Citadel Crusaders
-- so one hunt fills every accepted quest's turn-in at
-- once; here both siblings are accepted together (primary
-- last, so its party session is the active one), the hunt
-- runs on the primary's item, and every ready sibling
-- turns in picking the medal. A sibling that refuses to
-- accept (not unlocked yet) is skipped with a log line
-- while the primary still farms alone.
-- "Ruff, Blade and Cape of the Light" is absent from the Item
-- select: select lists split on commas, so the name cannot be
-- offered there (module.buy by name still works).

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

-- modes: { { id, item, qty }, ... } with the primary (the
-- hunted item) first. Siblings are accepted before it so
-- the primary's session nests outermost-last for the hunt.
local function medalFarm(modes)
    return function(item, quant)
        local function owned()
            return bot.inventory.count(item)
                + bot.inventory.count(item, "house")
        end
        if owned() >= quant then return true end
        bot.drop.add(item)
        while owned() < quant do
            local accepted = {}
            for index = #modes, 1, -1 do
                local mode = modes[index]
                local q, err = Shared.acceptQuest(mode.id)
                if not q then
                    if index == 1 then
                        print("SpoilsOfLightMerge: quest " .. mode.id
                            .. " did not accept: " .. tostring(err))
                        return false
                    end
                    print("SpoilsOfLightMerge: sibling quest " .. mode.id
                        .. " did not accept (" .. tostring(err)
                        .. "), farming without it")
                else
                    accepted[#accepted + 1] = { mode = mode, q = q }
                end
            end
            local primary = nil
            for _, entry in ipairs(accepted) do
                if entry.mode.id == modes[1].id then primary = entry end
            end
            if not primary then return false end
            local ok, huntErr = Shared.huntMonster("lightguardwar",
                "Citadel Crusader", modes[1].item, modes[1].qty,
                { timeout = false, quest = primary.q })
            if not ok then
                print("SpoilsOfLightMerge: hunt " .. modes[1].item
                    .. " failed: " .. tostring(huntErr))
                return false
            end
            local turnedAny = false
            -- Primary first: it was accepted last, so its party
            -- session is innermost and hands back to the sibling
            -- session when it turns in.
            for index = #accepted, 1, -1 do
                local entry = accepted[index]
                if entry.q.isReady() then
                    local turned, turnErr = Shared.turnIn(entry.q, {
                        register_rewards = true, choice = item })
                    if not turned then
                        print("SpoilsOfLightMerge: quest " .. entry.mode.id
                            .. " turn-in failed: " .. tostring(turnErr))
                        return false
                    end
                    entry.q.waitChain()
                    turnedAny = true
                end
            end
            if not turnedAny then
                print("SpoilsOfLightMerge: no medal quest ready after "
                    .. "hunting " .. modes[1].item)
                return false
            end
        end
        return true
    end
end

local LIGHT_QUEST = { kind = "farm",
    farm = medalFarm({
        { id = 6560, item = "Lightguard Medals", qty = 5 },
        { id = 6561, item = "Mega Lightguard Medals", qty = 3 },
    }) }

local Merge = require("lib.merge").create({
    label = "Spoils of Light Merge",
    shop = 1643,
    map = "lightguardwar",
    defaultItem = "Inquisitor of the Light",
    ingredients = {
        ["Apprentice of the Light"] = LIGHT_QUEST,
        ["Furred Ruff of the Light"] = LIGHT_QUEST,
        ["Apprentice of the Light Hair"] = LIGHT_QUEST,
        ["Apprentice of the Light Locks"] = LIGHT_QUEST,
        ["Citadel's Light Blade"] = LIGHT_QUEST,
        ["Medal of Light"] = LIGHT_QUEST,
        ["Medal of Honor"] = { kind = "farm",
            farm = medalFarm({
                { id = 6562, item = "Bone Marrow", qty = 3 },
                { id = 6563, item = "Arcane Ooze", qty = 5 },
            }) },
        ["Medal of Justice"] = { kind = "farm",
            farm = medalFarm({
                { id = 6566, item = "Gunpowder", qty = 3 },
            }) },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
