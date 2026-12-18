--- name: Borgars Story
--- keywords: borgars, borgar, story, yulgar, burglinster, slice of cake

-- Borgars storyline, ported from Story/Borgars.cs: Yulgar's slot 353
-- chain (7510-7522) ending at Burglinster's Revenge, which is also the
-- Burger Buns farm Dragon of Time's extras run on. Piece of Cake (7517)
-- eats the Slice of Cake from The Cake is NOT a lie! (7518), farmed
-- first when it is not already held. Items, quantities and droppers
-- cross-checked against the wiki's Yulgar's Quests page (the Borgars
-- section) and the quest definitions.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local SLICE = "Slice of Cake"

local function ensureSliceOfCake()
    if bot.inventory.count(SLICE) >= 1 then return true end
    local ok, err = Class.runQuest(7518, {
        { map = "portalmaze", monster = "Time Wraith",
            item = "Time Fragment", qty = 10 },
    }, { register_rewards = true })
    if not ok then return false, err end
    if not Shared.waitFor(SLICE, 1, { timeout = 10000 }) then
        return false, "Slice of Cake did not arrive after quest 7518"
    end
    return true
end

local QUESTS = {
    { id = 7510, steps = {
        { map = "extinction", monster = "Lard", item = "Lard", qty = 2 },
        { map = "extinction", monster = "Freezer Drone",
            item = "Ground Beef", qty = 4 },
    } },
    { id = 7511, steps = {
        { map = "battlefowl", monster = "Chickencow",
            item = "Heavy Cream", qty = 1 },
    } },
    { id = 7512, steps = {
        { map = "freakitiki", monster = "Sugar Imp", item = "Sugar", qty = 5 },
    } },
    { id = 7513, steps = {
        { map = "stalagbite", monster = "Balboa",
            item = "Rock Salt", qty = 10 },
    } },
    { id = 7514, steps = {
        { map = "pirates", monster = "Fishwing",
            item = "Fishwing Filet", qty = 5 },
    } },
    { id = 7515, steps = {
        { map = "arcangrove", collect = {
            { send = 7370, item = "Talk to Reens", qty = 1 },
        } },
    } },
    { id = 7516, steps = {
        { map = "thespan", collect = {
            { send = 7371, item = "Talk to Bulbug", qty = 1 },
        } },
    } },
    { id = 7517, steps = {
        { run = ensureSliceOfCake },
    } },
    { id = 7519, steps = {
        { map = "brightfortress", collect = {
            { send = 7372, item = "Visit Granola Twig", qty = 1 },
        } },
    } },
    { id = 7520, steps = {
        { map = "brightfortress", monster = "Brightscythe Reaver",
            item = "Kale", qty = 4 },
        { map = "brightfortress", monster = "Brightscythe Reaver",
            item = "Quinoa", qty = 4 },
    } },
    { id = 7521, steps = {
        { map = "borgars", collect = {
            { send = 7373, item = "Back to Yulgar", qty = 1 },
        } },
    } },
    { id = 7522, steps = {
        { map = "borgars", monster = "Burglinster",
            item = "Burglinster Cured", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(7522)) then
        print("Borgars: already complete")
        return true
    end
    bot.drop.add(SLICE)
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps)
        if not ok then
            print("Borgars: " .. tostring(err))
            print("Borgars: not complete")
            return false
        end
    end
    print("Borgars: complete")
    return true
end

M.storyLine = M.main

if IS_MAIN then
    M.main()
end

return M
