local M = {}

local package_path = vim.fs.joinpath(vim.fn.stdpath("data"), "site")
local pack_path = vim.fs.joinpath(package_path, "pack", "core", "opt")
local manager_path = vim.fs.joinpath(package_path, "pack", "ceras", "opt", "mini.deps")

local deps

local setup_deps = function(install)
    local ok, result = pcall(function()
        if vim.fn.isdirectory(manager_path) == 0 then
            if not install then return end

            if vim.fn.executable("git") ~= 1 then
                error("Git is required to install mini.deps")
            end

            vim.fn.mkdir(vim.fs.dirname(manager_path), "p")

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

M.setup = function(plugins)
    if vim.pack then return end

    for _, spec in ipairs(plugins) do
        if spec.src then
            deps = setup_deps(true)
            return
        end
    end

    deps = setup_deps(false)
end

M.load = function(spec, mode)
    if mode == "online" and spec.src and (vim.pack or deps) then
        local is_ok, result = pcall(function()
            if vim.pack then
                vim.pack.add({ get_pack_spec(spec) }, { load = false })

                return vim.fn.isdirectory(vim.fs.joinpath(pack_path, spec.name)) == 1
            end

            deps.add(get_deps_spec(spec), { bang = true })

            return true
        end)

        if is_ok and result then return true end

        if not is_ok then
            vim.notify(tostring(result), vim.log.levels.WARN)
        end
    end

    return pcall(vim.cmd.packadd, {
        args = { spec.name },
        bang = true,
    })
end

return M
