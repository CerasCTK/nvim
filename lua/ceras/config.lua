local compat = require("ceras.environment.compat")

-- Use "mini.icons" or "nvim-web-devicons".
local icon_provider = "mini.icons"

local use_dropbar = compat.has("0.11")

local config = {
    color = {
        scheme = "celour",
        background = "dark",
        variant = "corona",
    },
    editor = {
        smooth_scroll = true,
    },
    workspace = {
        default_mode = "auto",

        -- Literal paths relative to the project root.
        root_markers = {
            ".git",
            "package.json",
            "build/compile_commands.json",
        },

        -- Additional markers without replacing the defaults.
        extra_root_markers = {},

        -- Direct children of these directories are treated as project roots.
        -- Set this in custom.config.lua if needed.
        -- The `projects_directory` setting is still supported.
        projects_directories = nil,
        -- projects_directory = nil,
    },
    lsp = {
        inlay_hint = false,
        codelens = false,
        semantic_tokens = true,
        document_highlight = true,
        servers = {
            lua_ls = {
                enabled = true,
            },
            clangd = {
                enabled = true,
            },
            basedpyright = {
                enabled = true,
            },
        },
    },
    plugin = {
        -- Supported modes: native, offline, online.
        mode = "online",
        external = {
            -- Theme and startup notifications
            {
                src = "https://github.com/CerasCTK/celour.nvim",
                version = "main",
                colorscheme = "celour",
                config = "celour",
            },
            {
                src = "https://github.com/rcarriga/nvim-notify",
                version = "master",
                config = "notify",
            },

            -- Shared dependencies and icon providers
            {
                src = "https://github.com/nvim-lua/plenary.nvim",
                version = "master",
            },
            {
                src = "https://github.com/Muniftanjim/nui.nvim",
                version = "main",
                config = "nui",
            },
            {
                src = "https://github.com/nvim-mini/mini.icons",
                version = "v0.17.0",
                enabled = icon_provider == "mini.icons",
                config = "mini-icons",
            },
            {
                src = "https://github.com/nvim-tree/nvim-web-devicons",
                version = "master",
                enabled = icon_provider == "nvim-web-devicons",
            },

            -- Tree-sitter
            {
                src = "https://github.com/nvim-treesitter/nvim-treesitter",
                version = "main",
                enabled = compat.has("0.12"),
                config = "treesitter",
            },
            {
                src = "https://github.com/nvim-treesitter/nvim-treesitter-textobjects",
                version = "main",
                enabled = compat.has("0.12"),
                config = "treesitter-textobjects",
            },
            {
                src = "https://github.com/nvim-treesitter/nvim-treesitter-context",
                version = "master",
                config = "treesitter-context",
            },

            -- Indentation
            {
                src = "https://github.com/lukas-reineke/indent-blankline.nvim",
                version = "v3.11.1",
                config = "indent-blankline",
            },
            {
                src = "https://github.com/nvim-mini/mini.indentscope",
                version = "v0.19.0",
                config = "mini-indentscope",
            },

            -- Snippets, completion and pairs
            {
                src = "https://github.com/rafamadriz/friendly-snippets",
                version = "main",
            },
            {
                src = "https://github.com/saghen/blink.cmp",
                version = "v1",
                config = "blink",
            },
            {
                src = "https://github.com/windwp/nvim-autopairs",
                version = "master",
                config = "autopairs",
            },

            -- Command line and messages
            {
                src = "https://github.com/folke/noice.nvim",
                version = "7bfd942445fb63089b59f97ca487d605e715f155",
                config = "noice",
            },
            {
                src = "https://github.com/nacro90/numb.nvim",
                version = "40548e23f3b053defdc5daa99943e05132b99cc9",
                config = "numb",
            },

            -- File and window navigation
            {
                src = "https://github.com/s1n7ax/nvim-window-picker",
                version = "main",
                config = "window-picker",
            },
            {
                src = "https://github.com/nvim-neo-tree/neo-tree.nvim",
                version = "v3.x",
                config = "neotree",
            },

            -- Terminal
            {
                src = "https://github.com/akinsho/toggleterm.nvim",
                version = "9a88eae817ef395952e08650b3283726786fb5fb",
                config = "toggleterm",
            },

            -- Winbar
            {
                src = "https://github.com/Bekaboo/dropbar.nvim",
                version = "v14.3.1",
                enabled = use_dropbar,
                config = "dropbar",
            },
            {
                src = "https://github.com/SmiteshP/nvim-navic",
                version = "455808fd0fae06e6d70fadfd61432275db8f34ce",
                enabled = not use_dropbar,
                config = "navic",
            },

            -- Git signs, status column and status lines
            {
                src = "https://github.com/lewis6991/gitsigns.nvim",
                version = "v1.0.2",
                config = "gitsigns",
            },
            {
                src = "https://github.com/luukvbaal/statuscol.nvim",
                version = "887b8a03ea3804628505c9002fd07bd06a3db2e0",
                config = "statuscolumn",
            },
            {
                src = "https://github.com/nvim-lualine/lualine.nvim",
                version = "master",
                config = "lualine",
            },
            {
                src = "https://github.com/akinsho/bufferline.nvim",
                version = "v4.9.1",
                config = "bufferline",
            },

            -- Search and dashboard
            {
                src = "https://github.com/nvim-telescope/telescope-fzf-native.nvim",
                version = "b25b749b9db64d375d782094e2b9dce53ad53a40",
            },
            {
                src = "https://github.com/nvim-telescope/telescope.nvim",
                version = "v0.2.2",
                config = "telescope",
            },
            {
                src = "https://github.com/folke/todo-comments.nvim",
                version = "v1.5.0",
                config = "todo",
            },
            {
                src = "https://github.com/goolord/alpha-nvim",
                version = "764cb9e230ac64c22074085a89dfc2b59ef42ea0",
                config = "alpha",
            },
        },
    },
    experimental = {
        ui2 = true,
    },
}

local custom_config_path = vim.fs.joinpath(vim.fn.stdpath("config"), "custom.config.lua")

if vim.fn.filereadable(custom_config_path) == 0 then
    return config
end

local ok, custom_config = pcall(dofile, custom_config_path)

if not ok then
    vim.notify(tostring(custom_config), vim.log.levels.WARN, { title = "Custom configuration" })
    return config
end

if type(custom_config) ~= "table" then
    vim.notify("Custom configuration must return a table", vim.log.levels.WARN, { title = "Custom configuration" })
    return config
end

return vim.tbl_deep_extend("force", config, custom_config)
