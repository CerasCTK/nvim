local platform = require("ceras.environment.platform")

return {
    workspace = {
        default_mode = "auto",
        parent_directory = platform.is_windows and "~/Workspace" or "~/workspace",
    },
    plugin = {
        external = {},
    },
    experimental = {
        ui2 = true,
    },
}
