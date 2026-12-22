vim.ui.select = function(items, opts, on_choice)
    if #items == 0 then return on_choice(nil, nil) end

    local Menu = require("nui.menu")
    opts = opts or {}
    local format = opts.format_item or tostring
    local lines = {}

    for i, item in ipairs(items) do
        local label = format(item):gsub("[\r\n]+", " ")
        lines[i] = Menu.item(label, { index = i })
    end

    local width = math.max(1, vim.o.columns - 6)
    local title = (opts.prompt or "Select"):gsub("[\r\n]+", " ")

    local finished = false

    local function finish(index)
        if finished then return end
        finished = true
        on_choice(items[index], index)
    end

    local menu = Menu(
        {
            position = "50%",
            zindex = 110,
            border = {
                style = "rounded",
                text = { top = " " .. title .. " ", top_align = "center" },
            },
            win_options = {
                winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder,CursorLine:PmenuSel",
            },
        },
        {
            lines = lines,
            min_width = math.min(width, math.max(32, vim.fn.strdisplaywidth(title) + 4)),
            max_width = width,
            max_height = math.max(1, math.floor(vim.o.lines * 0.5)),
            on_submit = function(node)
                finish(node.index)
            end,
            on_close = function()
                finish(nil)
            end,
        }
    )

    menu:mount()
    menu:on("BufWinLeave", vim.schedule_wrap(function()
        finish(nil)
    end), { once = true })
end
