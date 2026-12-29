local resession = require("resession")

local group = vim.api.nvim_create_augroup("CerasSessions", { clear = true })

local is_file = function(buf)
    return vim.bo[buf].buftype == "" and resession.default_buf_filter(buf)
end

resession.setup({ load_detail = false, buf_filter = is_file })

local session_name = function()
    local root, branch = vim.fn.getcwd(), vim.b.gitsigns_head
    return branch and branch ~= "" and (root .. "@" .. branch) or root
end

local restore = function(target)
    if #vim.fn.getbufinfo({ buflisted = 1, bufmodified = 1 }) > 0 then
        return vim.notify("Save your changes before restoring a session", vim.log.levels.WARN, { title = "Resession" })
    end

    resession.load(target)
end

local list = function()
    restore(nil)
end

vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    desc = "Save the active workspace on exit",
    callback = function()
        if vim.v.exiting ~= 0 or vim.fn.argc(-1) > 0 or not is_file(0) then return end
        resession.save(session_name(), { notify = false })
    end,
})

vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "CerasSessionList",
    desc = "Open the session picker",
    callback = list,
})

vim.keymap.set("n", "<leader>ps", function() resession.save(session_name()) end, { desc = "Save session" })
vim.keymap.set("n", "<leader>pr", function() restore(session_name()) end, { desc = "Restore workspace session" })
vim.keymap.set("n", "<leader>pl", list, { desc = "List sessions" })
vim.keymap.set("n", "<leader>pd", function() resession.delete() end, { desc = "Delete session" })
