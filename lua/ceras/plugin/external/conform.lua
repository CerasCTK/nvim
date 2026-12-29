local conform = require("conform")
local config = require("ceras.config")

require("editorconfig").properties.nvim_format_on_save = function(_, value)
    if value ~= "true" and value ~= "false" then
        error("Invalid nvim_format_on_save: " .. value, 0)
    end
end

local need_format_on_save = function(bufnr)
    local buf = vim.b[bufnr]

    if buf.format_on_save ~= nil then return buf.format_on_save end
    if vim.g.format_on_save ~= nil then return vim.g.format_on_save end

    local editorconfig = buf.editorconfig or {}
    if editorconfig.nvim_format_on_save ~= nil then
        return editorconfig.nvim_format_on_save == "true"
    end

    return config.editor.format_on_save
end

conform.setup({
    formatters_by_ft = {
        c = { "clang-format" },
        cpp = { "clang-format" },
        lua = { "stylua" },
        python = { "ruff_organize_imports", "ruff_format" },
    },
    format_on_save = function(bufnr)
        if need_format_on_save(bufnr) then
            return { timeout_ms = 1000 }
        end
    end,
})

local format = function()
    if not vim.bo.modifiable then
        vim.notify("Buffer is not modifiable", vim.log.levels.WARN, { title = "Format" })
        return
    end

    -- Skip special buffers and Visual Block mode (Ctrl-V).
    if vim.bo.buftype ~= "" or vim.fn.mode() == "\22" then return end

    local filename = vim.fn.expand("%:~:.")
    if filename == "" then filename = "[No Name]" end

    conform.format({ async = true }, function(err, did_edit)
        if err then return end

        local status = did_edit and "formatted" or "already formatted"
        local message = ('"%s" %s'):format(filename, status)
        vim.api.nvim_echo({ { message } }, false, {})
    end)
end

vim.api.nvim_create_user_command("Format", format, { desc = "Format buffer" })

vim.keymap.set({ "n", "x" }, "<leader>cf", format, { desc = "Format buffer or selection" })

vim.keymap.set("n", "<leader>tf", function()
    vim.b.format_on_save = not need_format_on_save(0)

    local state = vim.b.format_on_save and "enabled" or "disabled"
    vim.notify("Format on save (buffer): " .. state, vim.log.levels.INFO, { title = "Format" })
end, { desc = "Toggle format on save for current buffer" })

vim.keymap.set("n", "<leader>tF", function()
    if vim.g.format_on_save == nil then vim.g.format_on_save = need_format_on_save(0) end
    vim.g.format_on_save = not vim.g.format_on_save

    for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
        vim.b[bufnr].format_on_save = nil
    end

    local state = vim.g.format_on_save and "enabled" or "disabled"
    vim.notify("Format on save (global): " .. state, vim.log.levels.INFO, { title = "Format" })
end, { desc = "Toggle format on save for all buffers" })
