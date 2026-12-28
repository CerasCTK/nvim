local buffer = require("ceras.core.buffer")
local compat = require("ceras.environment.compat")
local lsp = require("ceras.core.lsp")

local DELAY_MS = 150
local WORD_SEARCH_TIMEOUT_MS = 15
local MIN_WORD_LENGTH = 2
local MIN_REFERENCE_COUNT = 2
local MATCH_PRIORITY = -1
local METHOD = "textDocument/documentHighlight"

local WORD_HIGHLIGHT = "CerasWordMatch"

local REFERENCE_NAMESPACE = compat.has("0.11") and "nvim.lsp.references" or "vim_lsp_references"

local group = vim.api.nvim_create_augroup("CerasReferences", { clear = true })
local timer = assert(vim.uv.new_timer())

local set_word_highlight = function()
    vim.api.nvim_set_hl(0, WORD_HIGHLIGHT, {
        default = true,
        link = "Visual",
    })
end

vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    desc = "Restore the default word highlight after colorscheme changes",
    callback = set_word_highlight,
})

set_word_highlight()

-- Ignore pending timers and LSP replies after the cursor moves.
local generation = 0
local highlighted_buf, word_match_id, word_match_win, word_pattern
local jump_target

local clear = function()
    jump_target = nil
    generation = generation + 1
    timer:stop()

    if word_match_id and vim.api.nvim_win_is_valid(word_match_win) then
        pcall(vim.fn.matchdelete, word_match_id, word_match_win)
    end

    word_match_id = nil
    word_pattern = nil

    if highlighted_buf and vim.api.nvim_buf_is_loaded(highlighted_buf) then
        vim.lsp.util.buf_clear_references(highlighted_buf)
    end

    highlighted_buf = nil
end

local has_other_match = function(pattern, word)
    -- Search without moving the cursor, wrapping once if needed.
    local match_row, match_col = unpack(vim.fn.searchpos(pattern, "nw", 0, WORD_SEARCH_TIMEOUT_MS))

    if match_row == 0 then return false end
    if match_row ~= vim.fn.line(".") then return true end

    -- A wrapped search can return the word under the cursor.
    local cursor_col = vim.fn.col(".")

    return cursor_col < match_col or cursor_col >= match_col + #word
end

local highlight = function(buf, win, request_generation)
    if request_generation ~= generation or vim.fn.mode() ~= "n" then return end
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

        if not has_other_match(pattern, word) then return end

        word_pattern = pattern
        word_match_win = win
        word_match_id = vim.fn.matchadd(WORD_HIGHLIGHT, pattern, MATCH_PRIORITY)
        return
    end

    local params = vim.lsp.util.make_position_params(win, client.offset_encoding)

    local apply = function(err, refs)
        if err or not refs or request_generation ~= generation then return end
        if #refs < MIN_REFERENCE_COUNT then return end
        if not vim.api.nvim_buf_is_loaded(buf) then return end

        highlighted_buf = buf
        vim.lsp.util.buf_highlight_references(buf, refs, client.offset_encoding)
    end

    if compat.has("0.11") then
        client:request(METHOD, params, apply, buf)
    else
        -- Neovim 0.10 binds the client to request() internally.
        local request = client.request

        ---@cast request fun(method: string, params: table, handler: function, bufnr: integer)
        request(METHOD, params, apply, buf)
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
    desc = "Highlight references or matching words under the cursor",
    callback = function(args)
        if args.buf ~= vim.api.nvim_get_current_buf() then return end

        -- Keep the current highlights for consecutive reference jumps.
        if
            args.event == "CursorMoved"
            and jump_target
            and vim.deep_equal(jump_target, vim.api.nvim_win_get_cursor(0))
        then
            jump_target = nil
            return
        end

        clear()

        local win, request_generation = vim.api.nvim_get_current_win(), generation

        timer:start(
            DELAY_MS,
            0,
            vim.schedule_wrap(function()
                highlight(args.buf, win, request_generation)
            end)
        )
    end,
})

vim.api.nvim_create_autocmd({ "BufLeave", "WinLeave", "InsertEnter", "CmdlineEnter" }, {
    group = group,
    desc = "Clear reference and word highlights",
    callback = clear,
})

---@param mark vim.api.keyset.get_extmark_item
local contains_cursor = function(mark, cursor_row, cursor_col)
    local start_row, start_col = mark[2], mark[3]
    local details = mark[4]
    if not details or not details.end_row or not details.end_col then return false end

    -- Extmark ranges include the start but exclude the end.
    if cursor_row < start_row or cursor_row > details.end_row then return false end
    if cursor_row == start_row and cursor_col < start_col then return false end
    if cursor_row == details.end_row and cursor_col >= details.end_col then return false end

    return true
end

local jump_word = function(pattern, offset)
    local flags = offset > 0 and "w" or "bw"
    vim.cmd("normal! m'")

    -- Start at the first byte so a backward search skips the current word.
    if offset < 0 then
        vim.fn.search(pattern, "bcW", vim.fn.line("."), WORD_SEARCH_TIMEOUT_MS)
    end

    for _ = 1, math.abs(offset) do
        if vim.fn.search(pattern, flags, 0, WORD_SEARCH_TIMEOUT_MS) == 0 then break end
    end

    jump_target = vim.api.nvim_win_get_cursor(0)
    vim.cmd("normal! zv")
end

local jump = function(offset)
    if word_pattern and word_match_win == vim.api.nvim_get_current_win() then
        return jump_word(word_pattern, offset)
    end

    if highlighted_buf ~= vim.api.nvim_get_current_buf() then
        -- Preserve native rare-word motions only when spell checking is enabled.
        if vim.wo.spell then
            local keys = offset > 0 and "]r" or "[r"
            vim.cmd.normal({ args = { math.abs(offset) .. keys }, bang = true })
        end
        return
    end

    local namespace_id = vim.api.nvim_get_namespaces()[REFERENCE_NAMESPACE]
    if not namespace_id then return end

    local references = vim.api.nvim_buf_get_extmarks(highlighted_buf, namespace_id, 0, -1, {
        details = true,
    })

    local reference_count = #references
    if reference_count < MIN_REFERENCE_COUNT then return end

    -- Cursor rows are one-based. Extmark rows and both columns are zero-based.
    local cursor = vim.api.nvim_win_get_cursor(0)
    local cursor_row, cursor_col = cursor[1] - 1, cursor[2]

    for current_index, reference in ipairs(references) do
        if contains_cursor(reference, cursor_row, cursor_col) then
            -- Wrap in both directions using a zero-based index.
            local target_index = (current_index - 1 + offset) % reference_count + 1
            if target_index == current_index then return end

            local target = references[target_index]
            local target_row, target_col = target[2], target[3]
            jump_target = { target_row + 1, target_col }

            vim.cmd("normal! m'")
            vim.api.nvim_win_set_cursor(0, jump_target)
            vim.cmd("normal! zv")
            return
        end
    end
end

return {
    next = function() jump(vim.v.count1) end,
    previous = function() jump(-vim.v.count1) end,
}
