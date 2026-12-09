local lsp = require("ceras.core.lsp")

return {
    cmd = { "clangd" },
    filetypes = { "c", "cpp" },
    root_markers = lsp.normalize_root_markers({
        {
            ".clangd",
            "compile_commands.json",
            "compile_flags.txt",
        },
        ".git",
    }),
    capabilities = {
        general = {
            positionEncodings = { "utf-16" },
        },
    },
}
