local icons = require("ceras.core.icons")
local builtin = require("statuscol.builtin")

vim.opt.foldcolumn = "1"
vim.opt.fillchars:append({
    foldopen = icons.fold.open,
    foldclose = icons.fold.closed,
    foldsep = " ",
})

local left_click = function(handler)
    return function(args)
        if args.button == "l" then handler(args) end
    end
end

require("statuscol").setup({
    relculright = true,
    ft_ignore = { "neo-tree", "neo-tree-popup", "help", "qf", "checkhealth" },
    bt_ignore = { "nofile", "prompt", "terminal", "quickfix" },
    segments = {
        {
            sign = {
                namespace = { "gitsigns" },
                colwidth = 1,
            },
            click = "v:lua.ScSa",
        },
        {
            sign = {
                name = { ".*" },
                namespace = { ".*" },
            },
            click = "v:lua.ScSa",
        },
        {
            text = { builtin.lnumfunc, " " },
            condition = { true, builtin.not_empty },
        },
        {
            text = { builtin.foldfunc },
            click = "v:lua.ScFa",
        },
        { text = { " " } },
    },
    clickhandlers = {
        gitsigns = left_click(builtin.gitsigns_click),
        ["diagnostic.signs"] = left_click(builtin.diagnostic_click),
        FoldOpen = left_click(builtin.foldopen_click),
        FoldClose = left_click(builtin.foldclose_click),
        FoldOther = function() end,
    },
})
