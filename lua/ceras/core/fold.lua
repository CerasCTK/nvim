local M = {}

M.move = function(motion)
    return function()
        if not vim.wo.foldenable then return end

        local view = vim.fn.winsaveview()
        local level = math.max(1, vim.fn.foldlevel(view.lnum))
        local remaining = vim.v.count1
        local target = view.lnum

        -- Find the target fold before changing the current fold state.
        while remaining > 0 do
            vim.cmd("normal! " .. motion)

            local row = vim.fn.line(".")
            local depth = vim.fn.foldlevel(row)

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
