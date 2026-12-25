--- name: Blade of Awe REP
--- keywords: blade of awe, boa, awe, rep, reputation, rank

-- Blade of Awe rank farm, the reputation half of Farm/REP/BladeofAweREP.cs.
-- Quest 2935 "Find the Hilt!" repeats for reputation off the Skeletal Vikings
-- in the Swordhaven crypt. The five-part chain that opens the Awe shop is
-- unlock() here, called by bots/items/boosted/blade-of-awe.lua before it buys the
-- blade; the rep loop alone does not need it. Owning the Blade of Awe means
-- the chain is already done, and unlock() skips any find the chain slot
-- already passed, the way Skua's UnlockBoA does.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")
local Shared = require("lib.shared")

local M = {}

local BLADE_OF_AWE = 17585

-- Skua's UnlockBoA order. Escherion is invulnerable while the Staff of
-- Inversion stands, so that step fights him by name with the boss rules rather
-- than hunting the drop.
local CHAIN = {
    { id = 2933, map = "j6", items = { { "Stonewrit Found!", 1, "Sketchy Dragon" } } },
    { id = 2934, map = "gilead", items = { { "Handle Found!", 1, "Fire Elemental" } } },
    { id = 2935, map = "castleundead", items = { { "Hilt Found!", 1, "Skeletal Viking" } } },
    { id = 2936, map = "hydra", items = { { "Blade Found!", 1, "Hydra Head" } } },
    { id = 2937, map = "escherion", items = { { "Runes Found!", 1 } },
        kill = { target = "Escherion", rules = "rules.escherion" } },
}

local PHASES = {
    { quest = 2935, map = "castleundead", items = {
        { "Hilt Found!", 1, "Skeletal Viking" },
    } },
}

local function findDone(id)
    local q = bot.quest(id)
    if not q.ensureKnown() then return false end
    return Shared.chainCompleted(q)
end

-- True when a quest account behind this host could still need a find
-- the host itself already finished: its state is not readable from
-- here, so a leading host runs every step and lets the helper
-- sessions answer at once for members that are already done.
local function hasQuestMembers()
    if not bot.isLeader() then return false end
    for _, account in ipairs(engine.party()) do
        if not bot.rowIsLeader(account) and account.name and account.online
            and account.role == "quest" then
            return true
        end
    end
    return false
end

function M.unlock()
    if bot.inventory.owns(BLADE_OF_AWE) then
        print("Blade of Awe REP: Blade of Awe already owned, skipping unlock")
        return #CHAIN
    end
    local pending = {}
    -- A step counts as pending for the party, not just the host: with
    -- quest members online, steps the host already completed run as
    -- helper sessions for members behind it (Rep.chain rounds open
    -- them) instead of being skipped while the party moves on and
    -- strands them on the step. Solo, the host's own chain is the
    -- whole story, as before.
    local leading = hasQuestMembers()
    for _, step in ipairs(CHAIN) do
        if leading or not findDone(step.id) then pending[#pending + 1] = step end
    end
    if #pending == 0 then
        print("Blade of Awe REP: chain already complete, skipping unlock")
        return #CHAIN
    end
    local done = Rep.chain("Blade of Awe REP", pending)
    print("Blade of Awe REP: " .. done .. " of " .. #pending .. " finds turned in")
    return done
end

function M.main(rank)
    return Rep.farm({
        name = "Blade of Awe REP",
        faction = "Blade of Awe",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
