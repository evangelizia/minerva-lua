--- name: ArchPaladin
--- desc: Keeps Commandment stacked, refreshes Righteous Seal, heals when hurt, and spends Sacred Magic: Eden under the seal.
--- keywords: class, archpaladin, paladin, support, rotation
--- autoload: ArchPaladin

-- ArchPaladin kit (skill bar 1-5):
--   1 Auto Attack
--   2 Commandment      damage, plus a stacking debuff on the target:
--                      -10% dodge/defense and -5% damage/crit/hit per stack
--                      (max 6, 10 s)
--   3 Hymn of Light    heal (always crits), +20% END/Defense for 15 s; expensive
--   4 Righteous Seal   -90% outgoing damage on the target for ~7 s
--   5 Sacred Magic: Eden  nuke that does double damage under Righteous Seal
--                         and consumes it
--
-- Pure data: load it with bot.combat.load("skills.archpaladin"), which
-- registers it for the class. Aura names are the ones the game shows; if a
-- name ever changes, edit the string here, not the helper.

return {
    class = "ArchPaladin",
    rotation = {
        -- Eden only pays off while the seal is up; it consumes the seal.
        { skill = "Sacred Magic: Eden", when = { target_aura = "Righteous Seal" } },
        -- Keep the seal on between Eden casts.
        { skill = "Righteous Seal", when = { target_aura_missing = "Righteous Seal" } },
        -- Heal when hurt, but leave mana for the seal.
        {
            skill = "Hymn of Light",
            when = { hp_below = 0.7, mp_above = 0.5, skill_affordable = "Hymn of Light" },
        },
        -- Commandment is the filler: it stacks the debuff and the DoT.
        { skill = "Commandment", when = { skill_affordable = "Commandment" } },
        { skill = "aa" },
    },
}
