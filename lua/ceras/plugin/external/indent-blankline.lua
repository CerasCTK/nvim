local icons = require("ceras.core.icons")
local treesitter = require("ceras.core.treesitter")
local hooks = require("ibl.hooks")

hooks.register(hooks.type.ACTIVE, function(buf)
    return not treesitter.is_large_buffer(buf)
end)

require("ibl").setup({
    indent = {
        char = icons.editor.indent,
        tab_char = icons.editor.indent,
    },
    scope = { enabled = false },
    exclude = {
        filetypes = {
            "neo-tree",
            "neo-tree-popup",
            "startuptime",
            "qf",
        },
    },
})
