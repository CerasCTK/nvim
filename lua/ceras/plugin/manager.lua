local M = {}

local package_path = vim.fn.stdpath("data") .. "/site"
local deps_path = package_path .. "/pack/deps/opt"
local manager_path = package_path .. "/pack/ceras/opt/mini.deps"

local deps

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

M.setup = function()
    if vim.pack then return end

    deps = setup_deps(false)
end

M.load = function(spec)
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
            table.insert(pack_specs, {
                src = spec.src,
                name = spec.name,
                version = spec.version,
            })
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
