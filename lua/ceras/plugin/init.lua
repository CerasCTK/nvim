local config = require("ceras.config")

local load_plugin = function(plugin)
    local spec = type(plugin) == "string" and { name = plugin } or plugin

    if spec.enabled == false then return end

    local name = spec.name

    if not name and spec.src then
        name = spec.src:match("([^/]+)/*$")

        if name then
            name = name:gsub("%.git$", "")
        end
    end

    if not name then
        vim.notify("External plugin requires a name or source", vim.log.levels.WARN)
        return
    end

    local ok, err = pcall(vim.cmd.packadd, {
        args = { name },
        bang = true,
    })

    if not ok then
        vim.notify(tostring(err), vim.log.levels.WARN)
        return
    end

    if not spec.config then return end

    local module = "ceras.plugin.external." .. spec.config
    local is_configured, config_err = pcall(require, module)

    if not is_configured then
        vim.notify(tostring(config_err), vim.log.levels.WARN)
    end
end

require("ceras.plugin.builtin")

for _, plugin in ipairs(config.plugin.external) do
    load_plugin(plugin)
end
