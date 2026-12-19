local M = {}
local api = vim.api
local group = api.nvim_create_augroup("CerasTabBuffers", { clear = true })

-- Tab handles survive :tabmove. Keep hidden files until explicitly closed.
local tabs = {}
local function members(tab)
    tabs[tab] = tabs[tab] or {}
    return tabs[tab]
end

local function is_file(buf)
    if not api.nvim_buf_is_valid(buf) then return false end
    local bo = vim.bo[buf]
    return bo.buflisted and bo.buftype == ""
end

local function track(tab, buf)
    if is_file(buf) then members(tab)[buf] = true end
end

local function seed()
    local pages = api.nvim_list_tabpages()
    -- Wait for startup splits and -p tabs before assigning hidden arguments.
    if #pages == 1 and vim.v.vim_did_enter == 1 then
        for _, buf in ipairs(api.nvim_list_bufs()) do track(pages[1], buf) end
    else
        for _, tab in ipairs(pages) do
            for _, win in ipairs(api.nvim_tabpage_list_wins(tab)) do
                track(tab, api.nvim_win_get_buf(win))
            end
        end
    end
end

-- :tabnew still shows the previous file at TabEnter. :tab split can
-- enter a new tab without firing BufEnter at all.
api.nvim_create_autocmd({ "BufAdd", "BufEnter", "BufWinEnter", "TabNewEntered" }, {
    group = group,
    callback = function(event)
        track(api.nvim_get_current_tabpage(), event.buf)
    end,
})

api.nvim_create_autocmd("BufDelete", {
    group = group,
    callback = function(event)
        -- A rename can emit BufDelete followed by BufAdd for the same id.
        vim.schedule(function()
            if api.nvim_buf_is_valid(event.buf) and vim.bo[event.buf].buflisted then return end
            for _, set in pairs(tabs) do set[event.buf] = nil end
        end)
    end,
})

api.nvim_create_autocmd("TabClosed", {
    group = group,
    callback = function()
        for tab in pairs(tabs) do
            if not api.nvim_tabpage_is_valid(tab) then tabs[tab] = nil end
        end
    end,
})

api.nvim_create_autocmd("VimEnter", { group = group, once = true, callback = seed })
seed()

function M.contains(buf, tab)
    local set = tabs[tab or api.nvim_get_current_tabpage()]
    return set ~= nil and set[buf] == true and is_file(buf)
end

function M.list()
    local tab = api.nvim_get_current_tabpage()
    local result = {}
    for buf in pairs(members(tab)) do
        if is_file(buf) then result[#result + 1] = buf end
    end
    table.sort(result)
    return result
end

function M.close(buf)
    local tab = api.nvim_get_current_tabpage()
    if not M.contains(buf, tab) then return end
    local shared = false
    for other, set in pairs(tabs) do
        if other ~= tab and set[buf] then shared = true end
    end

    local wins = {}
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
        if api.nvim_win_get_tabpage(win) == tab then
            if vim.wo[win].winfixbuf then return end
            wins[#wins + 1] = win
        else
            shared = true
        end
    end

    local discard = false
    if not shared and vim.bo[buf].modified then
        local name = vim.fn.fnamemodify(api.nvim_buf_get_name(buf), ":t")
        if name == "" then name = "[No Name]" end
        local choice = vim.fn.confirm("Save changes to " .. name .. "?", "&Save\n&Discard\n&Cancel", 3)
        if choice == 1 then
            local ok, err = pcall(api.nvim_buf_call, buf, vim.cmd.write)
            if not ok then
                vim.notify(tostring(err), vim.log.levels.ERROR)
                return
            end
        elseif choice == 2 then
            discard = true
        else
            return
        end
    end

    if #wins > 0 then
        local replacement
        for other in pairs(tabs[tab]) do
            if other ~= buf and (not replacement or other < replacement) and is_file(other) then
                replacement = other
            end
        end
        replacement = replacement or api.nvim_create_buf(true, false)
        for _, win in ipairs(wins) do api.nvim_win_set_buf(win, replacement) end
    end

    if shared then
        tabs[tab][buf] = nil
        api.nvim_exec_autocmds("User", { pattern = "CerasTabBuffersChanged" })
    elseif api.nvim_buf_is_valid(buf) then
        api.nvim_buf_delete(buf, { force = discard })
    end
end

return M
