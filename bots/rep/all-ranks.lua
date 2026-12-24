--- name: All Ranks REP
--- keywords: rep, reputation, rank, all, ranks

-- Runs every reputation farm in bots/rep in turn, in the order they are
-- listed, and stops each one once its faction is at the rank. A farm that
-- fails reports why and the run moves on, so one locked story quest does not
-- end the sweep; the summary at the end lists what did not finish.

local IS_MAIN = bot.isMain()

local M = {}

local FARMS = {
    { name = "Aegis REP", module = "bots.rep.aegis" },
    { name = "Alchemy REP", module = "bots.rep.alchemy" },
    { name = "Arcangrove REP", module = "bots.rep.arcangrove" },
    { name = "BaconCat REP", module = "bots.rep.baconcat" },
    { name = "BeastMaster REP", module = "bots.rep.beastmaster" },
    { name = "Blacksmithing REP", module = "bots.rep.blacksmithing" },
    { name = "Blade of Awe REP", module = "bots.rep.blade-of-awe" },
    { name = "Brethwren REP", module = "bots.rep.brethwren" },
    { name = "Brightoak REP", module = "bots.rep.brightoak" },
    { name = "Carcossa Court REP", module = "bots.rep.carcossa-court" },
    { name = "Chaos Militia REP", module = "bots.rep.chaos-militia" },
    { name = "Chaos REP", module = "bots.rep.chaos" },
    { name = "ChronoSpan REP", module = "bots.rep.chronospan" },
    { name = "CraggleRock REP", module = "bots.rep.craggle-rock" },
    { name = "Death Pit Arena REP", module = "bots.rep.death-pit-arena" },
    { name = "Diabolical REP", module = "bots.rep.diabolical" },
    { name = "DoomWood REP", module = "bots.rep.doomwood" },
    { name = "Dreadfire REP", module = "bots.rep.dreadfire" },
    { name = "Dreadrock REP", module = "bots.rep.dreadrock" },
    { name = "Druid Grove REP", module = "bots.rep.druid-grove" },
    { name = "Dwarfhold REP", module = "bots.rep.dwarfhold" },
    { name = "Elemental Master REP", module = "bots.rep.elemental-master" },
    { name = "Embersea REP", module = "bots.rep.embersea" },
    { name = "Eternal REP", module = "bots.rep.eternal" },
    { name = "Etherstorm REP", module = "bots.rep.etherstorm" },
    { name = "Evil REP", module = "bots.rep.evil" },
    { name = "Fishing REP", module = "bots.rep.fishing" },
    { name = "Glacera REP", module = "bots.rep.glacera" },
    { name = "Good REP", module = "bots.rep.good" },
    { name = "Grimskull Trolling REP", module = "bots.rep.grimskull-trolling" },
    { name = "Hollowborn REP", module = "bots.rep.hollowborn" },
    { name = "Horc REP", module = "bots.rep.horc" },
    { name = "Infernal Army REP", module = "bots.rep.infernal-army" },
    { name = "Loremaster REP", module = "bots.rep.loremaster" },
    { name = "Lycan REP", module = "bots.rep.lycan" },
    { name = "Monster Hunter REP", module = "bots.rep.monster-hunter" },
    { name = "Mysterious Dungeon REP", module = "bots.rep.mysterious-dungeon" },
    { name = "Mythsong REP", module = "bots.rep.mythsong" },
    { name = "Necro Crypt REP", module = "bots.rep.necro-crypt" },
    { name = "Northpointe REP", module = "bots.rep.northpointe" },
    { name = "Pet Tamer REP", module = "bots.rep.pet-tamer" },
    { name = "Ravenloss REP", module = "bots.rep.ravenloss" },
    { name = "Sandsea REP", module = "bots.rep.sandsea" },
    { name = "Skye REP", module = "bots.rep.skye" },
    { name = "Somnia REP", module = "bots.rep.somnia" },
    { name = "SpellCrafting REP", module = "bots.rep.spellcrafting" },
    { name = "Swordhaven REP", module = "bots.rep.swordhaven" },
    { name = "ThunderForge REP", module = "bots.rep.thunderforge" },
    { name = "TreasureHunter REP", module = "bots.rep.treasure-hunter" },
    { name = "Troll REP", module = "bots.rep.troll" },
    { name = "Vampire REP", module = "bots.rep.vampire" },
    { name = "Yew Mountains REP", module = "bots.rep.yew-mountains" },
    { name = "Yokai REP", module = "bots.rep.yokai" },
}

function M.main(rank)
    local unfinished = {}
    for _, farm in ipairs(FARMS) do
        print("All Ranks REP: " .. farm.name)
        local loaded, bot_module = pcall(require, farm.module)
        if not loaded then
            print("All Ranks REP: " .. farm.name .. " did not load: " .. tostring(bot_module))
            unfinished[#unfinished + 1] = farm.name
        elseif not bot_module.main(rank) then
            unfinished[#unfinished + 1] = farm.name
        end
    end
    if #unfinished == 0 then
        print("All Ranks REP: every faction reached the rank")
        return true
    end
    print("All Ranks REP: " .. #unfinished .. " unfinished: " .. table.concat(unfinished, ", "))
    return false
end

if IS_MAIN then
    M.main()
end

return M
