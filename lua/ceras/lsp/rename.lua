local compat = require("ceras.environment.compat")

local in_workspace = function(client, uri)
    for _, folder in ipairs(client.workspace_folders or {}) do
        if vim.startswith(uri, folder.uri:gsub("/$", "") .. "/") then
            return true
        end
    end

    return false
end

local matches = function(filter, path, kind)
    if filter.scheme and filter.scheme ~= "file" then return false end

    local pattern = filter.pattern
    if pattern.matches and pattern.matches ~= kind then return false end

    local glob = pattern.glob

    if pattern.options and pattern.options.ignoreCase then
        glob, path = glob:lower(), path:lower()
    end

    return vim.glob.to_lpeg(glob):match(path) ~= nil
end

local send_rename = function(client, params, before)
    if not before then
        if compat.has("0.11") then
            client:notify("workspace/didRenameFiles", params)
        else
            client.notify("workspace/didRenameFiles", params)
        end

        return
    end

    local response

    if compat.has("0.11") then
        response = client:request_sync("workspace/willRenameFiles", params, 1000)
    else
        response = client.request_sync("workspace/willRenameFiles", params, 1000)
    end

    if response and not response.err and type(response.result) == "table" then
        vim.lsp.util.apply_workspace_edit(response.result, client.offset_encoding)
    end
end

local on_rename = function(data, before)
    local operation = before and "willRename" or "didRename"
    local stat = vim.uv.fs_stat(before and data.source or data.destination)
    if not stat then return end

    local kind = stat.type == "directory" and "folder" or "file"
    local path = vim.fs.normalize(data.source)
    local old_uri = vim.uri_from_fname(data.source)
    local new_uri = vim.uri_from_fname(data.destination)

    local params = {
        files = {
            { oldUri = old_uri, newUri = new_uri },
        },
    }

    for _, client in ipairs(vim.lsp.get_clients()) do
        local registration = vim.tbl_get(
            client.server_capabilities,
            "workspace",
            "fileOperations",
            operation
        )

        if registration and in_workspace(client, old_uri) then
            for _, filter in ipairs(registration.filters) do
                if matches(filter, path, kind) then
                    send_rename(client, params, before)
                    break
                end
            end
        end
    end
end

return {
    before = function(data)
        on_rename(data, true)
    end,
    after = function(data)
        on_rename(data, false)
    end,
}
