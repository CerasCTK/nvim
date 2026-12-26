local config_start = vim.uv.hrtime()

-- Preserve the original working directory across configuration reloads.
vim.g.ceras_startup_directory = vim.g.ceras_startup_directory or vim.fn.getcwd()

vim.loader.enable()

require("ceras")

vim.g.ceras_config_ms = (vim.uv.hrtime() - config_start) / 1e6
