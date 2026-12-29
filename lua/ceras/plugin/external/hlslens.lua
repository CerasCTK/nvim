local hlslens = require("hlslens")

hlslens.setup()

local start = "<cmd>lua require('hlslens').start()<cr>"

-- Extend existing expression mappings or use native search motions
for _, key in ipairs({ "n", "N", "*", "#", "g*", "g#" }) do
    local map = vim.fn.maparg(key, "n", false, true)

    if next(map) == nil then
        vim.keymap.set("n", key, key .. start, { silent = true })
    elseif (key == "n" or key == "N") and map.buffer == 0 and map.expr == 1 and type(map.callback) == "function" then
        vim.keymap.set("n", key, function()
            return map.callback() .. start
        end, { expr = true, desc = map.desc })
    end
end
