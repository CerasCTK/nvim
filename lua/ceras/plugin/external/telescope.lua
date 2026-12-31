local icons = require("ceras.core.icons")
local telescope = require("telescope")
local actions = require("telescope.actions")

local PREVIEW_LIMIT_MIB = 1
local NON_BREAKING_SPACE = vim.fn.nr2char(0x00A0)

telescope.setup({
    defaults = {
        -- Keep the icon's overhang visible in blended floating windows.
        prompt_prefix = icons.dashboard.files .. NON_BREAKING_SPACE .. " ",
        selection_caret = icons.separator.arrow .. " ",
        sorting_strategy = "ascending",
        layout_config = {
            horizontal = {
                prompt_position = "top",
                preview_cutoff = 100,
            },
        },
        preview = { filesize_limit = PREVIEW_LIMIT_MIB },
        mappings = {
            i = {
                ["<c-j>"] = actions.move_selection_next,
                ["<c-k>"] = actions.move_selection_previous,
                ["<c-n>"] = actions.cycle_history_next,
                ["<c-p>"] = actions.cycle_history_prev,
                ["<c-b>"] = actions.preview_scrolling_left,
                ["<c-f>"] = actions.preview_scrolling_right,
            },
        },
    },
})

local pick = require("ceras.core.picker").open

local map = function(key, name, desc)
    vim.keymap.set("n", "<leader>" .. key, function()
        pick(name)
    end, { desc = desc })
end

map("ff", "find_files", "Find workspace files")
map("fF", "all_files", "Find workspace files including ignored files")
map("fg", "live_grep", "Search workspace text")
map("fw", "grep_string", "Find word under cursor in workspace")
map("fb", "buffers", "Find open buffers")
map("fr", "oldfiles", "Find recent files")
map("fh", "help_tags", "Find help tags")
map("fd", "diagnostics", "Find diagnostics in open buffers")
map("fk", "keymaps", "Find keymaps")
map("/", "current_buffer_fuzzy_find", "Search current buffer")

-- Keep the Lua sorters until the native library is available.
if not pcall(telescope.load_extension, "fzf") then
    vim.api.nvim_create_user_command("TelescopeFzfBuild", function()
        local source = vim.api.nvim_get_runtime_file("lua/fzf_lib.lua", false)[1]

        if not source then
            vim.notify("Install telescope-fzf-native.nvim first", vim.log.levels.WARN, { title = "Telescope FZF" })
            return
        end

        local platform = require("ceras.environment.platform")
        local compiler = require("ceras.environment.compiler")
        local cc = compiler.cc()

        if not cc or vim.fn.executable(cc) ~= 1 then
            vim.notify("C compiler unavailable. Check CC and PATH.", vim.log.levels.ERROR, { title = "Telescope FZF" })
            return
        end

        local root = vim.fn.fnamemodify(source, ":h:h")
        local output = platform.is_windows and "build/libfzf.dll" or "build/libfzf.so"
        local name = vim.fn.fnamemodify(cc, ":t:r"):lower()
        local commands

        if platform.is_windows and (name == "cl" or name == "clang-cl") then
            -- Use the upstream CMake project to export DLL symbols for MSVC.
            if vim.fn.executable("cmake") ~= 1 or vim.fn.executable("ninja") ~= 1 then
                vim.notify("MSVC builds require CMake and Ninja", vim.log.levels.ERROR, { title = "Telescope FZF" })
                return
            end

            commands = {
                {
                    "cmake",
                    "-S",
                    ".",
                    "-B",
                    "build",
                    "-G",
                    "Ninja",
                    "-DCMAKE_BUILD_TYPE=Release",
                    "-DCMAKE_C_COMPILER=" .. cc,
                },
                { "cmake", "--build", "build" },
            }
        else
            vim.fn.mkdir(vim.fs.joinpath(root, "build"), "p")

            commands = {
                { cc, "-O3", "-std=gnu99", "-fPIC", "-shared", "src/fzf.c", "-o", output },
            }
        end

        for _, cmd in ipairs(commands) do
            local result = vim.system(cmd, { cwd = root, text = true }):wait()

            if result.code ~= 0 then
                local details = vim.trim((result.stdout or "") .. "\n" .. (result.stderr or ""))
                vim.notify(
                    "Failed to build telescope-fzf-native.nvim.\n" .. details,
                    vim.log.levels.ERROR,
                    { title = "Telescope FZF" }
                )
                return
            end
        end

        if vim.fn.filereadable(vim.fs.joinpath(root, output)) ~= 1 then
            vim.notify("Build failed: missing " .. output, vim.log.levels.ERROR, { title = "Telescope FZF" })
            return
        end

        vim.notify(
            "telescope-fzf-native.nvim built successfully.\nRestart Neovim to enable native sorting.",
            vim.log.levels.INFO,
            { title = "Telescope FZF" }
        )
    end, { desc = "Build the native Telescope sorter" })
end
