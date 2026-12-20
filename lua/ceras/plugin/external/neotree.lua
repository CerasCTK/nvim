local command = require("neo-tree.command")

local open_tree = function(source)
    local focused = vim.bo.filetype == "neo-tree" and vim.b.neo_tree_source == source

    command.execute({
        action = focused and "close" or "focus",
        source = source,
    })
end

require("neo-tree").setup({
    window = {
        mappings = {
            ["<space>"] = "none",
        },
    },
})

local sources = {
    { key = "<leader>ef", name = "filesystem" },
    { key = "<leader>eb", name = "buffers" },
    { key = "<leader>eg", name = "git_status" },
}

for _, source in ipairs(sources) do
    vim.keymap.set("n", source.key, function()
        open_tree(source.name)
    end, { desc = "Toggle Neo-tree " .. source.name })
end
