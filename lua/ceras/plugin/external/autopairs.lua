local autopairs = require("nvim-autopairs")
local utils = require("nvim-autopairs.utils")

local is_in_quotes = utils.is_in_quotes

-- Mask escaped backslashes and quotes without changing byte offsets.
utils.is_in_quotes = function(line, pos, quote_type)
    local first = line:find("\\", 1, true)

    if first and first < pos then
        line = line:sub(1, pos):gsub("\\[\\'\"`]", "  ")
    end

    return is_in_quotes(line, pos, quote_type)
end

autopairs.setup({
    enabled = function(bufnr)
        return vim.bo[bufnr].buftype == ""
    end,
    map_cr = vim.fn.maparg("<cr>", "i") == "",
    map_bs = vim.fn.maparg("<bs>", "i") == "",
    break_undo = false,
})

vim.api.nvim_create_autocmd("ModeChanged", {
    group = vim.api.nvim_create_augroup("CerasAutopairs", { clear = true }),
    pattern = "*:i",
    desc = "Skip automatic pairs only during block insertion",
    callback = function()
        ---@diagnostic disable-next-line
        autopairs.config.disable_in_visualblock = vim.v.event.old_mode == "\22"
    end,
})

local skip_escaped_quote = function(opts)
    local pos = opts.col - 1
    local escaped = false

    while pos > 0 and opts.line:sub(pos, pos) == "\\" do
        escaped = not escaped
        pos = pos - 1
    end

    if escaped then
        return false
    end
end

for _, quote in ipairs({ '"', "'", "`" }) do
    for _, rule in ipairs(autopairs.get_rules(quote)) do
        rule:with_pair(skip_escaped_quote, 1)
            :with_move(skip_escaped_quote)
            :with_del(skip_escaped_quote)
            :with_cr(skip_escaped_quote)
    end
end

if vim.fn.maparg("<space>", "i") ~= "" then
    return
end

local Rule = require("nvim-autopairs.rule")
local cond = require("nvim-autopairs.conds")

local brackets = {
    ["("] = ")",
    ["["] = "]",
    ["{"] = "}",
}

local is_pair = function(line, left, right)
    return brackets[line:sub(left, left)] == line:sub(right, right)
end

local rules = {
    Rule(" ", " ")
        :with_pair(function(opts)
            return is_pair(opts.line, opts.col - 1, opts.col)
        end)
        :with_move(cond.none())
        :with_del(function(opts)
            return is_pair(opts.line, opts.col - 1, opts.col + 2)
        end)
        :with_cr(cond.none()),
}

for open, close in pairs(brackets) do
    table.insert(
        rules,
        Rule(open .. " ", " " .. close)
            :use_key(close)
            :with_pair(cond.none())
            :with_move(cond.done())
            :with_del(cond.none())
            :replace_map_cr(function(opts)
                return "<bs><del>" .. Rule:get_map_cr(opts)
            end)
    )
end

autopairs.add_rules(rules)
