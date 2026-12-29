require("nvim-ts-autotag").setup({
    opts = {
        -- Avoid incorrect completion of self-closing tags in JSX/TSX.
        -- https://github.com/windwp/nvim-ts-autotag/issues/124
        enable_close_on_slash = false,
    },
})
