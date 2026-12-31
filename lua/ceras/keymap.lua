local compat = require("ceras.environment.compat")
local scroll = require("ceras.core.scroll")
local fold = require("ceras.core.fold")
local navigation = require("ceras.core.navigation")

vim.g.mapleader = " "

vim.keymap.set("n", "<bar>", navigation.repeat_last, { expr = true, remap = true, desc = "Repeat last navigation motion" })

vim.keymap.set("i", "jk", "<esc>", { desc = "Quick exit insert mode" })
vim.keymap.set("x", "<c-j><c-k>", "<esc>", { desc = "Quick exit visual mode" })

vim.keymap.set("n", "<esc>", function()
    local clear = "<cmd>noh<cr>"

    if compat.has("0.13") then
        clear = clear .. '<cmd>call nvim_buf_clear_namespace(0, nvim_create_namespace("nvim.multicursor"), 0, -1)<cr>'
    end

    return vim.fn.pumvisible() == 1 and "<esc>" or clear
end, { expr = true, desc = "Dismiss popup menu or clear search highlighting" })

vim.keymap.set("i", "<C-Space>", function()
    if vim.fn.pumvisible() == 1 then return "" end

    -- Use the buffer's LSP or filetype completion when available.
    if vim.bo.omnifunc ~= "" then return "<C-x><C-o>" end

    return "<C-n>"
end, { expr = true, desc = "Trigger native completion" })

vim.keymap.set({ "n", "x" }, "<c-s>", function()
    if vim.bo.buftype ~= "" then return end

    if vim.api.nvim_buf_get_name(0) == "" then
        vim.notify("Use :write {filename} to save this buffer", vim.log.levels.WARN, { title = "Save" })

        return
    end

    if vim.bo.readonly then
        vim.notify("Buffer is read-only", vim.log.levels.WARN, { title = "Save" })

        return
    end

    vim.cmd.write()
end, { desc = "Save current file" })

vim.keymap.set("n", "<leader>bn", "<cmd>enew<cr>", { desc = "New empty buffer" })

vim.keymap.set("n", "<leader>hh", function()
    local topic = vim.fn.expand("<cword>")

    if topic == "" then
        vim.notify("No word under cursor", vim.log.levels.WARN, { title = "Help" })
        return
    end

    local ok, err = pcall(vim.cmd.help, { args = { topic }, magic = { bar = false } })
    if not ok then
        vim.notify(tostring(err), vim.log.levels.WARN, { title = "Help" })
    end
end, { desc = "Open Neovim help for the word under cursor" })

vim.keymap.set("n", "<leader>hm", function()
    if vim.fn.exists(":Man") ~= 2 or vim.fn.executable("man") ~= 1 then
        vim.notify("Manual pages are unavailable", vim.log.levels.WARN, { title = "Man" })
        return
    end

    vim.cmd.Man()
end, { desc = "Open the manual page for the word under cursor" })

vim.keymap.set({ "n", "x" }, "j", function()
    return vim.v.count == 0 and "gj" or "j"
end, { desc = "Move down by display line unless a count is given", expr = true })
vim.keymap.set({ "n", "x" }, "k", function()
    return vim.v.count == 0 and "gk" or "k"
end, { desc = "Move up by display line unless a count is given", expr = true })

vim.keymap.set({ "n", "v" }, "<leader>d", '"_d', { desc = "Delete without yanking" })

vim.keymap.set({ "n", "x", "o" }, "n", function()
    local cmd = vim.v.searchforward == 1 and "n" or "N"
    return vim.api.nvim_get_mode().mode == "n" and (cmd .. "zzzv") or cmd
end, { desc = "Next search match (centered in normal)", expr = true })
vim.keymap.set({ "n", "x", "o" }, "N", function()
    local cmd = vim.v.searchforward == 1 and "N" or "n"
    return vim.api.nvim_get_mode().mode == "n" and (cmd .. "zzzv") or cmd
end, { desc = "Previous search match (centered in normal)", expr = true })

