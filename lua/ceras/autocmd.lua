local workspace = require("ceras.core.workspace")
local treesitter = require("ceras.core.treesitter")
local compat = require("ceras.environment.compat")
local buffer = require("ceras.core.buffer")

-- CmdlineChanged has no cmdlevel. Keep nested prompts separate.
local prompts = {}

vim.api.nvim_create_autocmd({ "CmdlineEnter", "CmdlineChanged", "CmdlineLeave" }, {
    group = vim.api.nvim_create_augroup("LargeBufferPreview", { clear = true }),
    desc = "Skip whole-buffer substitution previews in large buffers",
    pattern = ":",
    callback = function(args)
        if args.event == "CmdlineEnter" then
            prompts[#prompts + 1] = { large = buffer.is_large_buffer(args.buf) }
            return
        end

        local prompt = prompts[#prompts]
        if not prompt then return end

        if args.event == "CmdlineLeave" then
            table.remove(prompts)
        elseif prompt.large then
            local line = vim.fn.getcmdline()
            local command = line:match("^%s*%%") and vim.fn.fullcommand(line)

            if command == "substitute" or command == "smagic" or command == "snomagic" then
                if vim.o.inccommand ~= "" then
                    prompt.inccommand = vim.o.inccommand
                    vim.o.inccommand = ""
                end
                return
            end
        end

        -- Restore on exit and when the user edits the line into another command.
        if prompt.inccommand then
            vim.o.inccommand = prompt.inccommand
            prompt.inccommand = nil
        end
    end,
})

vim.api.nvim_create_autocmd("TextYankPost", {
    group = vim.api.nvim_create_augroup("HighlightYank", { clear = true }),
    desc = "Highlight selected text when yanking",
    callback = function()
        compat.highlight.on_yank()
    end,
})

vim.api.nvim_create_autocmd("BufWritePre", {
    group = vim.api.nvim_create_augroup("AutoCreateDir", { clear = true }),
    desc = "Create missing directories when save file",
    callback = function(args)
        local path = args.match
        local has_uri_scheme = path:match("^%w%w+:[\\/][\\/]")

        if has_uri_scheme then return end

        local absolute_path = vim.uv.fs_realpath(path) or path
        local parent_directory = vim.fn.fnamemodify(absolute_path, ":p:h")

        vim.fn.mkdir(parent_directory, "p")
    end,
})

vim.api.nvim_create_autocmd("BufWinEnter", {
    group = vim.api.nvim_create_augroup("RestoreLastLocation", { clear = true }),
    desc = "Restore the last cursor position when displaying a buffer",
    callback = function(args)
        local bufnr = args.buf
        local filetype = vim.bo[bufnr].filetype

        local excluded_filetypes = {
            gitcommit = true,
        }

        if vim.wo.diff then return end
        if excluded_filetypes[filetype] then return end
        if vim.b[bufnr].last_loc_restored then return end

        local last_position = vim.api.nvim_buf_get_mark(bufnr, '"')
        local last_row = last_position[1]
        local total_lines = vim.api.nvim_buf_line_count(bufnr)

        if last_row < 1 or last_row > total_lines then return end

        local is_restored = pcall(vim.api.nvim_win_set_cursor, 0, last_position)

        if is_restored then
            vim.b[bufnr].last_loc_restored = true
        end
    end,
})

local close_special_window = function()
    local is_floating = vim.api.nvim_win_get_config(0).relative ~= ""
    local is_single_window = vim.fn.winlayout()[1] == "leaf"
    local is_last_tabpage = vim.fn.tabpagenr("$") == 1

    if not is_floating and is_single_window and is_last_tabpage then
        vim.cmd.bdelete()
    else
        vim.cmd.close()
    end
end

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("FastCloseWindow", { clear = true }),
    desc = "Close special windows using 'q' key",
    pattern = { "help", "man", "qf", "checkhealth" },
    callback = function(args)
        local bufnr = args.buf
        local buffer_options = vim.bo[bufnr]

        if buffer_options.buftype == "" then return end
        if buffer_options.buftype == "terminal" then return end

        buffer_options.buflisted = false

        vim.keymap.set("n", "q", close_special_window, { buffer = bufnr, desc = "Close special window" })
    end,
})

local auto_read_group = vim.api.nvim_create_augroup("AutoRead", { clear = true })

vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "CursorHoldI" }, {
    group = auto_read_group,
    desc = "Automatically reload buffers when file changes are detected on disk",
    callback = function(args)
        if vim.fn.getcmdtype() ~= "" then return end

        if args.event == "FocusGained" then
            vim.cmd("checktime")
            return
        end

        local bufnr = args.buf

        if vim.bo[bufnr].buftype ~= "" then return end

        vim.cmd("checktime " .. bufnr)
    end,
})

vim.api.nvim_create_autocmd({ "TermLeave", "TermClose" }, {
    group = auto_read_group,
    desc = "Check visible files for external changes after terminal activity",
    callback = vim.schedule_wrap(function()
        if vim.fn.getcmdtype() ~= "" then return end

        -- Multiple windows can display the same buffer.
        local visible_buffers = {}

        for _, winid in ipairs(vim.api.nvim_list_wins()) do
            local bufnr = vim.api.nvim_win_get_buf(winid)
            visible_buffers[bufnr] = true
        end

        for bufnr in pairs(visible_buffers) do
            local buffer_options = vim.bo[bufnr]
            local is_file = buffer_options.buftype == "" and vim.api.nvim_buf_get_name(bufnr) ~= ""

            if is_file and not buffer_options.modified then
                vim.cmd("checktime " .. bufnr)
            end
        end
    end),
})

vim.api.nvim_create_autocmd("BufWritePre", {
    group = vim.api.nvim_create_augroup("TrimWhitespace", { clear = true }),
    desc = "Trim trailing whitespace before saving",
    callback = function(args)
        local bufnr = args.buf
        local buffer_options = vim.bo[bufnr]

        local excluded_filetypes = {
            markdown = true,
        }

        if buffer_options.buftype ~= "" then return end
        if buffer_options.binary then return end
        if not buffer_options.modifiable then return end
        if excluded_filetypes[buffer_options.filetype] then return end

        local editorconfig = vim.b[bufnr].editorconfig
        local has_trim_rule = type(editorconfig) == "table"
            and editorconfig.trim_trailing_whitespace ~= nil

        if has_trim_rule then return end

        local saved_view = vim.fn.winsaveview()

        vim.cmd([[keeppatterns %s/\s\+$//e]])

        vim.fn.winrestview(saved_view)
    end,
})

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("TreesitterHighlight", { clear = true }),
    desc = "Manage Tree-sitter highlighting for supported filetypes",
    callback = function(args)
        local bufnr = args.buf

        local lang, reason = treesitter.get_supported_language(bufnr, "highlights")
        if reason == "special_buffer" then return end

        local was_managed = vim.b[bufnr].ceras_treesitter_highlight == true

        if was_managed or reason == "large_buffer" then
            vim.treesitter.stop(bufnr)
            vim.b[bufnr].ceras_treesitter_highlight = nil
        end

        if lang then
            local is_ok, err = pcall(vim.treesitter.start, bufnr, lang)

            if is_ok then
                vim.b[bufnr].ceras_treesitter_highlight = true
                return
            end

            vim.treesitter.stop(bufnr)

            vim.notify(tostring(err), vim.log.levels.WARN, { title = "Tree-sitter" })
        end

        if vim.g.syntax_on == 1 and vim.bo[bufnr].syntax == "" then
            vim.bo[bufnr].syntax = vim.bo[bufnr].filetype
        end
    end,
})

vim.api.nvim_create_autocmd({ "BufWinEnter", "FileType" }, {
    group = vim.api.nvim_create_augroup("TreesitterFolding", { clear = true }),
    desc = "Manage Tree-sitter folding for supported filetypes",
    callback = function(args)
        local bufnr = args.buf
        local treesitter_foldexpr = "v:lua.vim.treesitter.foldexpr()"

        local lang, reason = treesitter.get_supported_language(bufnr, "folds")
        if reason == "special_buffer" then return end

        local windows = vim.fn.win_findbuf(bufnr)

        for _, winid in ipairs(windows) do
            local opts = { win = winid, scope = "local" }

            local foldmethod = vim.api.nvim_get_option_value("foldmethod", opts)
            local foldexpr = vim.api.nvim_get_option_value("foldexpr", opts)

            local has_compatible_manual_folding = foldmethod == "manual"
                and (foldexpr == "0" or foldexpr == treesitter_foldexpr)

            local has_treesitter_folding = foldmethod == "expr"
                and foldexpr == treesitter_foldexpr

            local is_managed = vim.w[winid].ceras_fold_buf == bufnr
            local reset_by_ftplugin = is_managed
                and foldmethod == "expr"
                and foldexpr == "0"

            if lang and (has_compatible_manual_folding or reset_by_ftplugin) then
                vim.api.nvim_set_option_value("foldexpr", treesitter_foldexpr, opts)
                vim.api.nvim_set_option_value("foldmethod", "expr", opts)

                vim.w[winid].ceras_fold_buf = bufnr
            elseif not lang and is_managed and (has_treesitter_folding or reset_by_ftplugin) then
                vim.api.nvim_set_option_value("foldmethod", "manual", opts)
                vim.api.nvim_set_option_value("foldexpr", "0", opts)

                vim.w[winid].ceras_fold_buf = nil
            elseif not has_treesitter_folding then
                vim.w[winid].ceras_fold_buf = nil
            end
        end
    end,
})

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("BetterDocument", { clear = true }),
    desc = "Configure text layout and enable spellcheck for prose and documentation files",
    pattern = { "markdown", "text", "plaintex", "gitcommit", "gitrebase" },
    callback = function()
        vim.opt_local.wrap = true
        vim.opt_local.linebreak = true
        vim.opt_local.spell = true
    end,
})

