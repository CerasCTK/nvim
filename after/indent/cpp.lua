-- Indent lambda bodies inside calls. J1 would also change C++ labels and declarations.
vim.opt_local.cinoptions:append({
    "j1", -- Indent lambda bodies inside function calls
    "(s", -- Indent unclosed parentheses by one shiftwidth
    "m1", -- Align closing parentheses with the opening line
})
vim.b.undo_indent = (vim.b.undo_indent or "setlocal cindent<") .. " | setlocal cinoptions<"

if vim.bo.indentexpr ~= "" or vim.bo.buftype ~= "" then return end

local buffer = require("ceras.core.buffer")

local function initializer_indent(row, col)
    local parser = vim.treesitter.get_parser(0, "cpp")
    if not parser then return end

    local trees = parser:parse({ row, row + 1 })
    if not trees or not trees[1] then return end

    local comma = trees[1]:root():descendant_for_range(row, col, row, col)
    if not comma or comma:type() ~= "," then return end

    local list = comma:parent()
    if not list or list:type() ~= "initializer_list" then return end

    -- Align with the first item even when the preceding item spans multiple lines.
    local first = list:named_child(0)
    if first and first:start() > list:start() then
        return vim.fn.indent(first:start() + 1)
    end
end

-- selene: allow(global_usage)
_G.ceras_cpp_indent = function()
    local line = vim.v.lnum
    local previous = vim.fn.prevnonblank(line - 1)
    local text = vim.fn.getline(previous)
    local comma = text:find(",%s*$") or text:find(",%s*//")
    if comma and not vim.fn.getline(line):find("^%s*}") and not buffer.is_large_buffer(0) then
        local ok, indent = pcall(initializer_indent, previous - 1, comma - 1)
        if ok and indent then return indent end
    end

    return vim.fn.cindent(line)
end

vim.bo.indentexpr = "v:lua.ceras_cpp_indent()"
vim.b.undo_indent = vim.b.undo_indent .. " | setlocal indentexpr<"
