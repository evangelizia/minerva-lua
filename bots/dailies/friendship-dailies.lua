--- name: Friendship Dailies
--- keywords: friendship dailies, friendship, daily, battleodium, greyguard, maya, xing, dage, gravelyn, nulgath, hearts, gift

-- Friendship Dailies, ported from Dailies/FriendshipDailies.cs
-- and CoreDailies.Friendships. Runs the Friendship story
-- first, then per friend NPC in battleodium and greyguard:
-- friendshipInfo for the daily state (its canPlayer gift/talk
-- flags ride at the front of the reply body, inside the
-- packet ring's truncation), friendshipTalk + friendshipChoice
-- 1 when a talk is left (Linus never talks), and one gift when
-- a gift is left, farmed by gift kind the way Skua's switch
-- does: flowers off Widowing, fruit off Vileture and gems off
-- Diemond (all battleodium), the merged gifts bought at shop
-- 2236 after their components, and Linus's A Fish through
-- quest 9107 (its slot 503 value is shared with story quest
-- 9106, so it runs by hand instead of Shared.completeQuest,
-- which would read it as already complete). Dage needs the
-- Legion chain done (quest 793); Gravelyn and Drakath need
-- level 80. Packet shapes verified live. Skua's post-talk
-- hearts verification (a friendshipStats re-read) is logging
-- only and is not ported. Leftover gifts stay in the bag for
-- the next friend, and a gift already in the bank is withdrawn
-- instead of farmed again.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local FriendshipStory = require("bots.story.friendship")

local LABEL = "FriendshipDailies"
local GIFT_SHOP = 2236
local GIFT_SHOP_MAP = "battleodium"
local PACKET_TIMEOUT = 3000

local GIFT_IDS = {
    76272, 76273, 76274, 76275, 76276, 76277, 76278, 76279, 76280,
    76281, 76282, 76283, 76284, 76285, 76286, 76287, 76288, 76289,
    76355, 76322, 76657, 76658,
}

local REWARD_NAMES = {
    "Gold Voucher 25k", "Gold Voucher 100k", "Gold Voucher 500k",
    "Happy Penguin", "Combat Trophy", "Super-Fan Swag Token A",
    "Super-Fan Swag Token B", "Dragon Runestone", "Faded Pigment",
    "Daily Login Gold Boost! (20 Min)", "Daily Login XP Boost! (20 min)",
    "Daily Login Rep Boost! (20 Min)", "Arcane Quill", "Spirit Orb",
    "Legion Token", "Void Aura", "Unidentified 10",
}

local FLOWERS = {
    Roses = true, Lilies = true, Tulips = true, Sunflowers = true,
    Chrysanthemums = true, Orchids = true,
}

local FRUIT = {
    Apples = true, Oranges = true, Bananas = true, Strawberries = true,
    Grapes = true, Melons = true,
}

local GEMS = {
    Diamonds = true, Emeralds = true, Rubies = true, Sapphires = true,
    Opals = true, Turquoise = true,
}

local FRIENDS = {
    { npc = "Dage the Evil", map = "battleodium", quest793 = true,
      gifts = { "Cracked Opal" } },
    { npc = "Gravelyn", map = "battleodium", minLevel = 80,
      gifts = { "Blood Roseberry" } },
    { npc = "Nulgath", map = "battleodium", gifts = { "Apples" } },
    { npc = "Twig", map = "battleodium", gifts = { "Melons" } },
    { npc = "Twilly", map = "battleodium",
      gifts = { "Apples", "Orchids" } },
    { npc = "Maya", map = "battleodium",
      gifts = { "Chrysanthemums", "Apples" } },
    { npc = "Yulgar", map = "battleodium",
      gifts = { "Turquoise", "Orchids", "Melons" } },
    { npc = "Mi", map = "battleodium", gifts = { "Sapphires", "Lilies" } },
    { npc = "Lord Brentan", map = "battleodium",
      gifts = { "Oranges", "Rubies" } },
    { npc = "Warlic", map = "battleodium",
      gifts = { "Sapphires", "Sunflowers" } },
    { npc = "Zorbak", map = "battleodium", gifts = { "Apples" } },
    { npc = "Smoglin", map = "battleodium",
      gifts = { "Turquoise", "Apples" } },
    { npc = "Drakath", map = "greyguard", minLevel = 80,
      gifts = { "Chaos Diemond" } },
    { npc = "Xang", map = "greyguard", gifts = { "Emeralds", "Grapes" } },
    { npc = "Linus", map = "greyguard", gifts = { "A Fish" } },
    { npc = "Sally", map = "greyguard", gifts = { "Rubies", "Tulips" } },
    { npc = "Xing", map = "greyguard", gifts = { "Opals", "Bananas" } },
}

local function sendFriendship(cmd, arg, timeout)
    local before = bot.packetSeq()
    if arg ~= nil then
        engine.send(cmd, arg)
    else
        engine.send(cmd)
    end
    return bot.packet(cmd, timeout or PACKET_TIMEOUT, before)
end

-- The NPC's daily state from its friendshipInfo reply: canPlayer
-- gift/talk ride at the front of the reply body string.
local function friendshipInfo(npc)
    local packet = sendFriendship("friendshipInfo", npc)
    local body = packet and packet.body or ""
    if type(body) ~= "string" then return nil end
    local gift = body:match('"canPlayer":%{.-"gift":(%a+)')
    local talk = body:match('"canPlayer":%{.-"talk":(%a+)')
    if gift == nil or talk == nil then return nil end
    return { gift = gift == "true", talk = talk == "true" }
end

local function huntGift(map, cell, pad, monster, item)
    -- Pull a banked copy into the bag first; the hunt below then
    -- short-circuits on it instead of farming a second one.
    Shared.ensureBag(item, 1)
    local ok, err
    if cell then
        ok, err = Shared.huntInCell(map, cell, pad or "Left", monster,
            item, 1, { timeout = false })
    else
        ok, err = Shared.huntMonster(map, monster, item, 1,
            { timeout = false })
    end
    if not ok then return false, tostring(err) end
    return true
end

local function heldGift(gifts)
    for _, name in ipairs(gifts) do
        if bot.inventory.count(name) >= 1 then return name end
    end
    return nil
end

-- The banked version of any accepted gift, pulled into the bag.
-- ensureBag answers true at once for a gift already carried, so
-- this only moves stacks that are actually in the bank.
local function bankedGift(gifts)
    for _, name in ipairs(gifts) do
        if Shared.ensureBag(name, 1) then return name end
    end
    return nil
end

-- Kill the gift source until any accepted gift is held, Skua's
-- loop condition. Gift drops are registered up front, so other
-- accepted gifts picked up along the way end the hunt early.
local function huntAnyGift(map, cell, pad, monster, gifts)
    local arrived = bot.travel(map, cell, pad)
    if arrived == false then
        return false, "could not join " .. tostring(map)
    end
    if not cell then
        local monsterCell = Shared.monsterCell(monster)
        if monsterCell then
            arrived = bot.travel(map, monsterCell, pad or "Left")
            if arrived == false then
                return false, "could not reach " .. tostring(monsterCell)
            end
        end
    end
    bot.checkpoint()
    while not heldGift(gifts) do
        local result = bot.kill(monster, { timeout = 120000 })
        bot.drop.pickup(gifts)
        if result ~= "killed" then bot.wait(250) end
    end
    bot.checkpoint(nil)
    return true
end

local function buyGift(name)
    if bot.inventory.count(name) >= 1 then return true end
    local before = bot.inventory.count(name)
    local called, bought, err = pcall(function()
        return bot.shop(GIFT_SHOP, GIFT_SHOP_MAP):buy(name)
    end)
    if not called then
        return false, "shop " .. GIFT_SHOP .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    if not Shared.waitFor(name, before + 1, { timeout = 5000 }) then
        return false, name .. " did not arrive after buying it"
    end
    return true
end

-- Linus's gift through quest 9107 (Roses + Strawberries + Rubies
-- turn in for A Fish), or a straight Odium hunt while 9107 is
-- still locked, Skua's two branches.
local function fishGift()
    local quest = bot.quest(9107)
    if not quest.isUnlocked() then
        local ok, err = huntGift("greyguard", nil, nil, "Odium", "A Fish")
        if not ok then return false, err end
        return bot.inventory.count("A Fish") >= 1
    end
    local q, acceptErr = Shared.acceptQuest(9107)
    if not q then return false, tostring(acceptErr) end
    for _, need in ipairs({
        { map = "battleodium", monster = "Widowing", item = "Roses", qty = 1 },
        { map = "battleodium", cell = "r6", pad = "Left",
          monster = "Vileture", item = "Strawberries", qty = 1 },
        { map = "battleodium", cell = "r6", pad = "Left",
          monster = "Diemond", item = "Rubies", qty = 1 },
    }) do
        Shared.ensureBag(need.item, need.qty)
        local ok, err = Shared.huntItem(need.map, need,
            { quest = q, timeout = false })
        if not ok then return false, tostring(err) end
    end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then return false, tostring(turnErr) end
    if not Shared.waitFor("A Fish", 1, { timeout = 5000 }) then
        return false, "A Fish did not arrive after quest 9107"
    end
    return true
