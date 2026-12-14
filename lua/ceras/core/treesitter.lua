local M = {}

local MAX_FILE_SIZE = 1024 * 1024
local MAX_LINE_COUNT = 20000

M.is_large_buffer = function(bufnr)
    local lines = vim.api.nvim_buf_line_count(bufnr)

    if lines > MAX_LINE_COUNT then
        return true
    end

    local size = vim.api.nvim_buf_get_offset(bufnr, lines)

    return size > MAX_FILE_SIZE
end

M.get_supported_language = function(bufnr, query_type)
    local is_non_file_buffer = vim.bo[bufnr].buftype ~= ""
    if is_non_file_buffer then return nil, "special_buffer" end

    if M.is_large_buffer(bufnr) then return nil, "large_buffer" end

    local filetype = vim.bo[bufnr].filetype
    local lang = vim.treesitter.language.get_lang(filetype)

    if not lang then return end

    local is_query_available, query = pcall(vim.treesitter.query.get, lang, query_type)
    if not is_query_available or not query then return end

    return lang
end

M.get_adjacent_captured_nodes = function(bufnr, query_type, capture_name, is_forward)
    if bufnr ~= vim.api.nvim_get_current_buf() then return end

    local language = M.get_supported_language(bufnr, query_type)
    if not language then return end

    local query = vim.treesitter.query.get(language, query_type)
    if query == nil then return end

    local is_parsed, trees = pcall(function()
        return vim.treesitter.get_parser(bufnr, language):parse()
    end)
    if not is_parsed or not trees or not trees[1] then return end

    local root = trees[1]:root()
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    local current_node = root:named_descendant_for_range(row - 1, col, row - 1, col + 1)

    local captured_nodes = {}

    local collect_captured_nodes = function(target_row)
        for capture_id, node, metadata in query:iter_captures(root, bufnr, target_row, target_row + 1) do
            if query.captures[capture_id] == capture_name then
                local capture_metadata = metadata[capture_id] or {}
                local node_id = node:id()

                -- An explicit exclusion takes precedence over other captures of the same node.
                if capture_metadata["swap.exclude"] == "true" then
                    captured_nodes[node_id] = false
                elseif captured_nodes[node_id] ~= false
                    and not capture_metadata.range and not capture_metadata.offset
                then
                    captured_nodes[node_id] = true
                end
            end
        end
    end

    collect_captured_nodes(row - 1)

    -- Find the nearest captured ancestor of the node under the cursor.
    while current_node do
        if current_node:extra() or captured_nodes[current_node:id()] == false then return end
        if captured_nodes[current_node:id()] then break end

        current_node = current_node:parent()
    end
    if not current_node then return end

    local adjacent_node

    if is_forward then
        adjacent_node = current_node:next_named_sibling()
    else
        adjacent_node = current_node:prev_named_sibling()
    end

    if not adjacent_node or adjacent_node:extra() then return end

    -- A sibling may start on a different line from the cursor.
    local adjacent_row = adjacent_node:start()
    if adjacent_row ~= row - 1 then
        collect_captured_nodes(adjacent_row)
    end

    if not captured_nodes[current_node:id()] or not captured_nodes[adjacent_node:id()] then return end

    -- Avoid swapping within an invalid syntax scope.
    local parent_node = current_node:parent()
    if not parent_node or parent_node:has_error() then return end

    return current_node, adjacent_node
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

    local text_before_moved_first_node = table.concat(second_text, "\n") .. table.concat(separator_text, "\n")
    local replacement = text_before_moved_first_node .. table.concat(first_text, "\n")

    local lines_before_moved_first_node = vim.split(text_before_moved_first_node, "\n", { plain = true })
    local line_count = #lines_before_moved_first_node

    local moved_first_row = first_start_row + line_count - 1
    local moved_first_col

    -- The original column only matters when the node stays on the same line.
    if line_count == 1 then
        moved_first_col = first_start_col + #lines_before_moved_first_node[1]
    else
        moved_first_col = #lines_before_moved_first_node[line_count]
    end

    vim.api.nvim_buf_set_text(bufnr,
        first_start_row, first_start_col, second_end_row, second_end_col,
        vim.split(replacement, "\n", { plain = true }))

    return true, {
        first_node = { moved_first_row + 1, moved_first_col },
        second_node = { first_start_row + 1, first_start_col },
    }
end

return M
