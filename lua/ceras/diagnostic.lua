local navigation = require("ceras.core.navigation")
local icons = require("ceras.core.icons")
local diagnostic = vim.diagnostic

diagnostic.config({
    severity_sort = true,
    signs = {
        text = {
            [diagnostic.severity.ERROR] = icons.diagnostic.error,
            [diagnostic.severity.WARN] = icons.diagnostic.warn,
            [diagnostic.severity.INFO] = icons.diagnostic.info,
            [diagnostic.severity.HINT] = icons.diagnostic.hint,
        },
    },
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

            for _ = 1, vim.v.count1 do
                goto_diagnostic({
                    severity = severity,
                    float = false,
                })
            end
        end
    end
end

local keymaps = {
    ["[e"] = {
        action = navigation.motion("[e", jump(-1, diagnostic.severity.ERROR)),
        desc = "Jump to previous error",
    },
    ["]e"] = {
        action = navigation.motion("]e", jump(1, diagnostic.severity.ERROR)),
        desc = "Jump to next error",
    },
    ["[w"] = {
        action = navigation.motion("[w", jump(-1, diagnostic.severity.WARN)),
        desc = "Jump to previous warning",
    },
    ["]w"] = {
        action = navigation.motion("]w", jump(1, diagnostic.severity.WARN)),
        desc = "Jump to next warning",
    },
    ["<leader>lq"] = {
        action = diagnostic.setqflist,
        desc = "List diagnostics in Quickfix",
    },
}

for key, spec in pairs(keymaps) do
    if next(vim.fn.maparg(key, "n", false, true)) == nil then
        vim.keymap.set("n", key, spec.action, { desc = spec.desc })
    end
end