end

-- Farm the first-listed gift by kind (the accepted list is any-of),
-- Skua's switch on gifts[0]. Answers the held gift name or nil
-- plus why.
local function ensureGift(friend)
    local held = heldGift(friend.gifts)
    if held then return held end
    held = bankedGift(friend.gifts)
    if held then return held end
    local first = friend.gifts[1]
    local ok, err
    if FLOWERS[first] then
        ok, err = huntAnyGift("battleodium", nil, nil, "Widowing", friend.gifts)
    elseif FRUIT[first] then
        ok, err = huntAnyGift("battleodium", "r6", "Left", "Vileture",
            friend.gifts)
    elseif GEMS[first] then
        ok, err = huntAnyGift("battleodium", "r6", "Left", "Diemond",
            friend.gifts)
    elseif first == "Chaos Diemond" then
        ok, err = huntGift("battleodium", "r6", "Left", "Vileture", "Grapes")
        if ok then
            ok, err = huntGift("battleodium", "r6", "Left", "Diemond", "Diamonds")
        end
        if ok then ok, err = buyGift(first) end
    elseif first == "Cracked Opal" then
        ok, err = huntGift("battleodium", "r6", "Left", "Vileture", "Melons")
        if ok then
            ok, err = huntGift("battleodium", "r6", "Left", "Diemond", "Opals")
        end
        if ok then ok, err = buyGift(first) end
    elseif first == "Blood Roseberry" then
        ok, err = huntGift("battleodium", nil, nil, "Widowing", "Roses")
        if ok then
            ok, err = huntGift("battleodium", "r6", "Left", "Vileture",
                "Strawberries")
        end
        if ok then ok, err = buyGift(first) end
    elseif first == "A Fish" then
        ok, err = fishGift()
    else
        return nil, "unknown gift kind: " .. tostring(first)
    end
    if not ok then return nil, tostring(err) end
    held = heldGift(friend.gifts)
    if not held then return nil, tostring(first) .. " did not land in the bag" end
    return held
