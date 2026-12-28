local buffer = require("ceras.core.buffer")
local lint = require("lint")

lint.linters_by_ft = {
    c = { "cppcheck" },
    cpp = { "cppcheck" },
    lua = { "selene" },
}

if vim.fn.has("win32") == 1 and lint.linters.cppcheck.append_fname ~= false then
    local cppcheck = lint.linters.cppcheck
    -- Cancelling a previous run on Windows can make cmd.exe exit with code 1.
    cppcheck.ignore_exitcode = true

    -- The parser treats the drive letter's colon as a field separator.
    cppcheck.append_fname = false
    table.insert(cppcheck.args, function()
        return "./" .. vim.fn.expand("%:t")
    end)
end

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "InsertLeave" }, {
    group = vim.api.nvim_create_augroup("CerasLint", { clear = true }),
    desc = "Lint files on open and save, and Lua buffers after editing",
    callback = function(args)
        local bo = vim.bo[args.buf]
        local linters = lint.linters_by_ft[bo.filetype]
        if not linters or bo.buftype ~= "" then return end
        if args.event == "InsertLeave" and (bo.filetype ~= "lua" or not bo.modified) then return end
        if buffer.is_large_buffer(args.buf) then return end

        local cwd = vim.fn.expand("%:p:h")
        if bo.filetype == "lua" then
            local config = vim.fs.find("selene.toml", { path = cwd, upward = true, type = "file" })[1]
            if config then cwd = vim.fs.dirname(config) end
        end

        lint.try_lint(linters, {
            cwd = cwd,
            filter = function(linter)
                return vim.fn.executable(linter.cmd) == 1
            end,
        })
    end,
})
