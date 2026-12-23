--- name: Carcossa Court Farm
--- keywords: carcossa court, carcassacourt, discordant light, carcossa medal, mega carcossa medal, appetite for chaos, a revelation
--- input[Quantity]: number, 1
--- select[Mode]: Targeted, Continuous

-- Carcossa Court farm: quests 10778 (Carcossa Medal), 10779 (Mega
-- Carcossa Medal) and 10781 (Appetite for Chaos) in carcossacourt,
-- farmed off Discordant Light only. The mob drops all three
-- turn-in temp items (Carcossa Medal, Mega Carcossa Medal,
-- Discordant Tentacle), so one hunt feeds every quest; each
-- ready quest turns in as soon as its set completes and the loop
-- re-accepts it. The medal quests pay A Revelation (10778 rolls
-- it, 10779 always pays 1); Quantity is the A Revelation total to
-- hold (bag, after withdrawing the bank) when the farm stops.
-- Mode Continuous ignores Quantity and farms turn-ins until the
-- script is stopped (stall and travel guards still apply).
-- Quests still locked behind the Oasis storyline chain (slot 638)
-- are skipped with a log line; if none can be accepted the farm
-- fails instead of spinning. Fights with the equipped class, so
-- bring a solo-capable one for the 5-star packs.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "CarcossaCourt"
local MAP = "carcossacourt"
local MONSTER = "Discordant Light"
local REVELATION = "A Revelation"
local QUESTS = { 10778, 10779, 10781 }
local MAX_STALL_KILLS = 300

local Shared = require("lib.shared")

local function revelations()
    return bot.inventory.count(REVELATION)
end

local function alive()
    local hp = engine.player.hp
    return hp == nil or hp > 0
end

local function waitAlive()
    local waited = 0
    while not alive() and waited < 120000 do
        bot.wait(500)
        waited = waited + 500
    end
    return alive()
end

-- Accept every farm quest that is unlocked; locked ones are logged
-- once per run. Answers how many quests stand accepted.
local lockedLogged = {}
local function acceptAll(quests)
    local accepted = 0
    for _, q in ipairs(quests) do
        if q.isAccepted() then
            accepted = accepted + 1
        else
            local ok, err = q.accept()
            if ok then
                accepted = accepted + 1
            elseif not lockedLogged[q.id] then
                lockedLogged[q.id] = true
                print(LABEL .. ": quest " .. q.id .. " skipped: "
                    .. tostring(err))
            end
        end
    end
    return accepted
end

local function anyReady(quests)
    for _, q in ipairs(quests) do
        if q.isAccepted() and q.isReady() then return true end
    end
    return false
end

local function turnInReady(quests)
    local turned = 0
    for _, q in ipairs(quests) do
        if q.isAccepted() and q.isReady() then
            local ok, err = Shared.turnIn(q, { register_rewards = true })
            if ok then
                turned = turned + 1
            else
                print(LABEL .. ": quest " .. q.id .. " turn-in failed: "
                    .. tostring(err))
            end
        end
    end
    return turned
end

local function farm(quant, opts)
    quant = math.floor(tonumber(quant) or 1)
    if quant < 1 then quant = 1 end
    local continuous = opts ~= nil and opts.continuous == true
    local goalText = continuous and "continuous" or tostring(quant)
    if continuous then quant = math.huge end
    if revelations() >= quant then
        print(LABEL .. ": already holding " .. revelations()
            .. " A Revelation (target " .. quant .. ")")
        return true
    end
    bot.inventory.ensureBank()
    local stored = bot.inventory.count(REVELATION, "bank")
    if stored > 0 then
        print(LABEL .. ": withdrawing " .. stored .. " from the bank")
        Shared.withdrawBank(REVELATION)
    end
    if revelations() >= quant then
        print(LABEL .. ": already holding " .. revelations()
            .. " A Revelation (target " .. quant .. ")")
        return true
    end

    local quests = {}
    for _, id in ipairs(QUESTS) do
        local q = bot.quest(id)
        local known, why = q.ensureKnown()
        if not known then
            return false, "quest " .. id .. " did not load: " .. tostring(why)
        end
        quests[#quests + 1] = q
    end
    if acceptAll(quests) < 1 then
        return false, "no Carcossa Court quest can be accepted "
            .. "(the Oasis storyline chain locks them)"
    end

    bot.drop.add(REVELATION)
    bot.drop.add({ 101686, 101687, 101689 })
    print(LABEL .. ": farming A Revelation to " .. goalText
        .. " off " .. MONSTER .. " in " .. MAP
        .. " (holding " .. revelations() .. ")")

    local kills = 0
    local stallKills = 0
    local travelFails = 0
    while revelations() < quant do
        if acceptAll(quests) < 1 then
            return false, "no Carcossa Court quest remains accepted"
        end
        if not anyReady(quests) then
            local arrived = bot.travel(MAP)
            if arrived == false then
                -- A stuck join (from a house instance, with the
                -- house editor open) otherwise retries forever:
                -- bound it, and hop via battleon, which unsticks
                -- most house transfers.
                travelFails = travelFails + 1
                local inHouse = tostring(engine.player.map or ""):lower()
                    :find("house", 1, true)
                print(LABEL .. ": could not join " .. MAP
                    .. " (attempt " .. travelFails .. ")"
                    .. (inHouse and " — leave house edit mode first" or ""))
                if travelFails >= 5 then
                    return false, "could not join " .. MAP
                        .. " after 5 attempts"
                        .. (inHouse and " (still in a house instance)" or "")
                end
                bot.travel("battleon")
                bot.wait(2000)
            else
                travelFails = 0
                local target = bot.monster(MONSTER, "*")
                if target then
                    if bot.cell() ~= target.cell then
                        bot.travel(MAP, target.cell, target.pad)
                    end
                    bot.checkpoint()
                    local result = bot.kill(target, { timeout = 120000 })
                    kills = kills + 1
                    stallKills = stallKills + 1
                    if result == "player_dead" then
                        print(LABEL .. ": died to " .. MONSTER
                            .. ", reviving")
                        waitAlive()
                    end
                else
                    bot.wait(500)
                end
            end
        end
        if anyReady(quests) then
            local before = revelations()
            if turnInReady(quests) > 0 then
                stallKills = 0
                print(LABEL .. ": " .. revelations() .. "/" .. goalText
                    .. " A Revelation")
            end
            -- Appetite for Chaos pays no Revelation: a turn-in with
            -- no gain still breaks a stall, so count turn-ins too.
            if revelations() > before then stallKills = 0 end
        end
        if stallKills >= MAX_STALL_KILLS then
            return false, "no quest ready after " .. MAX_STALL_KILLS
                .. " " .. MONSTER .. " kills at " .. revelations()
                .. "/" .. goalText .. " A Revelation"
        end
    end
    print(LABEL .. ": " .. revelations() .. "/" .. goalText .. " reached")
    return true
end

function M.main(quant, opts)
    if quant == nil and MINERVA.inputs then
        quant = tonumber(MINERVA.inputs["Quantity"])
    end
    if opts == nil and MINERVA.inputs then
        opts = { continuous = MINERVA.inputs["Mode"] == "Continuous" }
    end
    local ok, err = farm(quant, opts)
    if not ok then print(LABEL .. ": " .. tostring(err)) end
    return ok
end

M.farm = farm

if IS_MAIN then
    M.main()
end

return M
