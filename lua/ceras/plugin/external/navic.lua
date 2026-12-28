local navic = require("nvim-navic")
local lib = require("nvim-navic.lib")
local icons = require("ceras.core.icons")

navic.setup({
    lsp = { auto_attach = true },
    separator = " " .. icons.separator.arrow .. " ",
    depth_limit = 4,
    lazy_update_context = true,
})

-- selene: allow(global_usage)
_G.CerasNavicLocation = function()
    local buf = vim.api.nvim_get_current_buf()

    if not navic.is_available(buf) then return "" end

    -- Navic shares context across windows displaying the same buffer.
    lib.update_context(buf)

    return navic.get_location(nil, buf)
end

local winbar = " %t  %{%v:lua.CerasNavicLocation()%}"

vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter", "FileType" }, {
    group = vim.api.nvim_create_augroup("CerasWinbar", { clear = true }),
    desc = "Show the Navic winbar in regular file windows",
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
