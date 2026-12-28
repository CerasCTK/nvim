---@module "window-picker.init"
local picker = require("window-picker")

picker.setup({
    hint = "floating-big-letter",
    show_prompt = false,

    filter_rules = {
        bo = {
            filetype = {
                "help",
                "checkhealth",
                "man",
                "startuptime",
                "neo-tree",
                "neo-tree-popup",
                "notify",
                "qf",
            },
            buftype = {
                "nofile",
                "prompt",
                "terminal",
                "quickfix",
            },
        },
    },

    picker_config = {
        handle_mouse_click = true,
    },
})
