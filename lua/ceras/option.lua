local platform = require("ceras.environment.platform")

-- Prefer PowerShell on Windows and fall back to Command Prompt.
if platform.is_windows then
    if vim.fn.executable("pwsh") == 1 then
        vim.opt.shell = "pwsh"
    elseif vim.fn.executable("powershell") == 1 then
        vim.opt.shell = "powershell"
    else
        vim.opt.shell = "cmd.exe"
    end

    if vim.o.shell ~= "cmd.exe" then
        vim.opt.shellcmdflag = "-NoLogo -NoProfile -Command"
        vim.opt.shellxquote = ""
    end
end

-- Disable unused providers
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0

-- Display and scroll settings
vim.opt.number = true
vim.opt.relativenumber = true

vim.opt.cursorline = true

vim.opt.wrap = false

vim.opt.scrolloff = 10
vim.opt.sidescrolloff = 10

vim.opt.termguicolors = true

vim.opt.fillchars = {
    eob = " ",
}

vim.opt.signcolumn = "yes"

-- Native completion
vim.opt.completeopt = { "menu", "menuone", "noselect", "popup" }
vim.opt.pumheight = 15
vim.opt.pumblend = 10

vim.opt.winblend = 0

vim.opt.laststatus = 3

vim.opt.synmaxcol = 300

vim.opt.wildmode = "longest:full,full"

-- Editor and file behaviors
vim.opt.confirm = true

vim.opt.isfname:append("@-@")
vim.opt.path:append("**")

vim.opt.diffopt:append({ "vertical", "linematch:60", "algorithm:histogram" })

-- Auto-generated files
vim.opt.swapfile = false
vim.opt.writebackup = false

local undo_dir = vim.fs.joinpath(vim.fn.stdpath("data"), "undodir")
if vim.fn.isdirectory(undo_dir) == 0 then
    vim.fn.mkdir(undo_dir, "p")
end
vim.opt.undodir = undo_dir
vim.opt.undofile = true

-- Indent and tab behaviors
vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.expandtab = true
vim.opt.smartindent = true

vim.opt.shiftwidth = 4
vim.opt.shiftround = true

-- Search behaviors
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- Split behaviors
vim.opt.splitbelow = true
vim.opt.splitright = true
vim.opt.splitkeep = "screen"

-- Select behaviors
vim.opt.virtualedit = "block"
vim.opt.iskeyword:append("-")

-- System clipboard integration
local is_ssh = vim.env.SSH_CONNECTION ~= nil

if is_ssh then
    local has_ssh_terminal = vim.env.SSH_TTY ~= nil

    if has_ssh_terminal and vim.g.clipboard == nil then
        local osc52 = require("vim.ui.clipboard.osc52")

        vim.g.clipboard = {
            name = "OSC 52",
            copy = {
                ["+"] = osc52.copy("+"),
                ["*"] = osc52.copy("*"),
            },
            paste = {
                ["+"] = osc52.paste("+"),
                ["*"] = osc52.paste("*"),
            },
        }
    end
else
    if platform.is_windows and vim.g.clipboard == nil then
        local win32yank = vim.fn.exepath("win32yank.exe")

        if win32yank ~= "" then
            local copy = { win32yank, "-i", "--crlf" }
            local paste = { win32yank, "-o", "--lf" }

            vim.g.clipboard = {
                name = "win32yank",
                copy = {
                    ["+"] = copy,
                    ["*"] = copy,
                },
                paste = {
                    ["+"] = paste,
                    ["*"] = paste,
                },
                cache_enabled = 1,
            }
        end
    end

    if vim.fn.has("clipboard") == 1 then
        vim.opt.clipboard:append("unnamedplus")
    end
end

-- Folding
vim.opt.foldmethod = "manual"
vim.opt.foldlevel = 99
