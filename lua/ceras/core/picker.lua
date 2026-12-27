local M = {}

local file_command = function()
    if vim.fn.executable("rg") == 1 then
        return { "rg", "--files", "--color", "never", "--glob", "!.git" }
    end

    for _, cmd in ipairs({ "fd", "fdfind" }) do
        if vim.fn.executable(cmd) == 1 then
            return { cmd, "--type", "f", "--color", "never", "--exclude", ".git" }
        end
    end
end

M.open = function(name)
    local ok, builtin = pcall(require, "telescope.builtin")
    if not ok then
        vim.notify(tostring(builtin), vim.log.levels.WARN, { title = "Telescope" })
        return
    end

    if name == "find_files" or name == "all_files" then
        local command = file_command()
        if not command then
            -- Avoid an unbounded recursive search with find or where.exe
            vim.api.nvim_feedkeys(":edit ", "n", false)
            return
        end

        builtin.find_files({
            cwd = vim.fn.getcwd(),
            find_command = command,
            hidden = true,
            no_ignore = name == "all_files",
        })
        return
    end

    if name == "live_grep" or name == "grep_string" then
        if vim.fn.executable("rg") == 0 then
            vim.notify("Workspace search requires ripgrep (rg)", vim.log.levels.WARN)
            return
        end

        local opts = {
            cwd = vim.fn.getcwd(),
            additional_args = { "--hidden", "--glob", "!.git" }
        }

        if name == "grep_string" then
            local word = vim.fn.expand("<cword>")
            if word == "" then return end

            opts.search = word
            opts.word_match = "-w"
        end

        builtin[name](opts)
        return
    end

    if name == "current_buffer_fuzzy_find" and require("ceras.core.buffer").is_large_buffer(0) then
        vim.api.nvim_feedkeys("/", "n", false)
        return
    end

    builtin[name]()
end

return M
