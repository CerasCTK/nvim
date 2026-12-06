local platform = require("ceras.environment.platform")
local treesitter = require("ceras.core.treesitter")

if platform.is_windows
    and vim.env.CC == nil
    and vim.fn.executable("cl.exe") ~= 1
    and pcall(require, "nvim-treesitter")
then
    if vim.fn.executable("gcc") == 1 then
        vim.env.CC = "gcc"
    elseif vim.fn.executable("clang") == 1 then
        vim.env.CC = "clang"
    end
end

local is_native_indentexpr = function(bufnr)
    if vim.bo[bufnr].indentexpr == "" then return false end

    local info = vim.api.nvim_get_option_info2("indentexpr", {
        buf = bufnr,
        scope = "local",
    })

    -- Non-positive script IDs cannot reliably identify a sourced script.
    if info.last_set_sid <= 0 then return false end

    local script = vim.fn.getscriptinfo({ sid = info.last_set_sid })[1]
    if not script then return false end

    local script_path = vim.fs.normalize(script.name)
    local runtime_path = vim.fs.normalize(vim.env.VIMRUNTIME)

    if platform.is_windows then
        script_path = script_path:lower()
        runtime_path = runtime_path:lower()
    end

    -- Require a directory boundary to avoid matching similar runtime paths
    return vim.startswith(script_path, runtime_path .. "/")
end

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("TreesitterIndentation", { clear = true }),
    desc = "Enable Tree-sitter indentation for supported filetypes",
    callback = function(args)
        local bufnr = args.buf

        if vim.bo[bufnr].equalprg ~= "" or vim.go.equalprg ~= "" then return end
        if not is_native_indentexpr(bufnr) then return end
        if not treesitter.get_supported_language(bufnr, "indents") then return end

        vim.bo[bufnr].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"

        local previous_cleanup = vim.b[bufnr].undo_indent
        local cleanup = "setlocal indentexpr<"

        if previous_cleanup and previous_cleanup ~= "" then
            cleanup = cleanup .. "|" .. previous_cleanup
        end

        vim.b[bufnr].undo_indent = cleanup
    end,
})
