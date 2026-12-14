-- Preserve the original working directory across configuration reloads.
vim.g.ceras_startup_directory = vim.g.ceras_startup_directory or vim.fn.getcwd()

vim.loader.enable()

require("ceras")
