-- Kitsune: attacks must pause while the Shapeshifted aura is up. Published
-- with bot.combat.rules, so every account fighting Kitsune answers it, not
-- only the script that passed the hold itself.

return {
    blockers = {
        { when = { target_aura = "Shapeshifted" } },
    },
}
