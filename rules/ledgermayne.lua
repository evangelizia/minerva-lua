-- Ledgermayne: zoneSet event packets mark where to stand for each attack.
-- The event is an extension packet, so the blocker polls the packet ring
-- each combat tick and walks to the matching spot.

local ZONES = {
    A = { 292, 355 },
    B = { 750, 350 },
    [""] = { 592, 250 },
}

local seen = bot.packetSeq()

local function inLedgermayne()
    return tostring(engine.player.map or ""):lower() == "ledgermayne"
end

local function handleZonePackets()
    local latest
    for _, packet in ipairs(engine.packets(0)) do
        if packet.seq > seen then
            seen = packet.seq
            if tostring(packet.cmd or ""):lower() == "event" then
                local zone = packet.body and packet.body:match('"zoneSet"%s*:%s*"([^"]*)"')
                if zone then zone = zone:upper() end
                if ZONES[zone] then latest = zone end
            end
        end
    end
    if latest ~= nil and inLedgermayne() then
        local spot = ZONES[latest]
        bot.walk(spot[1], spot[2], 9000)
    end
end

return {
    blockers = {
        {
            when = function()
                handleZonePackets()
                return false
            end,
        },
    },
}
