local platform = require("ceras.environment.platform")
local compat = require("ceras.environment.compat")

local config = {
    workspace = {
        default_mode = "auto",
        parent_directory = platform.is_windows and "~/Workspace" or "~/workspace",
    },
    plugin = {
        external = {
            {
                src = "https://github.com/nvim-treesitter/nvim-treesitter",
                version = "main",
                enabled = compat.has("0.12"),
                config = "treesitter",
            },
        },
    },
    experimental = {
        ui2 = true,
    },
}

local custom_config_path = vim.fn.stdpath("config") .. "/custom.config.lua"

if vim.fn.filereadable(custom_config_path) == 0 then
    return config
end

local ok, custom_config = pcall(dofile, custom_config_path)

if not ok then
    vim.notify(tostring(custom_config), vim.log.levels.WARN, { title = "Custom configuration" })
    return config
end

if type(custom_config) ~= "table" then
    vim.notify("Custom configuration must return a table", vim.log.levels.WARN, { title = "Custom configuration" })
    return config
end

return vim.tbl_deep_extend("force", config, custom_config)
