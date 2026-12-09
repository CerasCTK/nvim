local compat = require("ceras.environment.compat")

local project_markers = {
    "pyrightconfig.json",
    "pyproject.toml",
    "setup.py",
    "setup.cfg",
    "requirements.txt",
    "Pipfile",
}

local root_markers = { project_markers, ".git" }

-- Neovim 0.11.0 - 0.11.2 does not support grouped root markers.
if compat.has("0.11") and not compat.has("0.11.3") then
    root_markers = vim.list_extend(project_markers, { ".git" })
end

return {
    cmd = { "basedpyright-langserver", "--stdio" },
    filetypes = { "python" },
    root_markers = root_markers,
    settings = {
        basedpyright = {
            analysis = {
                autoSearchPaths = true,
                diagnosticMode = "openFilesOnly",
            },
        },
    },
}
