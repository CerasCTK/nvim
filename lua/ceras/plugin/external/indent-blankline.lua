local icons = require("ceras.core.icons")
local buffer = require("ceras.core.buffer")
local hooks = require("ibl.hooks")

hooks.register(hooks.type.ACTIVE, function(buf)
    return not buffer.is_large_buffer(buf)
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
