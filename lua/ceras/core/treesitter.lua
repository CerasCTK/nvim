local M = {}

M.get_supported_language = function(bufnr, query_type)
    local is_non_file_buffer = vim.bo[bufnr].buftype ~= ""
    if is_non_file_buffer then return nil, "special_buffer" end

    local filetype = vim.bo[bufnr].filetype
    local lang = vim.treesitter.language.get_lang(filetype)

    if not lang then return end

    local is_query_available, query = pcall(vim.treesitter.query.get, lang, query_type)
    if not is_query_available or not query then return end

    return lang
end

M.swap_nodes = function(bufnr, first_node, second_node)
    if not first_node or not second_node then return false end
    if not vim.bo[bufnr].modifiable then return false end

    local first_start_row, first_start_col, first_end_row, first_end_col = first_node:range()
    local second_start_row, second_start_col, second_end_row, second_end_col = second_node:range()

    if first_end_row > second_start_row
        or (first_end_row == second_start_row and first_end_col > second_start_col)
    then
        return false
    end

    local first_text = vim.api.nvim_buf_get_text(bufnr,
        first_start_row, first_start_col, first_end_row, first_end_col, {})
    local second_text = vim.api.nvim_buf_get_text(bufnr,
        second_start_row, second_start_col, second_end_row, second_end_col, {})
    local separator_text = vim.api.nvim_buf_get_text(bufnr,
        first_end_row, first_end_col, second_start_row, second_start_col, {})

    local replacement = table.concat(second_text, "\n") .. table.concat(separator_text, "\n") .. table.concat(first_text, "\n")

    vim.api.nvim_buf_set_text(bufnr,
        first_start_row, first_start_col, second_end_row, second_end_col,
        vim.split(replacement, "\n", { plain = true }))

    return true
end

return M
