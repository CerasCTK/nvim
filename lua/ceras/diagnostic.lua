local compat = require("ceras.environment.compat")
local diagnostic = vim.diagnostic

diagnostic.config({
    severity_sort = true,
    virtual_text = {
        spacing = 2,
        source = "if_many",
    },
    float = { source = true },
})

local jump = function(direction, severity)
    return function()
        if diagnostic.jump then
            diagnostic.jump({
                count = direction * vim.v.count1,
                severity = severity,
            })
        else
            ---@diagnostic disable-next-line: deprecated
            local goto_diagnostic = direction > 0 and diagnostic.goto_next or diagnostic.goto_prev

            goto_diagnostic({
                severity = severity,
                float = false,
            })
        end
    end
end

local keymaps = {
    ["[e"] = {
        action = jump(-1, diagnostic.severity.ERROR),
        desc = "Jump to previous error",
    },
    ["]e"] = {
        action = jump(1, diagnostic.severity.ERROR),
        desc = "Jump to next error",
    },
    ["[w"] = {
        action = jump(-1, diagnostic.severity.WARN),
        desc = "Jump to previous warning",
    },
    ["]w"] = {
        action = jump(1, diagnostic.severity.WARN),
        desc = "Jump to next warning",
    },
    ["<leader>lq"] = {
        action = diagnostic.setqflist,
        desc = "List diagnostics in Quickfix",
    },
}

if not compat.has("0.10") then
    keymaps["[d"] = {
        action = jump(-1),
        desc = "Jump to previous diagnostic",
    }
    keymaps["]d"] = {
        action = jump(1),
        desc = "Jump to next diagnostic",
    }
    keymaps["<c-w>d"] = {
        action = function()
            diagnostic.open_float({ scope = "cursor" })
        end,
        desc = "Show diagnostics at cursor",
    }
end

for key, spec in pairs(keymaps) do
    if next(vim.fn.maparg(key, "n", false, true)) == nil then
        vim.keymap.set("n", key, spec.action, { desc = spec.desc })
    end
end
