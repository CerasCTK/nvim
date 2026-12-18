local M = {}

local status_line_group = vim.api.nvim_create_augroup("CerasStatusline", { clear = true })

local modes = {
    n = { "NORMAL", "Normal" },
    i = { "INSERT", "Insert" },
    v = { "VISUAL", "Visual" },
    V = { "V-LINE", "Visual" },
    ["\22"] = { "V-BLOCK", "Visual" },
    s = { "SELECT", "Visual" },
    S = { "S-LINE", "Visual" },
    ["\19"] = { "S-BLOCK", "Visual" },
    R = { "REPLACE", "Replace" },
    c = { "COMMAND", "Command" },
    t = { "TERMINAL", "Terminal" },
    ["!"] = { "SHELL", "Terminal" },
}

-- Precompute centered labels so switching modes never shifts the filename.
for _, spec in pairs(modes) do
    local padding = 10 - #spec[1]
    local left = math.floor(padding / 2)
    spec.full = string.rep(" ", left) .. spec[1] .. string.rep(" ", padding - left)
end

local mode = function(width)
    local current = vim.api.nvim_get_mode().mode
    local spec = modes[current:sub(1, 1)] or modes.n

    local label = width < 45 and (" " .. spec[1]:sub(1, 1) .. " ") or spec.full
    return "%#StatusMode" .. spec[2] .. "#" .. label .. "%*"
end

-- Diagnostic
local diagnostics = {
    { "", "Error" },
    { "", "Warn" },
    { "", "Info" },
    { "", "Hint" },
}

local update_diagnostics = function(buf)
    local counts = vim.diagnostic.count(buf)
    local result = {}

    for severity, spec in ipairs(diagnostics) do
        local count = counts[severity]

        if count and count > 0 then
            result[#result + 1] = ("%%#StatusDiagnostic%s#%s %d"):format(
                spec[2],
                spec[1],
                count
            )
        end
    end

    vim.b[buf].status_diagnostics = table.concat(result, "  ")
end

vim.api.nvim_create_autocmd("DiagnosticChanged", {
    group = status_line_group,
    callback = function(args)
        update_diagnostics(args.buf)
        if args.buf == vim.api.nvim_get_current_buf() then vim.cmd.redrawstatus() end
    end,
})

-- LSP
local update_lsp = function(buf)
    local names = {}

    for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
        names[#names + 1] = client.name
    end

    table.sort(names)
    local label = table.concat(names, ", ")
    if vim.fn.strdisplaywidth(label) > 18 then
        label = "LSP " .. #names
    end
    vim.b[buf].status_lsp = label
end

vim.api.nvim_create_autocmd({ "LspAttach", "LspDetach" }, {
    group = status_line_group,
    callback = function(args)
        vim.schedule(function()
            if not vim.api.nvim_buf_is_loaded(args.buf) then return end

            update_lsp(args.buf)
            if args.buf == vim.api.nvim_get_current_buf() then vim.cmd.redrawstatus() end
        end)
    end,
})

-- Git
local escape = function(text)
    return (text:gsub("%%", "%%%%"))
end

local git = function(width)
    local status = vim.b.gitsigns_status_dict

    if not status or not status.head or status.head == "" then
        return ""
    end

    -- Native groups truncate by display cells and preserve the branch suffix.
    local limit = width >= 120 and 22 or 14
    local result = "%#StatusInfo#   %." .. limit .. "(" .. escape(status.head) .. "%)"

    if width >= 130 then
        if (status.added or 0) > 0 then
            result = result .. "  +" .. status.added
        end

        if (status.changed or 0) > 0 then
            result = result .. " ~" .. status.changed
        end

        if (status.removed or 0) > 0 then
            result = result .. " -" .. status.removed
        end
    end

    return result .. "%*"
end

-- File
local icons = {
    lua = "󰢱", vim = "", python = "", c = "", cpp = "",
    javascript = "", typescript = "", json = "", markdown = "",
    html = "", css = "", sh = "", ps1 = "󰨊",
}

local update_path = function()
    if vim.bo.buftype ~= "" or vim.api.nvim_buf_get_name(0) == "" then
        vim.w.status_path = ""
        return
    end

    local path = vim.fn.expand("%:.:h")

    if path == "" or path == "." then
        path = ""
    else
        path = path:gsub("\\", "/"):gsub("/?$", "/")
    end

    vim.w.status_path = escape(path)
end

vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter", "BufFilePost", "DirChanged" }, {
    group = status_line_group,
    callback = update_path,
})

local file = function(width)
    local result = "  "

    if width >= 45 and vim.bo.buftype == "" then
        result = result .. "%#StatusInfo#" .. (icons[vim.bo.filetype] or "") .. " "
    end

    result = result .. "%<"
    if width >= 120 then
        result = result .. "%#StatusPath#" .. (vim.w.status_path or "")
    end

    result = result .. "%#StatusFile#%t"

    if vim.bo.modified then
        result = result .. "%#StatusModified# ●"
    end

    if vim.bo.readonly then
        result = result .. "%#StatusInfo# "
    end

    return result .. "%*"
end

local default_format = vim.o.fileformats:match("^[^,]+") or "unix"

M.render = function()
    local width = vim.o.columns
    local b = vim.b
    local bo = vim.bo

    local result = {
        mode(width),
    }

    if width >= 80 then
        result[#result + 1] = git(width)
    end

    result[#result + 1] = file(width)
    result[#result + 1] = "%=  "

    local diagnostic_text = width >= 55 and b.status_diagnostics
    if diagnostic_text and diagnostic_text ~= "" then
        result[#result + 1] = diagnostic_text .. "%*  "
    end

    local lsp = width >= 110 and b.status_lsp
    if lsp and lsp ~= "" then
        result[#result + 1] = "%#StatusInfo#" .. escape(lsp) .. "%*  "
    end

    if width >= 100 and bo.fileencoding ~= "" and bo.fileencoding ~= "utf-8" then
        result[#result + 1] = "%#StatusInfo#" .. bo.fileencoding .. "%*  "
    end

    if width >= 100 and bo.buftype == "" and bo.fileformat ~= default_format then
        local format = bo.fileformat == "dos" and "CRLF" or bo.fileformat == "unix" and "LF" or "CR"
        result[#result + 1] = "%#StatusInfo#" .. format .. "%*  "
    end

    if width >= 85 and bo.filetype ~= "" then
        result[#result + 1] = "%#StatusInfo#%.12{&filetype}%*  "
    end

    if width >= 70 then
        result[#result + 1] = "%#StatusPosition#  %l:%v  %p%%  %*"
    else
        result[#result + 1] = "%#StatusPosition# %l:%v %*"
    end

    return table.concat(result)
end

update_path()
update_diagnostics(vim.api.nvim_get_current_buf())
update_lsp(vim.api.nvim_get_current_buf())

vim.opt.statusline = "%!v:lua.require'ceras.statusline'.render()"
vim.opt.showmode = false

return M
