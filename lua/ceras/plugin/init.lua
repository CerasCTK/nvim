local config = require("ceras.config")
local manager = require("ceras.plugin.manager")

local normalize_plugin = function(plugin)
    local spec = type(plugin) == "string" and { name = plugin } or vim.deepcopy(plugin)

    if spec.enabled == false then return end

    if not spec.name and spec.src then
        local name = spec.src:match("([^/]+)/*$")

        if name then
            spec.name = name:gsub("%.git$", "")
        end
    end

    if not spec.name then
        vim.notify("External plugin requires a name or source", vim.log.levels.WARN)
        return
    end

    return spec
end

local load_plugin = function(spec)
    local ok, err = manager.load(spec)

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

manager.setup()

local plugins = {}

for _, plugin in ipairs(config.plugin.external) do
    local spec = normalize_plugin(plugin)

    if spec then
        table.insert(plugins, spec)
        load_plugin(spec)
    end
end

vim.api.nvim_create_user_command("PluginInstall", function()
    manager.install(plugins)
end, {
    desc = "Install configured external plugins",
})
