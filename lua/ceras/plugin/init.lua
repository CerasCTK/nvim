local config = require("ceras.config")

require("ceras.plugin.builtin")

for _, name in ipairs(config.plugin.external) do
    local ok, err = pcall(vim.cmd.packadd, { args = { name }, bang = true })

    if not ok then
        vim.notify(err, vim.log.levels.WARN)
    end
end
