local files = {
    lua = "󰢱", vim = "", python = "", c = "", cpp = "",
    javascript = "", typescript = "", json = "", markdown = "",
    html = "", css = "", sh = "", ps1 = "󰨊",
}

return {
    file = function(filetype)
        return files[filetype] or ""
    end,
}
