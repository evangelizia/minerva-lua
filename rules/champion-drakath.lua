-- Champion Drakath: autos apply Chaorrupted (double damage taken) and
-- stack boss damage amp at every 2M HP lost; at 2M HP he channels
-- Summoning Meteor for 20 seconds with +750% damage taken, then casts
-- a fatal Meteor. The reaction tops up on the channel warning for the
-- burst window; the poll (party-wide) sustains under 40% HP and lets
-- the elected tank re-taunt with its Focus skill whenever the boss is
-- on somebody else. Published with bot.combat.rules before the hunt;
-- the prep phase drinks the Potent Guard pre-buff and slots Health.

local last_potion_attempt = 0

local function drink()
    local now = engine.now()
    if now - last_potion_attempt < 1500 then return end
    last_potion_attempt = now
    local result
    local deadline = now + 4000
    while true do
        local ok, value = pcall(bot.combat.potion)
        result = ok and value or ("error: " .. tostring(value))
        if result ~= "wait" or engine.now() >= deadline then break end
        engine.wait(100)
    end
    local name = tostring(engine.player.name)
    if result == "sent" then
        engine.log("champion-drakath: " .. name .. " used the potion slot")
    elseif result ~= "cooldown" then
        engine.log("champion-drakath: " .. name
            .. " could not use the potion slot: " .. tostring(result))
    end
end

local function hurt(fraction)
    local hp = engine.player.hp or 0
    local hp_max = engine.player.hp_max or 0
    return hp_max > 0 and hp < hp_max * fraction
end

local TANK_CLASSES = { "Legion Paladin" }
local FOCUS_SKILL = "Incantation of Sin"

local function isTankClass()
    local wanted = tostring(engine.player.class or ""):lower()
        :gsub("[^%w]", "")
    for _, tank in ipairs(TANK_CLASSES) do
        if tank:lower():gsub("[^%w]", "") == wanted then return true end
    end
    return false
end

local function poll()
    if hurt(0.4) then
        drink()
    end
    if isTankClass() and bot.target and bot.target.id
        and not bot.targetingMe() then
        local elected = bot.party.elect(TANK_CLASSES)
        local auras = engine.player.auras or {}
        if elected and elected.name == engine.player.name
            and auras["Spirits"] ~= nil
            and bot.skill(FOCUS_SKILL):ready() then
            bot.combat.castNamed(FOCUS_SKILL, "m:" .. bot.target.id)
        end
    end
    return false
end

return {
    reactions = {
        {
            text = "I WILL NOT LOSE EVERYTHING! NOT AGAIN!",
            action = function()
                if hurt(0.75) then
                    drink()
                end
            end,
        },
    },
    blockers = {
        {
            when = poll,
            party = true,
        },
    },
}