end

local function bagRowByName(name)
    local wanted = tostring(name):lower()
    for _, row in pairs(engine.inventory.items or {}) do
        if row.name and tostring(row.name):lower() == wanted then
            return row
        end
    end
    return nil
end

local function handleFriend(friend)
    if bot.travel(friend.map) == false then
        print(LABEL .. ": could not join " .. friend.map .. " for "
            .. friend.npc .. ", skipped")
        return
    end
    local info = friendshipInfo(friend.npc)
    if not info then
        print(LABEL .. ": " .. friend.npc .. " info did not answer, skipped")
        return
    end
    local canTalk = info.talk and friend.npc ~= "Linus"
    if not info.gift and not canTalk then
        print(LABEL .. ": " .. friend.npc .. " daily already done")
        return
    end
    print(LABEL .. ": Daily: Friendship (" .. friend.npc .. ")")
    if canTalk then
        sendFriendship("friendshipTalk")
        sendFriendship("friendshipChoice", 1)
        print(LABEL .. ": talked to " .. friend.npc)
    end
    if info.gift then
        local giftName, giftErr = ensureGift(friend)
        if not giftName then
            print(LABEL .. ": " .. friend.npc .. " gift failed: "
                .. tostring(giftErr))
            return
        end
        local row = bagRowByName(giftName)
        if not row or not row.char_item_id then
            print(LABEL .. ": no CharItemID for " .. giftName .. ", skipped")
            return
        end
        local before = bot.packetSeq()
        engine.send("friendshipGift", row.item_id, row.char_item_id)
        bot.packet("friendshipGift", 1000, before)
        print(LABEL .. ": gifted " .. giftName .. " to " .. friend.npc)
        -- No bank deposit of the leftover stack: later friends take
        -- the same gift, so it stays in the bag for them.
    end
end

local function penguinBadge()
    if not bot.inventory.owns("Happy Penguin") then return end
    if bot.quest(9108).isCompleted() then return end
    local q, err = Shared.acceptQuest(9108, { skip_once = true })
    if not q then
        print(LABEL .. ": quest 9108 did not accept: " .. tostring(err))
        return
    end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        print(LABEL .. ": quest 9108 turn-in failed: " .. tostring(turnErr))
        return
    end
    print(LABEL .. ": Happy Penguin befriended (9108)")
    if bot.inventory.count("Happy Penguin") > 0 then
        bot.inventory.bankDeposit("Happy Penguin")
    end
end

function M.main()
    if not FriendshipStory.main() then
        print(LABEL .. ": Friendship story did not complete")
        return false
    end
    bot.drop.add(GIFT_IDS)
    bot.drop.add(REWARD_NAMES)
    for _, friend in ipairs(FRIENDS) do
        if friend.quest793 and not bot.quest(793).isCompleted() then
            print(LABEL .. ": " .. friend.npc
                .. " skipped (quest 793 not complete)")
        elseif friend.minLevel
            and (tonumber(engine.player.level) or 0) < friend.minLevel then
            print(LABEL .. ": " .. friend.npc .. " skipped (level "
                .. friend.minLevel .. ")")
        else
            handleFriend(friend)
        end
    end
    penguinBadge()
    print(LABEL .. ": complete")
    return true
end

if IS_MAIN then
    M.main()
end

return M
