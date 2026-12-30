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

local timer = assert(vim.uv.new_timer())

local function lint_buffer()
    local cwd = vim.fn.expand("%:p:h")
    if vim.bo.filetype == "lua" then
        cwd = vim.fs.root(0, "selene.toml") or cwd
    end

    lint.try_lint(nil, {
        cwd = cwd,
        filter = function(linter)
            return vim.fn.executable(linter.cmd) == 1
        end,
    })
end

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "InsertLeave", "TextChanged" }, {
    group = vim.api.nvim_create_augroup("CerasLint", { clear = true }),
    desc = "Lint files on open and save, and Lua buffers after changes",
    callback = function(args)
        local buf = args.buf
        local bo = vim.bo[buf]
        if not lint.linters_by_ft[bo.filetype] or bo.buftype ~= "" then return end
        if (args.event == "InsertLeave" or args.event == "TextChanged") and bo.filetype ~= "lua" then return end
        if buffer.is_large_buffer(buf) then return end

        timer:start(
            100,
            0,
            vim.schedule_wrap(function()
                if vim.api.nvim_buf_is_loaded(buf) then vim.api.nvim_buf_call(buf, lint_buffer) end
            end)
        )
    end,
})
