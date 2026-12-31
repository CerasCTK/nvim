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
        format_on_save = false,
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
                version = "main",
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
            {
                src = "https://github.com/JoosepAlviste/nvim-ts-context-commentstring",
                version = "main",
                enabled = not compat.has("0.11"),
                config = "ts-context-commentstring",
            },

            -- Markdown preview
            {
                src = "https://github.com/MeanderingProgrammer/render-markdown.nvim",
                version = "main",
                config = "render-markdown",
            },

            -- Indentation
            {
                src = "https://github.com/lukas-reineke/indent-blankline.nvim",
                version = "master",
                config = "indent-blankline",
            },
            {
                src = "https://github.com/nvim-mini/mini.indentscope",
                version = "main",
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
            {
                src = "https://github.com/nvim-mini/mini.surround",
                version = "main",
                config = "mini-surround",
            },
            {
                src = "https://github.com/windwp/nvim-ts-autotag",
                version = "main",
                config = "autotag",
            },

            -- Color highlighting
            {
                src = "https://github.com/catgoose/nvim-colorizer.lua",
                version = "master",
                config = "colorizer",
            },

            -- Formatting and linting
            {
                src = "https://github.com/stevearc/conform.nvim",
                version = "master",
                config = "conform",
            },
            {
                src = "https://github.com/mfussenegger/nvim-lint",
                version = "master",
                config = "lint",
            },

            -- Command line and messages
            {
                src = "https://github.com/folke/noice.nvim",
                version = "main",
                config = "noice",
            },
            {
                src = "https://github.com/kevinhwang91/nvim-hlslens",
                version = "main",
                config = "hlslens",
            },
            {
                src = "https://github.com/nacro90/numb.nvim",
                version = "master",
                config = "numb",
            },

            -- File and window navigation
            {
                src = "https://codeberg.org/andyg/leap.nvim",
                version = "main",
                config = "leap",
            },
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
                version = "main",
                config = "toggleterm",
            },

            -- Winbar
            {
                src = "https://github.com/Bekaboo/dropbar.nvim",
                version = "master",
                enabled = use_dropbar,
                config = "dropbar",
            },
            {
                src = "https://github.com/SmiteshP/nvim-navic",
                version = "master",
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
                version = "main",
                config = "bufferline",
            },

            -- Workspace and sessions
            {
                src = "https://github.com/stevearc/resession.nvim",
                version = "master",
                config = "resession",
            },

            -- Search and dashboard
            {
                src = "https://github.com/nvim-telescope/telescope-fzf-native.nvim",
                version = "main",
            },
            {
                src = "https://github.com/tomasky/bookmarks.nvim",
                version = "main",
                config = "bookmarks",
            },
            {
                src = "https://github.com/nvim-telescope/telescope.nvim",
                version = "v0.2.2",
                config = "telescope",
            },
            {
                src = "https://github.com/MagicDuck/grug-far.nvim",
                version = compat.has("0.11") and "main" or "1.6.3",
                config = "grug-far",
            },
            {
                src = "https://github.com/folke/todo-comments.nvim",
                version = "main",
                config = "todo",
            },
            {
                src = "https://github.com/goolord/alpha-nvim",
                version = "main",
                config = "alpha",
            },

            -- Debugging
            {
                src = "https://github.com/mfussenegger/nvim-dap",
                version = compat.has("0.12") and "master"
                    or compat.has("0.11") and "74445dd83b45d8bc1dec5692f14c7be007141ca6"
                    or "bd3e14aa277aed6a5e73b65f4dd2ad193a4a79d1",
                config = "dap",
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
