local dap = require("dap")
local widgets = require("dap.ui.widgets")
local icons = require("ceras.core.icons").dap

vim.fn.sign_define("DapBreakpoint", { text = icons.breakpoint })
vim.fn.sign_define("DapBreakpointCondition", { text = icons.condition })
vim.fn.sign_define("DapBreakpointRejected", { text = icons.rejected })
vim.fn.sign_define("DapLogPoint", { text = icons.logpoint })
vim.fn.sign_define("DapStopped", { text = icons.stopped })

vim.cmd.runtime("dap/gdb.lua")

vim.api.nvim_create_autocmd("FileType", {
    pattern = "dap-float",
    desc = "Configure debug windows",
    callback = function(event)
        local win = vim.api.nvim_get_current_win()

        vim.api.nvim_win_set_config(win, { border = "rounded" })

        vim.keymap.set("n", "q", "<cmd>close<cr>", {
            buffer = event.buf,
            desc = "Debug: Close window",
        })

        vim.api.nvim_create_autocmd("WinLeave", {
            buffer = event.buf,
            once = true,
            desc = "Close debug window on focus loss",
            callback = vim.schedule_wrap(function()
                if vim.api.nvim_win_is_valid(win) then
                    vim.api.nvim_win_close(win, false)
                end
            end),
        })
    end,
})

local map = function(key, action, desc)
    vim.keymap.set("n", key, action, { desc = "Debug: " .. desc })
end

-- Execution
map("<a-p>", dap.continue, "Start or continue")
map("<a-n>", dap.step_over, "Step over")
map("<a-i>", dap.step_into, "Step into")
map("<a-o>", dap.step_out, "Step out")
map("<leader>og", dap.run_to_cursor, "Run to cursor")
map("<leader>ot", dap.terminate, "Terminate")

-- Breakpoints
map("<a-b>", dap.toggle_breakpoint, "Toggle breakpoint")

map("<leader>oc", function()
    local condition = vim.trim(vim.fn.input("Breakpoint condition: "))
    if condition ~= "" then dap.set_breakpoint(condition) end
end, "Set conditional breakpoint")

map("<leader>oA", function()
    if vim.fn.confirm("Clear all breakpoints?", "&Yes\n&No", 2) == 1 then
        dap.clear_breakpoints()
    end
end, "Clear all breakpoints")

-- Inspection
vim.keymap.set({ "n", "x" }, "<leader>oe", function()
    widgets.hover()
end, { desc = "Debug: Evaluate expression" })

widgets.scopes.after_open = function(view)
    vim.keymap.set("n", "q", view.close, {
        buffer = view.buf,
        desc = "Debug: Close scopes",
    })
end

map("<leader>os", widgets.sidebar(widgets.scopes, {}, "botright 34vsplit").toggle, "Toggle scopes")

map("<leader>of", function()
    widgets.centered_float(widgets.frames)
end, "Show stack frames")

map("<leader>or", function()
    dap.repl.toggle()
end, "Toggle REPL")
