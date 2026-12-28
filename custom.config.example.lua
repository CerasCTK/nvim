-- Copy this file to custom.config.lua and uncomment the settings you want to override.
-- Custom configuration is optional and excluded from version control.
-- Optional Windows shortcut when GCC is the preferred compiler.
-- if vim.fn.has("win32") == 1 and vim.env.CC == nil and vim.fn.executable("gcc") == 1 then
--     vim.env.CC = "gcc"
-- end

return {
    color = {
        -- Use a built-in scheme or a plugin's colorscheme field in plugin.external.
        -- scheme = "celour",
        -- background = "dark", -- dark or light
        -- Celour variants: corona, ocean, iris, moss, camellia, polaris.
        -- variant = "corona",
    },
    editor = {
        -- Enable smooth scrolling for half-page and full-page motions.
        -- smooth_scroll = true,

        -- Format files automatically before saving.
        -- Project-specific EditorConfig settings take precedence.
        -- format_on_save = false,
    },
    workspace = {
        -- Supported modes: auto, git, file, manual.
        -- default_mode = "auto",

        -- Replace the default project root markers.
        -- Paths are relative to the project root and interpreted literally.
        -- root_markers = {
        --     ".git",
        --     "package.json",
        --     "build/compile_commands.json",
        -- },

        -- Extend the configured root markers without replacing them.
        -- extra_root_markers = {
        --     "Cargo.toml",
        --     "go.mod",
        --     "pyproject.toml",
        --     "CMakeLists.txt",
        -- },

        -- Direct children of these directories are treated as project roots.
        -- projects_directories = {
        --     "~/Workspace",
        --     "~/Projects",
        --     "D:/Projects",
        -- },

        -- Legacy single-directory setting (still supported).
        -- Prefer projects_directories for new configurations.
        -- Ignored when projects_directories is explicitly set to a list.
        -- projects_directory = "~/Workspace",
    },
    lsp = {
        -- Enable inlay hints by default.
        -- inlay_hint = false,

        -- Enable automatic CodeLens updates by default.
        -- codelens = false,

        -- Enable semantic tokens by default on Neovim 0.12 and later.
        -- Earlier versions retain native semantic highlighting behavior.
        -- semantic_tokens = true,

        servers = {
            lua_ls = {
                -- Enable Lua Language Server.
                -- enabled = true,

                -- Override the language server configuration.
                -- config = {
                --     cmd = { "your-custom-lua-ls" },
                -- },
            },
        },
    },
    plugin = {
        -- native: Skip managed external plugins.
        -- offline: Load installed external plugins without installing new ones.
        -- online: Allow plugin managers to install and load external plugins.
        -- mode = "online",
    },
    experimental = {
        -- Enable the experimental UI2 on supported Neovim versions.
        -- ui2 = true,
    },
}
