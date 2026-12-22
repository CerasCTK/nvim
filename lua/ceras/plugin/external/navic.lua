local navic = require("nvim-navic")
local icons = require("ceras.core.icons")

navic.setup({
    lsp = { auto_attach = true },
    separator = " " .. icons.ui.arrow .. " ",
    depth_limit = 4,
})

local winbar = " %t  %{%v:lua.require'nvim-navic'.get_location()%}"

vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter", "FileType" }, {
    group = vim.api.nvim_create_augroup("CerasWinbar", { clear = true }),
    callback = function(args)
        if args.buf ~= vim.api.nvim_get_current_buf() then return end

        local show = vim.bo.buftype == ""
        and vim.api.nvim_buf_get_name(args.buf) ~= ""
        and vim.api.nvim_win_get_config(0).relative == ""

        if show and vim.wo.winbar == "" then
            vim.wo.winbar = winbar
        elseif not show and vim.wo.winbar == winbar then
            vim.wo.winbar = ""
        end
    end,
})
