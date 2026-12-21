require("lualine").setup({
    options = {
        theme = function()
            if vim.g.colors_name == "celour" then
                return require("lualine.themes.celour")
            end

            return "auto"
        end,
        section_separators = "",
        component_separators = "",
        disabled_filetypes = {
            statusline = {
                "neo-tree-popup",
                "checkhealth",
                "qf",
            },
        },
    },
    sections = {
        lualine_b = { "branch", "diagnostics" },
        lualine_c = { { "filename", path = 1 } },
        lualine_x = { "filetype" },
    },
    extensions = { "neo-tree" },
})

vim.opt.showmode = false
