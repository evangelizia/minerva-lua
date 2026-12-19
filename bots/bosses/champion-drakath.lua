--- name: Champion Drakath
--- keywords: boss, champion drakath, drakath, chaos avenger, champion of chaos
--- input[Kills]: number, 1

-- Champion Drakath (/championdrakath, locked zone: level 80+ and The
-- Final Showdown! complete): 20M HP, damage-amp stacks every 2M HP
-- lost, and a 20-second Summoning Meteor burst window at 2M HP. The
-- party prep phase stocks both potions, drinks a Potent Guard
-- pre-buff on every account and leaves Health slotted; the rules in
-- rules/champion-drakath.lua handle sustain, the meteor top-up and
-- tank Focus taunts. Quest 8300 is repeatable, so each kill is
-- accepted, hunted and turned in fresh. A death is a pause: the
-- checkpoint brings the account back to the boss cell.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local QUEST = 8300
local FINAL_SHOWDOWN = 3881

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function main()
    bot.combat.rules("Champion Drakath", "rules.champion-drakath")
    local ready, err = bot.party.prepare("Champion Drakath prep",
        "party.champion-drakath-prep", { timeout = 180000 })
    if not ready then
        error("Champion Drakath prep failed: " .. tostring(err))
    end

    if not bot.quest(FINAL_SHOWDOWN).isCompleted() then
        print("Champion Drakath: The Final Showdown! (3881) is not"
            .. " complete; the zone may be locked")
    end

    local kills = math.floor(tonumber(input("Kills", "1")) or 1)
    if kills < 1 then kills = 1 end

    bot.travel("championdrakath")
    bot.checkpoint()

    for count = 1, kills do
        local q, acceptErr = Shared.acceptQuest(QUEST)
        if not q then
            error("Champion Drakath: quest " .. QUEST
                .. " did not accept: " .. tostring(acceptErr))
        end
        local ok, huntErr = Shared.huntItem("championdrakath", {
            monster = "Champion Drakath",
            item = "Champion Drakath Defeated", qty = 1,
        }, { quest = q, timeout = false })
        if not ok then
            error("Champion Drakath: hunt failed: " .. tostring(huntErr))
        end
        local turned, turnErr = Shared.turnIn(q, {
            register_rewards = true,
        })
        if not turned then
            error("Champion Drakath: quest " .. QUEST
                .. " turn-in failed: " .. tostring(turnErr))
        end
        q.waitChain()
        print("champion-drakath", count, "killed")
    end
    return true
end

M.main = main

if IS_MAIN then
    main()
end

return M
