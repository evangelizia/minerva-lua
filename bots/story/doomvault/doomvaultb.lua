--- name: DoomVault B Story
--- keywords: doomvaultb, doom vault b, story, grim underdungeon, raxgore

-- DoomVault (B) story, ported from Story/DoomVaultB.cs: the A story runs
-- first (through quest 3008), the Troll Bridge achievement is granted so
-- DoomVault B opens, then quests 2972-3004 (chain slot 127) are fought
-- through doomvaultb by monster name, ending with Undead Raxgore in r26.
-- opts.through ends the run at that quest. Hunts never time out.

local IS_MAIN = bot.isMain()

local M = {}
local MAP = "doomvaultb"
local A_FINAL_QUEST = 3008
local FULL_STORY_QUEST = 3004

local DoomVaultA = require("bots.story.doomvault.doomvault")
local Shared = require("lib.shared")

local STEPS = {
    { id = 2972, monster = "Grimmer Soldier", item = "Grimmer Soldiers Slain", qty = 8 },
    { id = 2973, monster = "Grimmer Fighter", item = "Grimmer Fighters Slain", qty = 10 },
    { id = 2975, monster = "Grimmer Lich", item = "Grimmer Lich Slain", qty = 13 },
    { id = 2976, monster = "Weeping Spyball", item = "Weeping Spyballs Slain", qty = 30 },
    { id = 2977, monster = "Grimmer Ectomancer", item = "Grimmer Ectomancers Slain", qty = 8 },
    { id = 2978, monster = "Grimmer Shelleton", item = "Grim Key", qty = 1 },
    { id = 2979, monster = "Grimmer Fighter", item = "Grimmer Fighters Slain", qty = 9 },
    { id = 2980, monster = "Grimmer Fire Mage", item = "Grimmer Fire Mages Slain", qty = 13 },
    { id = 2984, monster = "Grimmer Lich", item = "Grimmer Lich Slain", qty = 6 },
    { id = 2985, monster = "Weeping Spyball", item = "Weeping Spyballs Slain", qty = 15 },
    { id = 2986, monster = "Grimmer Fighter", item = "Grimmer Fighters Slain", qty = 10 },
    { id = 2987, monster = "Grimmer Lich", item = "Grimmer Lich Slain", qty = 13 },
    { id = 2988, monster = "Grimmer Fighter", item = "Grimmer Fighters Slain", qty = 10 },
    { id = 2989, monster = "Weeping Spyball", item = "Weeping Spyballs Slain", qty = 35 },
    { id = 2990 },
    { id = 2991, monster = "Grimmer Shelleton", item = "Grimmer Shelleton Slain", qty = 10 },
    { id = 2992, monster = "Grimmer Soldier", item = "Grimmer Soldiers Slain", qty = 8 },
    { id = 2993, monster = "Grimmer Lich", item = "Grimmer Lich Slain", qty = 6 },
    { id = 2994, monster = "Grimmer Lich", item = "Grimmer Lich Slain", qty = 13 },
    { id = 2995 },
    { id = 2996, monster = "Grimmer Fire Mage", item = "Grimmer Fire Mages Slain", qty = 12 },
    { id = 2997, monster = "Grimmer Fighter", item = "Grimmer Fighters Slain", qty = 6 },
    { id = 2998, monster = "Grimmer Ectomancer", item = "Grimmer Ectomancers Slain", qty = 3 },
    { id = 2999, monster = "Grimmer Soldier", item = "Grimmer Soldiers Slain", qty = 12 },
    { id = 3000 },
    { id = 3004, cell = "r26", monster = "Undead Raxgore", item = "Raxgore Slain", qty = 1 },
}

local function chainCompleted(q)
    local data = q.data()
    if not data or not data.slot or data.slot < 0 then return q.isCompleted() end
    return bot.questValue(data.slot) >= (data.value or 0)
end

local function runQuest(step)
    local q = bot.quest(step.id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. step.id .. " did not load: " .. tostring(why)
    end
    if chainCompleted(q) then
        print("DoomVault B: quest " .. step.id .. " is already completed")
        return true
    end
    local accepted, acceptErr = Shared.acceptQuest(step.id, { skip_once = true })
    if not accepted then
        if acceptErr then
            return false, "quest " .. step.id .. " did not accept: " .. tostring(acceptErr)
        end
        return true
    end
    q = accepted
    local ok, err = true, nil
    if step.cell then
        ok, err = Shared.huntInCell(MAP, step.cell, "Left", step.monster, step.item,
            step.qty, { timeout = false })
    elseif step.monster then
        ok, err = Shared.huntMonster(MAP, step.monster, step.item, step.qty,
            { timeout = false })
    end
    if not ok then
        return false, "quest " .. step.id .. " " .. tostring(err or "step failed")
    end
    local turned, turnErr = Shared.turnIn(q,
        { choice = q.rewardChoice(), register_rewards = true })
    if not turned then
        return false, "quest " .. step.id .. " turn-in failed: " .. tostring(turnErr)
    end
    local data = q.data()
    if data and data.slot and data.slot > 0 and not chainCompleted(q) then
        if not q.waitChain() then
            return false, "quest " .. step.id .. " did not advance its chain slot"
        end
    end
    return true
end

local function runThrough(through)
    local valid = false
    for _, step in ipairs(STEPS) do
        if step.id == through then valid = true break end
    end
    if not valid then
        print("DoomVault B: no doomvaultb quest " .. tostring(through))
        return false
    end
    if chainCompleted(bot.quest(through)) then
        print("DoomVault B: already complete through quest " .. through)
        return true
    end
    print("DoomVault B: running quests 2972-" .. through)
    for _, step in ipairs(STEPS) do
        local ok, err = runQuest(step)
        if not ok then
            print("DoomVault B: " .. tostring(err))
            return false
        end
        if step.id == through then break end
    end
    print("DoomVault B: complete through quest " .. through)
    return true
end

-- opts.through ends the B run at that quest (default: the full B story).
-- The A story and the Troll Bridge grant run first, the way
-- DoomVaultB.StoryLine runs DoomVaultA.StoryLine before the B quests.
function M.main(opts)
    opts = opts or {}
    if not DoomVaultA.main({ through = A_FINAL_QUEST }) then
        print("DoomVault B: DoomVault A story did not complete")
        return false
    end
    if not DoomVaultA.unlockDoomvaultB() then
        print("DoomVault B: DoomVault B did not unlock")
        return false
    end
    return runThrough(opts.through or FULL_STORY_QUEST)
end

if IS_MAIN then
    M.main()
end

return M
