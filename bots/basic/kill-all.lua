--- name: Kill All
--- keywords: basic, kill, monsters, cell, farm

-- Continuously kills every monster in the current cell.

local IS_MAIN = bot.isMain()

local M = {}

local function main()
    bot.checkpoint()
    while true do
        local result = bot.kill(function() return true end, { timeout = 120000 })
        if result ~= "killed" then bot.wait(500) end
    end
end

M.main = main

if IS_MAIN then
    main()
end

return M
