local platform = require("ceras.environment.platform")

---@type Snacks
local snacks = require("snacks")

snacks.setup({
    explorer = { replace_netrw = false },
})

local sources = {
    { name = "explorer", label = "Files", key = "<leader>ef" },
    { name = "buffers", label = "Buffers", key = "<leader>eb" },
    { name = "git_status", label = "Git", key = "<leader>eg" },
}

local winbar = function(index)
    local labels = {}

    for i, source in ipairs(sources) do
        if i == index then
            labels[i] = "%#Title#/ " .. source.label .. " \\%*"
        else
            labels[i] = "%#Comment#" .. source.label .. "%*"
        end
    end

    return "%=" .. table.concat(labels, "  ") .. "%="
end

local get_explorer = function()
    for _, picker in ipairs(snacks.picker.get()) do
        if picker.opts.actions.next_explorer_source then return picker end
    end
end

local mark_duplicate = function(item, ctx)
    ctx.meta.names = ctx.meta.names or {}

    local name = vim.fs.basename(item.name)
    local previous = ctx.meta.names[name]

    if previous then
        previous.duplicate = true
        item.duplicate = true
    else
        ctx.meta.names[name] = item
    end
end

local format_buffer = function(item, picker)
    local name = item.name ~= "" and item.name or "[No Name]"
    local row = snacks.picker.format.filename({ file = name, buf = item.buf }, picker)

    if item.info.changed == 1 then
        table.insert(row, { "●", "DiagnosticWarn" })
    end

    if item.duplicate then
        local dir = vim.fn.fnamemodify(item.name, ":~:.:h")
        local hint = item.name == "" and "#" .. item.buf or vim.fn.pathshorten(dir)

        table.insert(row, { " " .. hint, "SnacksPickerDir" })
    end

    return row
end

local function is_editor(win, buf)
    return vim.bo[buf].buftype == "" and not vim.wo[win].winfixbuf
end

local setup_explorer = function(picker)
    if picker.opts.source ~= "explorer" then
        picker.list.win:on("WinEnter", function(_, ev)
            if picker.closed or not picker:on_current_tab() then return end

            local win = vim.api.nvim_get_current_win()

            if is_editor(win, ev.buf) and vim.api.nvim_win_get_config(win).relative == "" then
                picker.main = win
            end
        end)
    end

    local function close_if_last(event)
        if picker.closed or not picker:on_current_tab() then return end

        local editor

        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
            if win ~= picker.layout.root.win and vim.api.nvim_win_get_config(win).relative == "" then
                if editor then return end

                editor = win
            end
        end

        if event == "QuitPre" then
            if editor ~= vim.api.nvim_get_current_win() then return end

            -- Remove the sidebar before Neovim decides whether to exit.
            picker:close()
            picker.layout:close()
            return
        end

        if editor then
            if event ~= "BufDelete" then return end

            local buf = vim.api.nvim_win_get_buf(editor)

            if vim.bo[buf].buftype ~= "" or vim.bo[buf].modified then return end
            if vim.api.nvim_buf_get_name(buf) ~= "" then return end
        end

        picker:close()
    end

    picker.list.win:on({ "QuitPre", "WinClosed", "BufDelete" }, function(_, ev)
        if vim.bo[ev.buf].buftype ~= "" then return end
        if ev.event == "QuitPre" then return close_if_last(ev.event) end

        vim.defer_fn(function() close_if_last(ev.event) end, 0)
    end)
end

local pick_editor = function(picker, item)
    if not item then return true end
    if item.dir then return end

    local win = snacks.picker.util.pick_win({
        main = picker.main,
        filter = is_editor,
    })

    if not win or not is_editor(win, vim.api.nvim_win_get_buf(win)) then
        return true
    end

    picker.main = win
end