-- Neovim 0.12+ ends native snippet sessions on return to Normal mode.
if not compat.has("0.12") then
    vim.api.nvim_create_autocmd("ModeChanged", {
        group = vim.api.nvim_create_augroup("StopSnippetOnExit", { clear = true }),
        pattern = { "i:n", "s:n" },
        desc = "Stop the active snippet after leaving Insert or Select mode",
        callback = function(args)
            local snippet = package.loaded["vim.snippet"]
            if not snippet or not snippet.active() then return end

            -- Jumping between placeholders can briefly enter Normal mode.
            vim.schedule(function()
                if vim.api.nvim_get_current_buf() ~= args.buf then return end
                if vim.fn.mode():match("^[isRS\19]") then return end

                snippet.stop()
            end)
        end,
    })
end

local yank_group = vim.api.nvim_create_augroup("RestoreYankCursor", { clear = true })

vim.api.nvim_create_autocmd("ModeChanged", {
    group = yank_group,
    pattern = "no*:n",
    desc = "Discard the saved yank position after leaving operator-pending mode",
    callback = function()
        vim.b.cursor_pre_yank = nil
    end,
})

vim.api.nvim_create_autocmd("TextYankPost", {
    group = yank_group,
    desc = "Restore the cursor position back to its pre-yank location immediately after copy text",
    callback = function()
        local position = vim.b.cursor_pre_yank

        if not position then return end

        vim.b.cursor_pre_yank = nil

        if vim.v.event.operator == "y" then
            pcall(vim.api.nvim_win_set_cursor, 0, position)
        end
    end,
})

local auto_cursorline_group = vim.api.nvim_create_augroup("AutoCursorline", { clear = true })
vim.api.nvim_create_autocmd({ "InsertLeave", "WinEnter" }, {
    group = auto_cursorline_group,
    desc = "Automatically enable cursorline when entering a window or leaving Insert mode",
    callback = function()
        if vim.w.auto_cursorline then
            vim.wo.cursorline = true
            vim.w.auto_cursorline = false
        end
    end,
})

vim.api.nvim_create_autocmd({ "InsertEnter", "WinLeave" }, {
    group = auto_cursorline_group,
    desc = "Automatically disable cursorline when leaving a window or entering Insert mode",
    callback = function()
        if vim.bo.filetype ~= "neo-tree" and vim.wo.cursorline then
            vim.w.auto_cursorline = true
            vim.wo.cursorline = false
        end
    end,
})

vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
    group = vim.api.nvim_create_augroup("ScrollEndOfFile", { clear = true }),
    desc = "Fix scrolloff when you are at the end of file",
    callback = function(args)
        local bufnr = args.buf

        if vim.bo[bufnr].buftype ~= "" then return end

        local current_row = vim.api.nvim_win_get_cursor(0)[1]
        local total_lines = vim.api.nvim_buf_line_count(bufnr)

        local configured_scrolloff = vim.o.scrolloff

        if configured_scrolloff == 0 then return end
        if total_lines - current_row > configured_scrolloff then return end

        local is_floating_window = vim.api.nvim_win_get_config(0).relative ~= ""
        if is_floating_window then return end

        local win_height = vim.fn.winheight(0)
        if total_lines <= win_height then return end

        local scrolloff = math.min(configured_scrolloff, math.floor(win_height / 2))
        if total_lines - current_row > scrolloff then return end

        local visual_distance_to_eof = win_height - vim.fn.winline()
        if visual_distance_to_eof >= scrolloff then return end

        local win_view = vim.fn.winsaveview()
        vim.fn.winrestview({ topline = win_view.topline + scrolloff - visual_distance_to_eof })
    end,
})

local term_bg_group = vim.api.nvim_create_augroup("TerminalBackgroundSync", { clear = true })

local send_terminal_sequence = function(sequence)
    if vim.api.nvim_ui_send then
        vim.api.nvim_ui_send(sequence)
        return true
    end

    if vim.uv.guess_handle(1) ~= "tty" then return false end

    for _, ui in ipairs(vim.api.nvim_list_uis()) do
        if ui.chan == 1 and ui.stdout_tty then
            if not io.write(sequence) then return false end
            return io.flush() == true
        end
    end

    return false
end

vim.api.nvim_create_autocmd({ "UIEnter", "ColorScheme" }, {
    group = term_bg_group,
    desc = "Synchronize terminal emulator padding background with Neovim colorscheme",
    callback = function()
        local normal_hl = vim.api.nvim_get_hl(0, { name = "Normal", link = false })

        if normal_hl.bg then
            -- OSC 11: Set terminal background color
            if send_terminal_sequence(string.format("\027]11;#%06x\027\\", normal_hl.bg)) then
                vim.g.ceras_terminal_background_requested = true
            end
        end
    end,
})

vim.api.nvim_create_autocmd("VimLeavePre", {
    group = term_bg_group,
    desc = "Reset terminal emulator window background to its default theme configuration upon exit",
    callback = function()
        if vim.g.ceras_terminal_background_requested ~= true then return end

        -- OSC 111: Reset terminal background color
        if send_terminal_sequence("\027]111\027\\") then
            vim.g.ceras_terminal_background_requested = nil
        end
    end,
})

vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter" }, {
    group = vim.api.nvim_create_augroup("AutoProjectRoot", { clear = true }),
    desc = "Automatically update workspace directory",
    callback = function(args)
        workspace.update(args.buf)
    end,
})

local workspace_cache_group = vim.api.nvim_create_augroup("WorkspaceCache", { clear = true })

vim.api.nvim_create_autocmd({ "BufWipeout", "BufFilePost" }, {
    group = workspace_cache_group,
    desc = "Clear the cached workspace root when a buffer is wiped or renamed",
    callback = function(args)
        workspace.invalidate_cache(args.buf)
    end,
})

vim.api.nvim_create_autocmd("BufWritePost", {
    group = workspace_cache_group,
    desc = "Refresh workspace roots after saving a project marker",
    callback = function(args)
        if not workspace.is_root_marker(args.match) then return end

        workspace.invalidate_cache()
        workspace.update(vim.api.nvim_get_current_buf())
    end,
})

vim.api.nvim_create_autocmd("FocusGained", {
    group = workspace_cache_group,
    desc = "Refresh the active workspace when Neovim regains focus",
    callback = function()
        workspace.invalidate_cache()

        workspace.update(vim.api.nvim_get_current_buf())
    end,
})

vim.api.nvim_create_autocmd("WinNew", {
    group = vim.api.nvim_create_augroup("WorkspaceSplit", { clear = true }),
    desc = "Inherit the source window workspace override before entering a split",
    callback = function()
        local source = vim.fn.win_getid(vim.fn.winnr("#"))
        if source == 0 or source == vim.api.nvim_get_current_win() then return end

        if vim.api.nvim_win_get_buf(source) ~= vim.api.nvim_get_current_buf() then return end

        if vim.api.nvim_win_get_config(0).relative ~= "" then return end

        if vim.api.nvim_win_get_config(source).relative ~= "" then return end

        vim.w.workspace_mode = vim.w[source].workspace_mode
    end,
})
