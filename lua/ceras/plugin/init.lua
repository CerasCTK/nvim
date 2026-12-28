local config = require("ceras.config")

require("ceras.plugin.builtin")

local mode = config.plugin.mode
local color = config.color

if color.background then
    vim.o.background = color.background
end

if mode ~= "native" and mode ~= "offline" and mode ~= "online" then
    vim.notify(
        "Invalid plugin mode: " .. tostring(mode) .. ". Falling back to native.",
        vim.log.levels.WARN,
        { title = "Plugins" }
    )
    mode = "native"
end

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
        vim.notify("External plugin requires a name or source", vim.log.levels.WARN, { title = "Plugins" })
        return
    end

    return spec
end

local load_plugin = function(plugin)
    local spec = normalize_plugin(plugin)
    if not spec then return end

    local manager = require("ceras.plugin.manager")
    local ok, err = manager.load(spec, mode)

    if not ok then
        vim.notify(tostring(err), vim.log.levels.WARN, { title = "Load plugin: " .. spec.name })
        return
    end

    if not spec.config then return true end

    local module = "ceras.plugin.external." .. spec.config
    local is_configured, config_err = pcall(require, module)

    if not is_configured then
        vim.notify(tostring(config_err), vim.log.levels.WARN, { title = "Configure plugin: " .. spec.name })
    end

    return is_configured
end

-- Apply the selected theme before external plugins read its highlights.
local scheme = color.scheme
for _, plugin in ipairs(config.plugin.external) do
    if type(plugin) == "table" and plugin.colorscheme == scheme then
        if mode == "native" or not load_plugin(plugin) then scheme = "default" end
        break
    end
end

local ok, err = pcall(vim.cmd.colorscheme, scheme)
if not ok then
    vim.notify(tostring(err), vim.log.levels.WARN, { title = "Colorscheme" })
    vim.cmd.colorscheme("default")
end

if mode == "native" then return end

for _, plugin in ipairs(config.plugin.external) do
    if type(plugin) == "string" or not plugin.colorscheme then
        load_plugin(plugin)
    end
end
