local icons = require("ceras.core.icons")

local wide = function(width)
    return function()
        return vim.o.columns >= width
    end
end

local git_diff = function()
    local stats = vim.b.gitsigns_status_dict

    if not stats then return end

    return {
        added = stats.added,
        modified = stats.changed,
        removed = stats.removed,
    }
end

local theme = function()
    if vim.g.colors_name ~= "celour" then return "auto" end

    local colors = vim.deepcopy(require("lualine.themes.celour"))

    local accents = {
        normal = "Constant",
        insert = "Added",
        visual = "Keyword",
        replace = "DiagnosticError",
        command = "DiagnosticInfo",
        terminal = "Special",
    }

    local bg = vim.api.nvim_get_hl(0, { name = "StatusLine" }).bg

    for mode, group in pairs(accents) do
        local fg = vim.api.nvim_get_hl(0, { name = group, link = false }).fg

        colors[mode].a.bg = ("#%06x"):format(fg)

        if bg then
            colors[mode].c.bg = ("#%06x"):format(bg)
        end
    end

    return colors
end

local mode = function(label)
    if vim.o.columns < 45 then
        return " " .. label:sub(1, 1) .. " "
    end

    local left = math.max(0, math.floor((10 - #label) / 2))

    return ("%-10s"):format((" "):rep(left) .. label)
end

require("lualine").setup({
    options = {
        theme = theme,
        section_separators = "",
        component_separators = "",
        disabled_filetypes = {
            statusline = {
                "alpha",
                "neo-tree-popup",
                "TelescopePrompt",
                "TelescopeResults",
                "checkhealth",
                "qf",
            },
        },
    },
    sections = {
        lualine_a = {
            {
                "mode",
                fmt = mode,
                padding = 0,
            },
        },
        lualine_b = {},
        lualine_c = {
            {
                "branch",
                icon = icons.git.branch,
                cond = wide(80),
            },
            {
                "diff",
                source = git_diff,
                symbols = {
                    added = icons.git.added .. " ",
                    modified = icons.git.changed .. " ",
                    removed = icons.git.removed .. " ",
                },
                cond = wide(120),
            },
            {
                "filetype",
                icon_only = true,
                colored = false,
                padding = { left = 1, right = 0 },
                cond = wide(45),
            },
            {
                "filename",
                path = 1,
                shorting_target = 0,
                padding = { left = 0, right = 1 },
                symbols = {
                    modified = icons.buffer.modified,
                    readonly = icons.buffer.readonly,
                },
                fmt = function(name)
                    name = name:gsub("\\", "/")

                    if vim.o.columns < 120 then
                        return name:match("[^/]+$") or name
                    end

                    return name
                end,
            },
        },
        lualine_x = {
            {
                "diagnostics",
                symbols = {
                    error = icons.diagnostic.error .. " ",
                    warn = icons.diagnostic.warn .. " ",
                    info = icons.diagnostic.info .. " ",
                    hint = icons.diagnostic.hint .. " ",
                },
                cond = wide(55),
            },
            {
                "lsp_status",
                icon = "",
                cond = wide(110),
            },
            {
                "encoding",
                cond = function()
                    local enc = vim.bo.fileencoding

                    return vim.o.columns >= 100
                    and enc ~= ""
                    and enc ~= "utf-8"
                end,
            },
            {
                "fileformat",
                symbols = {
                    unix = "LF",
                    dos = "CRLF",
                    mac = "CR",
                },
                cond = function()
                    return vim.o.columns >= 100
                    and vim.bo.buftype == ""
                end,
            },
            {
                "filetype",
                icons_enabled = false,
                cond = wide(85),
            },
        },
        lualine_y = {
            function()
                return vim.o.columns >= 70 and "%l:%v  %p%%" or "%l:%v"
            end,
        },
        lualine_z = {},
    },
    extensions = { "neo-tree" },
})

vim.opt.showmode = false
