local icons = require("ceras.core.icons")
local compat = require("ceras.environment.compat")

require("noice").setup({
    cmdline = {
        format = {
            filter = { icon = icons.cmdline.shell },
        },
    },
    popupmenu = { enabled = false },
    notify = { view = "notify" },
    lsp = {
        progress = {
            view = "mini",
            format_done = {
                { icons.progress.done .. " ", hl_group = "NoiceLspProgressSpinner" },
                { "{data.progress.title} ", hl_group = "NoiceLspProgressTitle" },
                { "{data.progress.client}", hl_group = "NoiceLspProgressClient" },
            },
        },
        hover = { enabled = false },
        signature = { enabled = false },
    },
    views = {
        cmdline_popup = {
            win_options = { winhighlight = { Normal = "NormalFloat" } },
            position = { row = 4, col = "50%" },
        },
    },
    routes = {
        {
            filter = {
                event = "msg_show",
                any = {
                    { find = "written$" },
                    { find = "%d+L, %d+B" },
                    { find = "; after #%d+" },
                    { find = "; before #%d+" },
                },
            },
            view = "mini",
        },
    },
})

-- Preserve repeated confirmation dialogs and handle prompt redraws.
-- https://github.com/folke/noice.nvim/pull/1230
if compat.has("0.11") then
    local cmdline = require("noice.ui.cmdline")
    local manager = require("noice.message.manager")
    local state = require("noice.ui.state")
    local show = cmdline.on_show
    local pending

    cmdline.on_show = function(event, content, pos, firstc, prompt, ...)
        local message = cmdline.confirm_message

        if message then
            cmdline.confirm_message = nil

            -- Keep confirmation buttons on a separate line.
            -- https://github.com/folke/noice.nvim/issues/1198
            if message.kind == "confirm" and message:last_line():content():find("%S") then
                message:newline()
            end

            message:append(prompt)
            pending = { message = message, prompt = prompt }
        elseif not pending or pending.prompt ~= prompt or prompt == "" then
            pending = nil
            return show(event, content, pos, firstc, prompt, ...)
        end

        local current = pending
        current.hidden = false
        manager.add(current.message)

        cmdline._on_hide = function()
            current.hidden = true
            state.clear("msg_show")

            vim.schedule(function()
                if current.hidden then
                    manager.remove(current.message)
                end
            end)
        end
    end
end
