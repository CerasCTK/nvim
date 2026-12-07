if vim.bo.indentexpr ~= "GetLuaIndent()" then return end

_G.ceras_lua_indent = function()
    local amount = vim.fn.GetLuaIndent()
    local previous = vim.fn.prevnonblank(vim.v.lnum - 1)

    if previous == 0 then return amount end

    local current_line = vim.fn.getline(vim.v.lnum)
    local previous_line = vim.fn.getline(previous)

    local then_without_comment = current_line:match("^%s*then%s*$")
    local then_with_comment = current_line:match("^%s*then%s*%-%-")

    local is_standalone_then = then_without_comment or then_with_comment

    local starts_with_if = previous_line:match("^%s*if%f[^%w_]")
    local starts_with_elseif = previous_line:match("^%s*elseif%f[^%w_]")

    local is_condition_start = starts_with_if or starts_with_elseif

    if is_standalone_then
        and is_condition_start
        and amount == vim.fn.indent(previous) + vim.fn.shiftwidth()
    then
        return vim.fn.indent(previous)
    end

    local starts_with_and = previous_line:match("^%s*and%f[^%w_]")
    local starts_with_or = previous_line:match("^%s*or%f[^%w_]")

    local is_condition_continuation = starts_with_and or starts_with_or

    if is_standalone_then
        and is_condition_continuation
        and amount == vim.fn.indent(previous)
    then
        return math.max(0, amount - vim.fn.shiftwidth())
    end

    return amount
end

vim.bo.indentexpr = "v:lua.ceras_lua_indent()"
vim.opt_local.indentkeys:append("0=then")
