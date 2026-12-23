local buffer = require("ceras.core.buffer")
local compat = require("ceras.environment.compat")
local lsp = require("ceras.core.lsp")

local DELAY_MS = 150
local MIN_WORD_LENGTH = 2
local MIN_REFERENCE_COUNT = 2
local MATCH_PRIORITY = -1
local METHOD = "textDocument/documentHighlight"

local group = vim.api.nvim_create_augroup("CerasReferences", { clear = true })
local timer = assert(vim.uv.new_timer())

-- Ignore pending timers and LSP replies after the cursor moves.
local generation = 0
local active_buf, match_id, match_win

local clear = function()
    generation = generation + 1
    timer:stop()

    if match_id and vim.api.nvim_win_is_valid(match_win) then
        pcall(vim.fn.matchdelete, match_id, match_win)
    end

    match_id = nil

    if active_buf and vim.api.nvim_buf_is_loaded(active_buf) then
        vim.lsp.util.buf_clear_references(active_buf)
    end

    active_buf = nil
end

local highlight = function(buf, win, token)
    if token ~= generation or vim.fn.mode() ~= "n" then return end
    if vim.api.nvim_get_current_buf() ~= buf or vim.api.nvim_get_current_win() ~= win then return end
    if vim.bo[buf].buftype ~= "" or buffer.is_large_buffer(buf) then return end
    if vim.api.nvim_win_get_config(win).relative ~= "" then return end

    local col = vim.fn.col(".") - 1
    if vim.fn.match(vim.fn.getline("."), [[\k]], col) ~= col then return end

    local client = lsp.get_clients(buf, METHOD)[1]

    if not client then
        local word = vim.fn.expand("<cword>")
        if vim.fn.strchars(word) < MIN_WORD_LENGTH then return end

        -- Literal matches are window-local and use a separate highlight.
        local pattern = [[\C\V\<]] .. vim.fn.escape(word, "\\") .. [[\>]]

        match_win = win
        match_id = vim.fn.matchadd("Underlined", pattern, MATCH_PRIORITY)
        return
    end

    local params = vim.lsp.util.make_position_params(win, client.offset_encoding)

    local apply = function(err, refs)
        if err or not refs or token ~= generation then return end
        if #refs < MIN_REFERENCE_COUNT then return end
        if not vim.api.nvim_buf_is_loaded(buf) then return end

        active_buf = buf
        vim.lsp.util.buf_highlight_references(buf, refs, client.offset_encoding)
    end

    if compat.has("0.11") then
        client:request(METHOD, params, apply, buf)
    else
        client.request(METHOD, params, apply, buf)
    end
end

local events = {
    "CursorMoved",
    "TextChanged",
    "BufEnter",
    "WinEnter",
    "InsertLeave",
    "CmdlineLeave",
    "LspAttach",
    "LspDetach",
}

vim.api.nvim_create_autocmd(events, {
    group = group,
    callback = function(args)
        if args.buf ~= vim.api.nvim_get_current_buf() then return end

        clear()

        local win, token = vim.api.nvim_get_current_win(), generation

        timer:start(DELAY_MS, 0, vim.schedule_wrap(function()
            highlight(args.buf, win, token)
        end))
    end,
})

vim.api.nvim_create_autocmd({ "BufLeave", "WinLeave", "InsertEnter", "CmdlineEnter" }, {
    group = group,
    callback = clear,
})
