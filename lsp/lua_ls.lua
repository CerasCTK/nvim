local lsp = require("ceras.core.lsp")

return {
    cmd = { "lua-language-server" },
    filetypes = { "lua" },
    root_markers = lsp.normalize_root_markers({
        { ".luarc.json", ".luarc.jsonc" },
        ".git",
    }),
}
