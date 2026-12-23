-- Eclipse Ascension dungeon mechanics, ported from the
-- Entwined Eclipse Ultras scripts in refs/skua-scripts.
-- Published per boss with bot.combat.rules before its fight
-- by bots/items/eclipse-ascension, so every account in the
-- fight answers the same mechanics:
--
-- - Masakado is untouchable while his Counter Attack aura is
--   up: attacking into it is what kills the party, so the
--   rotation holds (a hold-only blocker, the Kitsune shape)
--   until it drops. Skua pauses damage the same way and uses
--   support skills meanwhile; that part is not ported.
-- - Dungeon bosses telegraph a charge (The Sun Converges,
--   The Moon Converges, The Light Gathers, Moonlight Gaze,
--   Gathering Light). Skua alternates two assigned taunters
--   who force the boss onto themselves with a Scroll of
--   Enrage. Here one deterministic tank is elected by class
--   priority (bot.party.elect, the same winner on every
--   account) and answers the telegraph with the slotted
--   Scroll of Enrage; with no elected tank in the party the
--   account reading the reaction taunts instead, which keeps
--   a solo run working. Scroll crafting (SpellCrafting
--   spellComplete) has no Minerva helper yet, so the scroll
--   is used when owned and the taunt is skipped otherwise,
--   the way Skua logs and continues without one.

local TANK_CLASSES = {
    "Legion Revenant",
    "StoneCrusher",
    "ArchPaladin",
    "Lord of Order",
    "LightCaster",
    "King's Echo",
}

local CHARGE_TEXTS = {
    "The Sun Converges",
    "The Moon Converges",
    "The Light Gathers",
    "Moonlight Gaze",
    "Gathering Light",
}

local function isElectedTank()
    local winner = bot.party.elect(TANK_CLASSES)
    if not winner then return true end
    return tostring(winner.name or "") == tostring(engine.player.name or "")
end

local function taunt()
    if not isElectedTank() then return end
    local ok, result = pcall(bot.combat.potion, "Scroll of Enrage")
    if not ok or result == "empty" then
        engine.log("eclipse-ascension: no Scroll of Enrage to taunt with")
    end
end

local reactions = {
    {
        text = "Masakado prepares a counter attack!",
        action = function()
            bot.combat.hold(4500)
        end,
    },
}
for _, text in ipairs(CHARGE_TEXTS) do
    reactions[#reactions + 1] = { text = text, action = taunt }
end

return {
    reactions = reactions,
    blockers = {
        {
            party = true,
            when = function()
                return bot.target ~= nil
                    and bot.target:aura("Counter Attack") ~= nil
            end,
        },
    },
}
