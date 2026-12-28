local PANEL_WIDTH = 40
local FULL_HEIGHT = 24
local FOOTER_GAP = 3
local FULL_BUTTON_WIDTH, SHORT_BUTTON_WIDTH = 23, 11

-- Alpha counts a string as one row when positioning buttons.
local header = {
    " ██████╗███████╗██████╗  █████╗ ███████╗",
    "██╔════╝██╔════╝██╔══██╗██╔══██╗██╔════╝",
    "██║     █████╗  ██████╔╝███████║███████╗",
    "██║     ██╔══╝  ██╔══██╗██╔══██║╚════██║",
    "╚██████╗███████╗██║  ██║██║  ██║███████║",
    " ╚═════╝╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝",
}

local restore_session = function()
    local directory = vim.fs.joinpath(vim.fn.stdpath("state"), "sessions")
    local sessions = vim.fn.globpath(directory, "*.vim", false, true)

    if #sessions == 0 then
        vim.notify("No sessions in " .. directory, vim.log.levels.INFO, { title = "Restore session" })
        return
    end

    vim.ui.select(sessions, {
        prompt = "Restore session",
        format_item = function(path) return vim.fn.fnamemodify(path, ":t:r") end,
    }, function(path)
        if not path then return end

        local ok, err = pcall(vim.cmd.source, vim.fn.fnameescape(path))
        if not ok then vim.notify(tostring(err), vim.log.levels.ERROR, { title = "Restore session" }) end
    end)
end

local button = function(width, key, icon, label, compact, action)
    local icon_group = vim.fn.hlexists("AlphaIcon") == 1 and "AlphaIcon" or "AlphaShortcut"
    local text = "  " .. icon .. "  " .. label

    local highlight

    if width >= FULL_BUTTON_WIDTH then
        highlight = { { icon_group, 2, 2 + #icon }, { "AlphaButtons", 2 + #icon, -1 } }
    elseif width >= SHORT_BUTTON_WIDTH then
        text = "  " .. compact
        highlight = "AlphaButtons"
    else
        text, width = "", 1
    end

    return {
        type = "button",
        val = text,
        on_press = action,
        opts = {
            position = "center",
            width = width,
            shortcut = key,
            align_shortcut = "right",
            cursor = 1,
            hl = highlight,
            hl_shortcut = "AlphaShortcut",
            keymap = { "n", key, action, { silent = true, nowait = true, desc = label } },
        },
    }
end

local show_dashboard = function()
    if
        #vim.api.nvim_list_uis() == 0
        or vim.fn.argc(-1) > 0
        or vim.v.this_session ~= ""
        or vim.v.errmsg ~= ""
        or vim.bo.buftype ~= ""
        or vim.bo.filetype ~= ""
        or vim.bo.modified
        or vim.api.nvim_buf_get_name(0) ~= ""
    then
        return
    end

    for _, arg in ipairs(vim.v.argv) do
        if arg == "-" or arg:sub(1, 1) == "+" or arg:match("^%-[cSsltq]") then return end
    end

    local alpha = require("alpha")
    local pick = require("ceras.core.picker").open
    local icons = require("ceras.core.icons").dashboard

    local actions = {
        { "n", icons.new, "New file", "New", function() vim.cmd("enew | startinsert") end },
        { "f", icons.files, "Find file", "Files", function() pick("find_files") end },
        { "g", icons.grep, "Find text", "Grep", function() pick("live_grep") end },
        { "r", icons.recent, "Recent files", "Recent", function() pick("oldfiles") end },
        { "s", icons.session, "Restore session", "Session", restore_session },
        { "q", icons.quit, "Quit", "Quit", vim.schedule_wrap(function() vim.cmd("qa") end) },
    }

    local version = vim.version()
    local short_footer = ("Neovim %d.%d.%d"):format(version.major, version.minor, version.patch)
    local footer = short_footer

    if vim.g.ceras_config_ms then
        footer = footer .. ("  ·  Config %.1f ms"):format(vim.g.ceras_config_ms)
    end

    local layout = function()
        local width = math.max(1, math.min(PANEL_WIDTH, vim.o.columns - 2))
        local height = vim.o.lines - vim.o.cmdheight
        local full = width == PANEL_WIDTH and height >= FULL_HEIGHT
        local buttons = {}
        for _, item in ipairs(actions) do
            table.insert(buttons, button(width, unpack(item)))
        end

        local menu = { type = "group", val = buttons, opts = { spacing = full and 1 or 0 } }
        if height < #buttons + 4 or width < #short_footer then return { menu } end

        -- Alpha adds spacing after the last button too.
        local gap = full and FOOTER_GAP - 1 or math.min(FOOTER_GAP, height - #buttons - 3)
        return {
            { type = "text", val = full and header or "C E R A S", opts = { position = "center", hl = "AlphaHeader" } },
            { type = "padding", val = full and 2 or 1 },
            menu,
            { type = "padding", val = gap },
            {
                type = "text",
                val = full and footer or short_footer,
                opts = { position = "center", hl = "AlphaFooter" },
            },
        }
    end

    vim.api.nvim_create_autocmd("User", {
        pattern = "AlphaReady",
        desc = "Configure the dashboard window and disable scrolling",
        callback = function()
            vim.b.miniindentscope_disable = true

            vim.opt_local.statuscolumn = ""
            vim.wo.scrolloff, vim.wo.sidescrolloff = 0, 0
            for _, key in ipairs({
                "h",
                "l",
                "<Left>",
                "<Right>",
                "<ScrollWheelUp>",
                "<ScrollWheelDown>",
                "<ScrollWheelLeft>",
                "<ScrollWheelRight>",
                "<C-d>",
                "<C-u>",
                "<C-f>",
                "<C-b>",
            }) do
                vim.keymap.set("n", key, "<Nop>", { buffer = true, desc = "Disable dashboard navigation with " .. key })
            end

            local status, tabs = vim.o.laststatus, vim.o.showtabline
            vim.o.laststatus, vim.o.showtabline = 0, 0

            vim.api.nvim_create_autocmd("User", {
                pattern = "AlphaClosed",
                desc = "Restore the statusline and tabline after closing the dashboard",
                once = true,
                callback = function()
                    -- No need to redraw the bars during shutdown.
                    if vim.v.exiting ~= vim.NIL then return end
                    vim.o.laststatus, vim.o.showtabline = status, tabs
                end,
            })
        end,
    })

    alpha.setup({
        opts = { noautocmd = true, autostart = false },
        layout = { { type = "group", val = layout, opts = { position = "v_center" } } },
    })
    alpha.start(true)
end

vim.api.nvim_create_autocmd("VimEnter", {
    once = true,
    nested = true,
    desc = "Show the dashboard on empty startup",
    callback = show_dashboard,
})
