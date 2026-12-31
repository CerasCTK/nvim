local compat = require("ceras.environment.compat")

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

local function show_lsp_results(list)
    local items = list.items
    if #items == 0 then return end

    local encoding = "utf-8"

    -- Neovim 0.10 keeps symbol columns in the server's encoding.
    if items[1].kind and not require("ceras.environment.compat").has("0.11") then
        local client = vim.lsp.get_client_by_id(list.context.client_id)
        if client then encoding = client.offset_encoding end
    end

    local function jump(item)
        local position = {
            line = item.lnum - 1,
            character = item.col - 1,
        }

        vim.lsp.util.show_document({
            uri = compat.uri_from_fname(item.filename),
            range = { start = position, ["end"] = position },
        }, encoding, { focus = true })
    end

    if #items == 1 then return jump(items[1]) end

    local config = require("telescope.config").values
    local opts = {}

    require("telescope.pickers")
        .new(opts, {
            prompt_title = list.title,
            finder = require("telescope.finders").new_table({
                results = items,
                entry_maker = require("telescope.make_entry").gen_from_quickfix(opts),
            }),
            previewer = config.qflist_previewer(opts),
            sorter = config.generic_sorter(opts),
            attach_mappings = function(prompt)
                -- Telescope v0.2.2 passes one-based list columns directly to the cursor API.
                local select_action = require("telescope.actions.set").select --[[@as {replace: fun(self: table, fn: function)}]]

                select_action:replace(function(_, mode)
                    local entry = require("telescope.actions.state").get_selected_entry()
                    if not entry then return end

                    require("telescope.actions").close(prompt)

                    if mode == "horizontal" then vim.cmd.split() end
                    if mode == "vertical" then vim.cmd.vsplit() end
                    if mode == "tab" then vim.cmd("tab split") end

                    jump(entry.value)
                end)

                return true
            end,
        })
        :find()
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
            vim.notify("Workspace search requires ripgrep (rg)", vim.log.levels.WARN, { title = "Telescope" })
            return
        end

        local opts = {
            cwd = vim.fn.getcwd(),
            additional_args = { "--hidden", "--glob", "!.git" },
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

M.lsp = function(action)
    return function()
        if not package.loaded["ceras.plugin.external.telescope"] then
            return action()
        end

        local opts = { on_list = show_lsp_results }

        -- These methods take a context or query before the list options.
        if action == vim.lsp.buf.references or action == vim.lsp.buf.workspace_symbol then
            return action(nil, opts)
        end

        return action(opts)
    end
end

return M
