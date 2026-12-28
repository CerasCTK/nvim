local icons = require("ceras.core.icons")
local buffer = require("ceras.core.buffer")
local scope = require("mini.indentscope")

local excluded = {
    "help",
    "checkhealth",
    "man",
    "gitcommit",
    "startuptime",
    "neo-tree",
    "neo-tree-popup",
    "qf",
}

vim.api.nvim_create_autocmd({ "BufWinEnter", "FileType" }, {
    group = vim.api.nvim_create_augroup("CerasIndentScope", { clear = true }),
    desc = "Disable indent guides for special, excluded or large buffers",
    callback = function(args)
        local buf = args.buf
        local bo = vim.bo[buf]

        vim.b[buf].miniindentscope_disable = bo.buftype ~= ""
            or vim.tbl_contains(excluded, bo.filetype)
            or buffer.is_large_buffer(buf)
    end,
})

scope.setup({
    symbol = icons.editor.indent,
    options = {
        try_as_border = true,
    },
    mappings = {
        object_scope = "",
        object_scope_with_border = "",
        goto_top = "",
        goto_bottom = "",
    },
})
