--- name: Rep Classes
--- keywords: rep classes, reputation classes, all classes, selector, easy classes, chaos slayer, glacial berserker, eternal inversionist, master ranger, shaman, stone crusher
--- select[Class]: Arachnomancer, Bard, BeastMaster, Chaos Slayer, Darkblood StormKing, DeathKnight, Elemental Dracomancer, Eternal Inversionist, Evolved Shaman, Glacial Berserker, Horc Evader, Imperial Chunin, Lycan, Master Ranger, Royal BattleMage, Shaman, Stone Crusher, Thief of Hours, Troll Spellsmith, UndeadSlayer
--- select[Chaos Slayer Variant]: Mystic, Berserker, Cleric, Thief
--- select[Rank up to 10]: Yes, No

-- Rep classes: one selector over the reputation-gated class
-- unlocks in bots/class, dispatching to each class module the
-- way refs' 0AllClasses.cs CheckAndExecute does. The acquire
-- logic stays in the per-class files (they export getX(opts)
-- for scripts that need one class); this aggregator only picks
-- which module's main to run. The Rank up and Chaos Slayer
-- Variant inputs are read by the dispatched module from the
-- same input table.

local IS_MAIN = bot.isMain()

local M = {}

local MODULES = {
    ["Arachnomancer"] = "bots.class.arachnomancer",
    ["Bard"] = "bots.class.bard",
    ["BeastMaster"] = "bots.class.beastmaster",
    ["Chaos Slayer"] = "bots.class.chaos-slayer",
    ["Darkblood StormKing"] = "bots.class.darkblood-stormking",
    ["DeathKnight"] = "bots.class.deathknight",
    ["Elemental Dracomancer"] = "bots.class.elemental-dracomancer",
    ["Eternal Inversionist"] = "bots.class.eternal-inversionist",
    ["Evolved Shaman"] = "bots.class.evolved-shaman",
    ["Glacial Berserker"] = "bots.class.glacial-berserker",
    ["Horc Evader"] = "bots.class.horc-evader",
    ["Imperial Chunin"] = "bots.class.imperial-chunin",
    ["Lycan"] = "bots.class.lycan",
    ["Master Ranger"] = "bots.class.master-ranger",
    ["Royal BattleMage"] = "bots.class.royal-battlemage",
    ["Shaman"] = "bots.class.shaman",
    ["Stone Crusher"] = "bots.class.stone-crusher",
    ["Thief of Hours"] = "bots.class.thief-of-hours",
    ["Troll Spellsmith"] = "bots.class.troll-spellsmith",
    ["UndeadSlayer"] = "bots.class.undeadslayer",
}

function M.main()
    local className = MINERVA.inputs["Class"]
    if className == nil or className == "" then
        print("RepClasses: no class selected")
        return false
    end
    local modulePath = MODULES[tostring(className)]
    if not modulePath then
        print("RepClasses: unknown class: " .. tostring(className))
        return false
    end
    print("RepClasses: acquiring " .. tostring(className))
    return require(modulePath).main()
end

if IS_MAIN then
    M.main()
end

return M
