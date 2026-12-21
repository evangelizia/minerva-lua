--- name: Class Use Set Test
--- keywords: test, class, useset, use set, class set, sets, farm, solo, dodge
--- select[Role]: farm, solo, dodge

-- Test for Class.useSet (lib/class): prints the saved sets and
-- the worn class, calls useSet for the selected role, then
-- prints the worn class again with a PASS/FAIL verdict.
-- Unset or unavailable sets are a PASS when the current class
-- is kept, matching useSet's keeping-current behaviour; a set
-- class must be worn afterwards to pass.

local IS_MAIN = bot.isMain()

local M = {}
local Class = require("lib.class")

local LABEL = "ClassUseSetTest"
local ROLES = { "farm", "solo", "dodge" }

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function nameKey(text)
    return tostring(text or ""):lower()
end

local function wornItemId()
    local worn = engine.inventory.equipped["ar"]
    return worn and worn.item_id or nil
end

local function printSets()
    if type(engine.sets) ~= "function" then
        print(LABEL .. ": engine.sets() unavailable (pre-sets client)")
        return nil
    end
    local called, sets = pcall(engine.sets)
    if not called or type(sets) ~= "table" then
        print(LABEL .. ": engine.sets() unavailable")
        return nil
    end
    for _, role in ipairs(ROLES) do
        local entry = sets[role]
        if entry and entry.name ~= nil and entry.name ~= "" then
            print(LABEL .. ": set " .. role .. " = " .. tostring(entry.name)
                .. " (" .. tostring(entry.item_id) .. ")")
        else
            print(LABEL .. ": set " .. role .. " = (unset)")
        end
    end
    return sets
end

function M.main()
    local role = input("Role", "farm"):lower()
    local sets = printSets()
    local beforeName = Class.wornClassName() or bot.player.class
    local beforeId = wornItemId()
    print(LABEL .. ": before: " .. tostring(beforeName)
        .. " (" .. tostring(beforeId) .. ")")

    local ok, err = Class.useSet(role)

    local afterName = Class.wornClassName() or bot.player.class
    local afterId = wornItemId()
    print(LABEL .. ": after: " .. tostring(afterName)
        .. " (" .. tostring(afterId) .. ")")
    print(LABEL .. ": useSet(\"" .. role .. "\") -> " .. tostring(ok)
        .. (err and (" (" .. tostring(err) .. ")") or ""))

    local entry = sets and sets[role] or nil
    local pass
    if not entry or entry.name == nil or entry.name == "" then
        pass = ok == true and afterId == beforeId
    else
        pass = ok == true
            and (afterId == entry.item_id
                or nameKey(afterName) == nameKey(entry.name))
    end
    print(LABEL .. ": " .. (pass and "PASS" or "FAIL")
        .. " (role " .. role .. ")")
    return pass
end

if IS_MAIN then
    M.main()
end

return M
