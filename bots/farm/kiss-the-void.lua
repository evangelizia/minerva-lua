--- name: Kiss the Void
--- keywords: kiss the void, 3743, broken betrayal blade, fragment of chaos, betrayal blade, legion fenrir, blindingsnow
--- input[Quantity]: number, 1

-- Kiss the Void (3743) farm: accept, hunt 80 Fragment of Chaos
-- in blindingsnow r17 and 8 Broken Betrayal Blades off Legion
-- Fenrir in evilwarnul r13, turn in for Unidentified 10 x5, a
-- Blood Gem of the Archfiend, and a rolled Betrayal Blade of
-- Nulgath (1st-8th), then repeat. Quantity is how many turn-ins
-- to farm. The same cycle feeds the Void Refuge merge's
-- Betrayal Blade rows (bots/farm/merges/void-refuge).

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "KissTheVoid"
local QUEST = 3743

local Shared = require("lib.shared")
local Tercessuinotlim = require("bots.story.nation.tercessuinotlim")

local BETRAYAL_BLADES = {
    "1st Betrayal Blade of Nulgath", "2nd Betrayal Blade of Nulgath",
    "3rd Betrayal Blade of Nulgath", "4th Betrayal Blade of Nulgath",
    "5th Betrayal Blade of Nulgath", "6th Betrayal Blade of Nulgath",
    "7th Betrayal Blade of Nulgath", "8th Betrayal Blade of Nulgath",
}

local NEEDS = {
    { map = "blindingsnow", cell = "r17", pad = "Left",
        item = "Fragment of Chaos", qty = 80 },
    { map = "evilwarnul", cell = "r13", pad = "Left",
        monster = "Legion Fenrir",
        item = "Broken Betrayal Blade", qty = 8 },
}

-- The turn-in also consumes a Tendurrr The Assistant (the
-- quest's hidden accept requirement: a ~1% drop off Dark Makai
-- in tercessuinotlim m2). Without it the server refuses the
-- turn-in with "Missing Required Item" however complete the
-- listed turn-ins look, so each cycle refarms it first.
local function ensureAssistant()
    if Shared.ensureBag("Tendurrr The Assistant", 1) then return true end
    bot.drop.add("Tendurrr The Assistant")
    -- The hub's monster frames stay locked until the Citadel
    -- portal chain (9540/9541) is done; without it m2 cannot be
    -- entered at all (MoveFrame refuses every move).
    if not Tercessuinotlim.ensureUnlocked() then
        return false, "Tercessuinotlim not unlocked"
    end
    -- The hub spawns in MoveFrame, from which m2 enters only by a
    -- patient moveToCell: the hunt's own 2s walk window expires
    -- while the hub SWF is still loading, and the transfer fallback
    -- then refuses with "already in a room you are already in".
    bot.travel("tercessuinotlim")
    bot.move("m2", "Left", 60000)
    local settle = 0
    while bot.cell() ~= "m2" and settle < 60000 do
        settle = settle + bot.wait(500)
    end
    if bot.cell() ~= "m2" then
        return false, "could not enter tercessuinotlim m2 "
            .. "(stand in m2 and rerun)"
    end
    print(LABEL .. ": hunting Tendurrr The Assistant in tercessuinotlim m2")
    local ok, err = Shared.huntInCell("tercessuinotlim", "m2", "Left", nil,
        "Tendurrr The Assistant", 1, { timeout = false })
    if not ok then return false, err end
    return Shared.ensureBag("Tendurrr The Assistant", 1)
end

local function farm(completions)
    completions = math.floor(tonumber(completions) or 1)
    if completions < 1 then completions = 1 end
    bot.drop.add(BETRAYAL_BLADES)
    bot.drop.add({ "Unidentified 10", "Blood Gem of the Archfiend" })
    local done = 0
    while done < completions do
        local q, err = Shared.acceptQuest(QUEST)
        if not q then
            return false, "quest " .. QUEST .. " did not accept: "
                .. tostring(err)
        end
        local assistantOk, assistantErr = ensureAssistant()
        if not assistantOk then return false, assistantErr end
        for _, need in ipairs(NEEDS) do
            local ok, huntErr = Shared.huntItem(need.map, need,
                { timeout = false, quest = q })
            if not ok then return false, huntErr end
        end
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            return false, "quest " .. QUEST .. " turn-in failed: "
                .. tostring(turnErr)
        end
        done = done + 1
        print(LABEL .. ": complete " .. done .. "/" .. completions
            .. " (Unidentified 10 x" .. bot.inventory.count("Unidentified 10")
            .. ", Blood Gem x" .. bot.inventory.count("Blood Gem of the Archfiend")
            .. ")")
        bot.wait(250)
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
