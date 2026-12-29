local hlslens = require("hlslens")

hlslens.setup({
    -- Keep search hints consistent with the directional mappings in keymap.lua.
    override_lens = function(render, positions, nearest, index, offset)
        local hint = ""
        if offset ~= 0 then
            local count = math.abs(offset)
            local key = offset > 0 and "n" or "N"
            hint = (count > 1 and tostring(count) or "") .. key .. " "
        end

        local label = nearest and ("%d/%d"):format(index, #positions) or tostring(index)
        local group = nearest and "HlSearchLensNear" or "HlSearchLens"
        local chunks = { { " " }, { "[" .. hint .. label .. "]", group } }
        local row, col = unpack(positions[index])
        render.setVirt(0, row - 1, col - 1, chunks, nearest)
    end,
})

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
