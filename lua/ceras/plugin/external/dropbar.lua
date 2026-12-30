local icons = require("ceras.core.icons")
local default_enable = require("dropbar.configs").opts.bar.enable

require("dropbar").setup({
    icons = {
        ui = {
            bar = { separator = " " .. icons.separator.arrow .. " " },
        },
    },
    sources = {
        path = { max_depth = 1 },
    },
    bar = {
        hover = false,
        enable = function(buf, win, info)
            if not default_enable(buf, win, info) then
                return false
            end

            -- TermOpen can fire before ToggleTerm sets the filetype.
            local terminals = package.loaded["toggleterm.terminal"]
            if terminals and vim.bo[buf].buftype == "terminal" then
                return terminals.find(function(term)
                    return term.bufnr == buf
                end) == nil
            end

            return true
        end,
    },
})
