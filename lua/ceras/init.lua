local compat = require("ceras.environment.compat")
local config = require("ceras.config")

-- Experimental features
if
    config.plugin.mode == "native"
    and config.experimental.ui2
    and compat.has("0.12")
    and #vim.api.nvim_list_uis() > 0
then
    local ok, ui2 = pcall(require, "vim._core.ui2")

    if
        ok
        and pcall(ui2.enable, {
            msg = {
                targets = {
                    progress = "msg",
                },
                msg = {
                    timeout = 2000,
                },
            },
        })
    then
        vim.opt.cmdheight = 0
    end
end

require("ceras.option")
require("ceras.keymap")
require("ceras.autocmd")
require("ceras.diagnostic")
require("ceras.plugin")
require("ceras.lsp")
