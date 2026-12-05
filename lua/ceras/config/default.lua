local platform = require("ceras.environment.platform")
local compat = require("ceras.environment.compat")

return {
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
