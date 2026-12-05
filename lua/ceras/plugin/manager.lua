local M = {}

local package_path = vim.fn.stdpath("data") .. "/site"
local pack_path = package_path .. "/pack/core/opt"
local deps_path = package_path .. "/pack/deps/opt"
local manager_path = package_path .. "/pack/ceras/opt/mini.deps"

local deps
local pack_plugins

local setup_deps = function(install)
    local ok, result = pcall(function()
        if vim.fn.isdirectory(manager_path) == 0 then
            if not install then return end

            if vim.fn.executable("git") ~= 1 then
                error("Git is required to install mini.deps")
            end

            vim.fn.mkdir(vim.fn.fnamemodify(manager_path, ":h"), "p")

            local output = vim.fn.system({
                "git",
                "clone",
                "--depth", "1",
                "--branch", "v0.17.0",
                "https://github.com/nvim-mini/mini.deps",
                manager_path,
            })

            if vim.v.shell_error ~= 0 then
                error(output)
            end
        end

        vim.cmd.packadd({ args = { "mini.deps" }, bang = true })

        local manager = require("mini.deps")

        manager.setup({
            path = {
                package = package_path,
            },
        })

        return manager
    end)

    if not ok then
        vim.notify(tostring(result), vim.log.levels.WARN)
        return
    end

    return result
end

local get_deps_spec = function(spec)
    return {
        source = spec.src,
        name = spec.name,
        checkout = spec.version,
    }
end

local get_pack_spec = function(spec)
    return {
        src = spec.src,
        name = spec.name,
        version = spec.version,
    }
end

local get_pack_plugins = function()
    local lock_path = vim.fn.stdpath("config") .. "/nvim-pack-lock.json"

    if vim.fn.filereadable(lock_path) == 0 then return end
    if vim.fn.isdirectory(pack_path) == 0 then return end

    local lock = vim.json.decode(table.concat(vim.fn.readfile(lock_path), "\n"))

    if type(lock) ~= "table" or type(lock.plugins) ~= "table" then return end

    for name, plugin in pairs(lock.plugins) do
        if type(name) ~= "string" or type(plugin) ~= "table" then return end
        if type(plugin.src) ~= "string" or type(plugin.rev) ~= "string" then return end
        if vim.fn.isdirectory(pack_path .. "/" .. name) == 0 then return end
    end

    for name, kind in vim.fs.dir(pack_path) do
        if kind ~= "directory" or not lock.plugins[name] then return end
    end

    return lock.plugins
end

M.setup = function()
    if vim.pack then
        local ok, result = pcall(get_pack_plugins)

        if ok then
            pack_plugins = result
        else
            vim.notify(tostring(result), vim.log.levels.WARN)
        end

        return
    end

    deps = setup_deps(false)
end

M.load = function(spec)
    local registered = pack_plugins and pack_plugins[spec.name]

    if registered and spec.src == registered.src then
        local ok, err = pcall(vim.pack.add, {
            get_pack_spec(spec),
        }, { load = false })

        if ok then return true end

        vim.notify(tostring(err), vim.log.levels.WARN)
    end

    local is_managed = deps and vim.fn.isdirectory(deps_path .. "/" .. spec.name) == 1

    if is_managed then
        return pcall(deps.add, get_deps_spec(spec), { bang = true })
    end

    return pcall(vim.cmd.packadd, {
        args = { spec.name },
        bang = true,
    })
end

M.install = function(plugins)
    local specs = {}

    for _, spec in ipairs(plugins) do
        if spec.src then
            table.insert(specs, spec)
        end
    end

    if #specs == 0 then return end

    if vim.pack then
        local pack_specs = {}

        for _, spec in ipairs(specs) do
            table.insert(pack_specs, get_pack_spec(spec))
        end

        local ok, err = pcall(vim.pack.add, pack_specs, {
            load = function() end,
        })

        if not ok then
            vim.notify(tostring(err), vim.log.levels.ERROR)
        end

        return
    end

    deps = deps or setup_deps(true)

    if not deps then return end

    for _, spec in ipairs(specs) do
        local ok, err = pcall(deps.add, get_deps_spec(spec), {
            bang = true,
        })

        if not ok then
            vim.notify(tostring(err), vim.log.levels.ERROR)
        end
    end
end

return M