local function copy_path(picker, item, relative)
    if not item or item.name == "" or (item.buftype and item.buftype ~= "") then
        return
    end

    local path = snacks.picker.util.path(item)
    if not path then return end

    if relative then
        local cwd = vim.fn.getcwd(vim.fn.win_id2win(picker.main))
        local root = vim.fs.normalize(cwd, { expand_env = false })
        local prefix = vim.endswith(root, "/") and root or root .. "/"

        if path == root then
            path = "."
        elseif vim.startswith(path, prefix) then
            path = path:sub(#prefix + 1)
        else
            vim.notify("Outside the workspace. Use gY for the absolute path.", vim.log.levels.WARN, { title = "File explorer" })
            return
        end
    end

    vim.fn.setreg(vim.v.register, path, "c")
end

local function path_key(path)
    local key = vim.fs.normalize(path, { expand_env = false })
    return platform.is_windows and key:lower() or key
end

local function can_change(picker, item, to)
    if picker.closed then return false end

    local from = path_key(item.file)
    if from == path_key(picker:cwd()) or #picker:selected() > 0 then
        vim.notify("Choose a single item below the explorer root", vim.log.levels.WARN)
        return false
    end

    local paths = { from, to and path_key(to) }

    -- Snacks renames the directory on disk but leaves child buffers at their old paths.
    local filter = item.dir and { bufloaded = 1 } or { bufmodified = 1 }
    for _, buf in ipairs(vim.fn.getbufinfo(filter)) do
        local name = path_key(buf.name)

        for _, path in ipairs(paths) do
            if name == path or (item.dir and vim.startswith(name, path .. "/")) then
                local message = item.dir and "Close this buffer first: " or "Save changes first: "
                vim.notify(message .. buf.name, vim.log.levels.WARN)
                return false
            end
        end
    end

    return true
end

local function rename_file(picker, item)
    if not item then return end

    local from = item.file

    vim.ui.input({
        prompt = "Rename or move to: ",
        default = vim.fs.basename(from),
    }, function(value)
        if not value or vim.trim(value) == "" then return end

        local to = vim.fs.normalize(vim.fs.dirname(from) .. "/" .. value, { expand_env = false })
        if to == from or not can_change(picker, item, to) then return end

        local stat, err, code = vim.uv.fs_lstat(to)
        if stat then
            return vim.notify("Destination already exists: " .. to, vim.log.levels.WARN)
        elseif code ~= "ENOENT" then
            return vim.notify(err or "Cannot check destination", vim.log.levels.ERROR)
        end

        if vim.fs.normalize(from) ~= from or vim.fs.normalize(to) ~= to then
            return vim.notify("Snacks would change this path", vim.log.levels.WARN)
        end

        snacks.rename.rename_file({
            from = from,
            to = to,
            on_rename = function(_, _, ok)
                if ok and not picker.closed then picker:action("explorer_update") end
            end,
        })
    end)
end

local function delete_file(picker, item)
    if not item or item.dir then return end

    local path = item.file

    snacks.picker.util.confirm("Move to trash? " .. path, function()
        if not can_change(picker, item) then return end

        local stat = vim.uv.fs_lstat(path)
        if not stat or stat.type ~= "file" then return end

        -- Use the provider directly to avoid Snacks' permanent deletion fallback.
        local actions = require("snacks.explorer.actions")
        local cmd = snacks.explorer.config.trash and vim.iter(actions.get_trash_cmds(path)):find(function(args)
            return vim.fn.executable(args[1]) == 1
        end)

        if not cmd then
            return vim.notify("Trash unavailable. File kept.", vim.log.levels.WARN)
        end

        local buf = vim.fn.bufnr(path)
        local function on_exit(result)
            local _, _, code = vim.uv.fs_lstat(path)
            if result.code ~= 0 or code ~= "ENOENT" then
                local err = result.stderr or ""
                return vim.notify(err ~= "" and err or "Failed to trash " .. path, vim.log.levels.ERROR)
            end

            if vim.api.nvim_buf_is_valid(buf) and not vim.bo[buf].modified
                and path_key(vim.api.nvim_buf_get_name(buf)) == path_key(path)
            then
                snacks.bufdelete({ buf = buf })
            end

            if not picker.closed and not picker.opts.watch then picker:action("explorer_update") end
        end

        local ok, err = pcall(vim.system, cmd, { text = true }, vim.schedule_wrap(on_exit))
        if not ok then vim.notify(tostring(err), vim.log.levels.ERROR) end
    end)
end

local function toggle_explorer(index, step)
    if step then index = (index - 1 + step) % #sources + 1 end

    local source = sources[index].name
    local picker = get_explorer()

    if picker and picker.opts.source == source then
        if picker:is_focused() then
            picker:close()
        else
            picker:focus()
        end

        return
    end

    local cwd = vim.fn.getcwd()

    if picker and picker:is_focused() then
        cwd = vim.fn.getcwd(vim.fn.win_id2win(picker.main))
    end

    if source == "git_status" and (vim.fn.executable("git") == 0 or not snacks.git.get_root(cwd)) then
        if step then return toggle_explorer(index, step) end

        vim.notify("Git status unavailable for this directory", vim.log.levels.INFO)
        return
    end

    if picker then
        -- Avoid triggering editor focus events while switching sources.
        if picker:is_focused() then
            vim.cmd("noautocmd call win_gotoid(" .. picker.main .. ")")
        end

        picker:close()
    end

    local opts = {
        cwd = cwd,
        focus = "list",
        auto_close = false,
        on_show = setup_explorer,
        show_empty = true,
        git_status = false,
        jump = { close = true },
        layout = {
            preset = "sidebar",
            hidden = { "input", "preview" },
            preview = "main",
            layout = { width = 35, min_width = 35 },
        },
        actions = {
            pick_editor = pick_editor,
            copy_absolute_path = function(p, item) copy_path(p, item, false) end,
            copy_relative_path = function(p, item) copy_path(p, item, true) end,
            next_explorer_source = function() toggle_explorer(index, 1) end,
            prev_explorer_source = function() toggle_explorer(index, -1) end,
        },
        win = {
            list = {
                wo = { winbar = winbar(index) },
                keys = {
                    ["gy"] = "copy_relative_path",
                    ["gY"] = "copy_absolute_path",
                    ["P"] = "toggle_preview",
                    ["L"] = "focus_preview",
                    ["<s-cr>"] = { { "pick_editor", "confirm" } },
                    ["<c-s>"] = { { "pick_editor", "edit_split" } },
                    ["<c-v>"] = { { "pick_editor", "edit_vsplit" } },
                    ["<c-c>"] = false,
                    ["d"] = false,
                    ["dd"] = false,
                    ["<Tab>"] = "next_explorer_source",
                    ["<S-Tab>"] = "prev_explorer_source",
                },
            },
        },
    }

    if source == "explorer" then
        opts.ignored = true
        opts.include = { "**/.env*" }
        opts.exclude = { "**/node_modules" }

        opts.actions.toggle_git_ignored = vim.schedule_wrap(function(current_picker)
            if current_picker.closed then return end

            -- Only request Git status when hiding ignored files.
            current_picker.opts.git_status = current_picker.opts.ignored
            current_picker:action("toggle_ignored")
        end)

        opts.actions.rename_file = rename_file
        opts.actions.delete_file = delete_file

        local keys = opts.win.list.keys
        keys["r"] = "rename_file"
        keys["m"] = "rename_file"
        keys["d"] = "delete_file"
        keys["I"] = "toggle_git_ignored"
        keys["<a-i>"] = "toggle_git_ignored"

        opts.win.input = {
            keys = {
                ["<a-i>"] = { "toggle_git_ignored", mode = { "i", "n" } },
            },
        }

        opts.icons = {
            files = {
                dir = "▸ 󰉋 ",
                dir_open = "▾ 󰝰 ",
            },
            diagnostics = {
                Error = "   ",
                Warn = "   ",
                Hint = "   ",
                Info = "   ",
            },
        }
    elseif source == "buffers" then
        opts.transform = mark_duplicate
        opts.format = format_buffer
        opts.formatters = { file = { filename_only = true } }
    elseif source == "git_status" then
        opts.formatters = {
            file = {
                filename_first = true,
                min_width = 15,
            },
        }
    end

    -- Let Snacks dispose of the previous layout before opening another source.
    vim.schedule(function()
        local next_picker = snacks.picker.pick(source, opts)

        if picker and next_picker then
            next_picker:show()
        end
    end)
end

for index, source in ipairs(sources) do
    vim.keymap.set("n", source.key, function()
        toggle_explorer(index)
    end, { desc = "Toggle explorer: " .. source.label })
end
