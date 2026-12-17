local color = require("ceras.config").color

if color.background then
    vim.o.background = color.background
end

vim.g.celour_variant = color.variant
vim.cmd.colorscheme(color.scheme)
