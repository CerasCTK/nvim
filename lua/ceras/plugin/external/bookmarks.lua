local icons = require("ceras.core.icons")
local navigation = require("ceras.core.navigation")
local bookmarks = require("bookmarks")

local state = vim.fn.stdpath("state")
if vim.fn.isdirectory(state) == 0 then
    vim.fn.mkdir(state, "p")
end

bookmarks.setup({
    save_file = vim.fs.joinpath(state, "bookmarks.json"),
    sign_priority = 20,
    signs = {
        add = { text = icons.bookmark.add },
        ann = { text = icons.bookmark.annotation },
    },
    keywords = {
        ["@t"] = icons.bookmark.keyword.todo,
        ["@w"] = icons.bookmark.keyword.warning,
        ["@f"] = icons.bookmark.keyword.fix,
        ["@n"] = icons.bookmark.keyword.note,
    },
})

local function find_bookmarks()
    if not package.loaded["ceras.plugin.external.telescope"] then
        return bookmarks.bookmark_list()
    end

    require("telescope").extensions.bookmarks.list()
end

vim.keymap.set("n", "<leader>mm", bookmarks.bookmark_toggle, { desc = "Toggle bookmark" })
vim.keymap.set("n", "<leader>ma", bookmarks.bookmark_ann, { desc = "Add or edit bookmark annotation" })
vim.keymap.set(
    "n",
    "<leader>mj",
    navigation.motion("<leader>mj", bookmarks.bookmark_next),
    { desc = "Next bookmark in buffer" }
)
vim.keymap.set(
    "n",
    "<leader>mk",
    navigation.motion("<leader>mk", bookmarks.bookmark_prev),
    { desc = "Previous bookmark in buffer" }
)
vim.keymap.set("n", "<leader>fm", find_bookmarks, { desc = "Find bookmarks" })
