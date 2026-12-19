--- name: Hire Nulgath Larvae
--- keywords: hire nulgath larvae, nulgath larvae pet, larvae pet, nation, member

-- Hire Nulgath Larvae pet, ported from CoreNation.HireNulgathLarvae
-- in refs/skua-scripts: quest 867 takes a Voucher of Nulgath
-- (member) and an Undead Legend Rune off the Undead Legend in
-- underworld, and pays the Nulgath Larvae battle pet. Member
-- only, like the quest. The pet itself is not a farm gate: its
-- Roulette quest (2566) is farmed pet-less by
-- bots/farm/nation/nulgath-larvae, so this script only collects
-- the pet. The member voucher comes from spinning Supplies
-- (2857) when none is held, the way Skua's FarmVoucher picks the
-- best available method.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")
local Supplies = require("bots.farm.nation.supplies")

local PET = "Nulgath Larvae"
local QUEST = 867
local VOUCHER = "Voucher of Nulgath"
local RUNE = "Undead Legend Rune"

local function hire()
    if bot.inventory.owns(PET) then
        print("HireNulgathLarvae: already owned")
        return true
    end
    if not engine.player.upgraded then
        return false, "Nulgath Larvae is member only (quest "
            .. QUEST .. " did not accept for free accounts)"
    end
    if not Shared.ensureBag(VOUCHER, 1) then
        local ok, err = Supplies.spinFor(VOUCHER, 1, "Escherion")
        if not ok then
            return false, "Voucher of Nulgath: " .. tostring(err)
        end
    end
    local ok, err = Class.runQuest(QUEST, {
        { map = "underworld", monster = "Undead Legend",
            item = RUNE, qty = 1 },
    }, { register_rewards = true, waitChain = false })
    if not ok then return false, err end
    if not bot.inventory.owns(PET) then
        return false, "the Nulgath Larvae pet did not arrive after turn-in"
    end
    print("HireNulgathLarvae: acquired")
    return true
end

M.hire = hire
M.getLarvae = hire

function M.main()
    local ok, err = hire()
    if not ok then
        print("HireNulgathLarvae: " .. tostring(err))
        print("HireNulgathLarvae: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
