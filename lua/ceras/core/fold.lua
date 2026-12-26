local M = {}

local visible_fold_level = function(row)
    local level = vim.fn.foldlevel(row)
    if level <= 1 then return level end

    local start = vim.fn.foldclosed(row)
    if start == -1 then return level end

    -- A closed parent can hide a deeper fold on the same line.
    local foldtext = vim.wo.foldtext
    vim.wo.foldtext = "v:foldlevel"
    local ok, result = pcall(vim.fn.foldtextresult, start)
    vim.wo.foldtext = foldtext

    if not ok then return level end
    return tonumber(result) or level
end

M.move = function(motion)
    return function()
        if not vim.wo.foldenable then return end

        local view = vim.fn.winsaveview()
        local level = math.max(1, visible_fold_level(view.lnum))
        local remaining = vim.v.count1
        local target = view.lnum

        -- Find the target fold before changing the current fold state.
        while remaining > 0 do
            vim.cmd("normal! " .. motion)

            local row = vim.fn.line(".")
            local depth = visible_fold_level(row)

            if row == target or depth < level then
                vim.fn.winrestview(view)
                return
            end

            target = row

            if depth == level then
                remaining = remaining - 1
            end
        end

        vim.fn.winrestview(view)

        -- Close the current fold only if it is open.
        if vim.fn.foldlevel(view.lnum) > 0 and vim.fn.foldclosed(view.lnum) == -1 then
            vim.cmd("normal! zc")
        end

        vim.fn.cursor(target, 1)
        vim.cmd("normal! zvzz")
    end
end

return M
