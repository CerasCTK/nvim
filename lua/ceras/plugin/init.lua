local config = require("ceras.config")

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
    local ok, err = pcall(vim.cmd.packadd, {
        args = { spec.name },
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

local plugins = {}

for _, plugin in ipairs(config.plugin.external) do
    local spec = normalize_plugin(plugin)

    if spec then
        table.insert(plugins, spec)
        load_plugin(spec)
    end
end

if not vim.pack then return end

vim.api.nvim_create_user_command("PluginInstall", function()
    local specs = {}

    for _, spec in ipairs(plugins) do
        if spec.src then
            table.insert(specs, {
                src = spec.src,
                name = spec.name,
                version = spec.version,
            })
        end
    end

    if #specs == 0 then return end

    local ok, err = pcall(vim.pack.add, specs, {
        load = function() end,
    })

    if not ok then
        vim.notify(tostring(err), vim.log.levels.ERROR)
    end
end, {
    desc = "Install configured external plugins",
})
