local dap = require("dap")
local platform = require("ceras.environment.platform")

local function select_program()
    if vim.fn.executable("gdb") == 0 then
        vim.notify("GDB was not found in PATH", vim.log.levels.ERROR, { title = "Debug" })
        return dap.ABORT
    end

    local default = vim.fn.expand("%:p:r") .. (platform.is_windows and ".exe" or "")
    if vim.fn.filereadable(default) == 0 then
        local build = vim.fs.joinpath(vim.fn.getcwd(), "build")
        default = (vim.fn.isdirectory(build) == 1 and build or vim.fn.getcwd()) .. "/"
    end

    local path = vim.fn.input({ prompt = "Executable: ", default = default, completion = "file" })
    if path == "" then return dap.ABORT end

    path = vim.fn.fnamemodify(path, ":p")
    if vim.fn.filereadable(path) == 0 then
        vim.notify("Cannot read executable: " .. path, vim.log.levels.WARN, { title = "Debug" })
        return dap.ABORT
    end

    return path
end

dap.adapters.gdb = {
    type = "executable",
    command = "gdb",
    args = { "-nx", "-q", "-i", "dap" },
}

local launch = {
    name = "Launch with GDB",
    type = "gdb",
    request = "launch",
    program = select_program,
    cwd = "${workspaceFolder}",
}

for _, filetype in ipairs({ "c", "cpp" }) do
    local configs = dap.configurations[filetype] or {}
    local index = #configs + 1
    for i, config in ipairs(configs) do
        if config.type == launch.type and config.name == launch.name then
            index = i
            break
        end
    end

    configs[index] = launch
    dap.configurations[filetype] = configs
end