vim.keymap.set({ "n", "x", "o" }, ";", function()
    return vim.fn.getcharsearch().forward == 1 and ";" or ","
end, { desc = "Next character search match", expr = true })
vim.keymap.set({ "n", "x", "o" }, ",", function()
    return vim.fn.getcharsearch().forward == 1 and "," or ";"
end, { desc = "Previous character search match", expr = true })

vim.keymap.set("n", "<c-d>", scroll.action("<c-d>zz"), { desc = "Scroll down half page and center cursor" })
vim.keymap.set("n", "<c-u>", scroll.action("<c-u>zz"), { desc = "Scroll up half page and center cursor" })
vim.keymap.set("n", "<c-f>", scroll.action("<c-f>zz"), { desc = "Scroll down one page and center cursor" })
vim.keymap.set("n", "<c-b>", scroll.action("<c-b>zz"), { desc = "Scroll up one page and center cursor" })

vim.keymap.set("n", "{", "{zz", { desc = "Jump to previous paragraph and center cursor" })
vim.keymap.set("n", "}", "}zz", { desc = "Jump to next paragraph and center cursor" })

vim.keymap.set("n", "J", function()
    local view = vim.fn.winsaveview()

    vim.cmd("normal! " .. vim.v.count1 .. "J")

    vim.fn.winrestview(view)
end, { desc = "Join lines without moving cursor" })

vim.keymap.set("v", ">", ">gv", { desc = "Indent and maintain visual selection" })
vim.keymap.set("v", "<", "<gv", { desc = "Outdent and maintain visual selection" })

local can_move_lines = function(first_row, last_row, is_go_down)
    local total_lines = vim.api.nvim_buf_line_count(0)

    if (is_go_down and last_row >= total_lines) or (not is_go_down and first_row <= 1) then
        vim.notify("Cannot move beyond buffer boundaries", vim.log.levels.WARN, { title = "Line movement" })

        return false
    end

    return true
end

local move_line_for_normal = function(is_go_down)
    return function()
        local row = vim.api.nvim_win_get_cursor(0)[1]

        if not can_move_lines(row, row, is_go_down) then return end

        local move_cmd = is_go_down and "move .+1" or "move .-2"

        vim.cmd(move_cmd)
        vim.cmd("normal! ==")
    end
end
vim.keymap.set("n", "<a-j>", move_line_for_normal(true), { desc = "Move current line down" })
vim.keymap.set("n", "<a-k>", move_line_for_normal(), { desc = "Move current line up" })

local move_line_for_visual = function(is_go_down)
    return function()
        local anchor = vim.fn.line("v")
        local cursor = vim.fn.line(".")

        local first_row = math.min(anchor, cursor)
        local last_row = math.max(anchor, cursor)

        if not can_move_lines(first_row, last_row, is_go_down) then return end

        local destination = is_go_down and last_row + 1 or first_row - 2

        vim.cmd("normal! \27")
        vim.cmd(string.format("%d,%dmove %d", first_row, last_row, destination))
        vim.cmd("normal! gv=gv")
    end
end
vim.keymap.set("x", "<a-j>", move_line_for_visual(true), { desc = "Move current block down" })
vim.keymap.set("x", "<a-k>", move_line_for_visual(), { desc = "Move current block up" })

local move_line_for_insert = function(is_go_down)
    return function()
        local pos = vim.api.nvim_win_get_cursor(0)
        local row, col = pos[1], pos[2]

        if not can_move_lines(row, row, is_go_down) then return end

        local step = is_go_down and 1 or -1
        local move_cmd = is_go_down and "move .+1" or "move .-2"

        local old_indent = #vim.fn.matchstr(vim.fn.getline(row), [[^\s*]])

        vim.cmd(move_cmd)
        vim.cmd("normal! ==")

        local new_indent = #vim.fn.matchstr(vim.fn.getline(row + step), [[^\s*]])

        local new_col = col + (new_indent - old_indent)

        vim.api.nvim_win_set_cursor(0, { row + step, math.max(0, new_col) })
    end
