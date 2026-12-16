local lsp = require("ceras.core.lsp")

return {
    cmd = { "lua-language-server" },
    filetypes = { "lua" },
    root_markers = lsp.normalize_root_markers({
        { ".luarc.json", ".luarc.jsonc" },
        ".git",
    }),
    settings = {},
    before_init = function(_, config)
        if not config.root_dir then return end

        local root = vim.uv.fs_realpath(vim.fn.stdpath("config"))
        if not root or vim.uv.fs_realpath(config.root_dir) ~= root then return end

        config.settings.Lua = vim.tbl_deep_extend("keep", config.settings.Lua or {}, {
            workspace = {
                library = vim.api.nvim_get_runtime_file("lua", true),
            },
        })
    end,
}
