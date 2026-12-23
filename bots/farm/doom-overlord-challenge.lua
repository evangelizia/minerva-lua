--- name: Doom Overlord Challenge
--- keywords: doom overlord challenge, doom overlord, necrodungeon, necropolis dungeon, doomwood reputation
--- input[Quantity]: number, 1

-- Doom Overlord Challenge (normal), quest 2062 in necrodungeon:
-- accept, kill the Doom Overlord for its Doom Overlord Defeated
-- temp item, turn in for DoomWood reputation (2500) plus gold
-- and experience, repeat. Quantity is how many turn-ins to farm.
-- The Executivo variant (2063, members) is not covered here.
-- Fights with the equipped class; the Overlord is a 4-star boss
-- (666,666 HP, cannot be stunned), so bring a solo-capable
-- class — deaths revive back to the hunt cell via checkpoint.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "DoomOverlordChallenge"
local QUEST = 2062
local MAP = "necrodungeon"
local MONSTER = "Doom Overlord"
local TEMP_ITEM = "Doom Overlord Defeated"

local Shared = require("lib.shared")

local function farm(completions)
    completions = math.floor(tonumber(completions) or 1)
    if completions < 1 then completions = 1 end
    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. QUEST .. " did not load: " .. tostring(why)
    end
    bot.drop.add(TEMP_ITEM)
    local done = 0
    while done < completions do
        if not q.isAccepted() then
            local ok, err = q.accept()
            if not ok then
                if done > 0 then break end
                return false, "quest " .. QUEST .. " did not accept: "
                    .. tostring(err)
            end
        end
        local ok, err = Shared.huntMonster(MAP, MONSTER, TEMP_ITEM, 1,
            { quest = q, timeout = false })
        if not ok then
            return false, "hunt " .. TEMP_ITEM .. " failed: " .. tostring(err)
        end
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            return false, "quest " .. QUEST .. " turn-in failed: "
                .. tostring(turnErr)
        end
        done = done + 1
        print(LABEL .. ": challenge complete " .. done .. "/" .. completions
            .. " (DoomWood rep " .. (bot.faction("DoomWood").rank or 0) .. ")")
    end
    return true
end

function M.main(quant)
    if quant == nil and MINERVA.inputs then
        quant = tonumber(MINERVA.inputs["Quantity"])
    end
    local ok, err = farm(quant)
    if not ok then print(LABEL .. ": " .. tostring(err)) end
    return ok
end

M.farm = farm

if IS_MAIN then
    M.main()
end

return M