end
vim.keymap.set("i", "<a-j>", move_line_for_insert(true), { desc = "Move current line down" })
vim.keymap.set("i", "<a-k>", move_line_for_insert(), { desc = "Move current line up" })

vim.keymap.set("n", "<a-h>", "zh", { desc = "Scroll view to the left" })
vim.keymap.set("n", "<a-l>", "zl", { desc = "Scroll view to the right" })

vim.keymap.set("n", "<leader>sh", "<cmd>split<cr>", { desc = "Split window horizontally" })
vim.keymap.set("n", "<leader>sv", "<cmd>vsplit<cr>", { desc = "Split window vertically" })

vim.keymap.set("n", "<c-h>", "<c-w>h", { desc = "Go to left window" })
vim.keymap.set("n", "<c-j>", "<c-w>j", { desc = "Go to lower window" })
vim.keymap.set("n", "<c-k>", "<c-w>k", { desc = "Go to upper window" })
vim.keymap.set("n", "<c-l>", "<c-w>l", { desc = "Go to right window" })

local resize_window = function(direction)
    return function()
        local count = vim.v.count == 0 and 2 or vim.v.count
        vim.cmd(count .. "wincmd " .. direction)
    end
end

vim.keymap.set("n", "<c-up>", resize_window("+"), { desc = "Increase window height" })
vim.keymap.set("n", "<c-down>", resize_window("-"), { desc = "Decrease window height" })
vim.keymap.set("n", "<c-left>", resize_window("<"), { desc = "Decrease window width" })
vim.keymap.set("n", "<c-right>", resize_window(">"), { desc = "Increase window width" })

vim.keymap.set("i", ",", ",<c-g>u", { desc = "Add undo breakpoint at comma" })
vim.keymap.set("i", ".", ".<c-g>u", { desc = "Add undo breakpoint at period" })
vim.keymap.set("i", ";", ";<c-g>u", { desc = "Add undo breakpoint at semicolon" })

vim.keymap.set("n", "<leader>tw", "<cmd>set wrap!<cr>", { desc = "Toggle wrap" })

vim.keymap.set("n", "zv", function()
    if vim.fn.foldlevel(".") == 0 then return end

    vim.cmd("normal! zMzvzz")
end, { desc = "Focus current fold and close all others" })
vim.keymap.set("n", "zj", fold.move("zj"), { desc = "Focus next fold at the same level" })
vim.keymap.set("n", "zk", fold.move("zk"), { desc = "Focus previous fold at the same level" })

vim.keymap.set("n", "<leader>i", vim.show_pos, { desc = "Show syntax highlight under cursor" })

vim.keymap.set("n", "gco", 'o<esc>V"_cx<esc><cmd>normal gcc<cr>fxa<bs>', { desc = "Add comment below" })
vim.keymap.set("n", "gcO", 'O<esc>V"_cx<esc><cmd>normal gcc<cr>fxa<bs>', { desc = "Add comment above" })

vim.keymap.set({ "n", "x" }, "y", function()
    vim.b.cursor_pre_yank = vim.api.nvim_win_get_cursor(0)
    return "y"
end, { desc = "Yank text and cache original cursor position", expr = true })

vim.keymap.set("n", "Y", function()
    vim.b.cursor_pre_yank = vim.api.nvim_win_get_cursor(0)
    return "yg_"
end, { desc = "Yank to the last non-blank character of the line and cache cursor", expr = true })

vim.keymap.set("n", "<leader>pw", require("ceras.core.workspace").select_mode, { desc = "Select workspace mode" })

vim.keymap.set("n", "<leader>v", "`[v`]", { desc = "Select last changed text" })

vim.keymap.set("n", "&", function()
    if not vim.bo.modifiable then return end

    vim.cmd("&&")
end, { desc = "Repeat the last substitution with the same flags" })
