local compat = require("ceras.environment.compat")
local has_nvim_011 = compat.has("0.11")

local M = {}

local in_workspace = function(client, uri)
    for _, folder in ipairs(client.workspace_folders or {}) do
        if vim.startswith(uri, folder.uri:gsub("/$", "") .. "/") then return true end
    end

    return false
end

local matches_filter = function(filter, path, current_path)
    if filter.scheme and filter.scheme ~= "file" then return false end

    local pattern = filter.pattern
    local glob = pattern.glob

    if pattern.options and pattern.options.ignoreCase then
        glob, path = glob:lower(), path:lower()
    end

    if not vim.glob.to_lpeg(glob):match(path) then return false end
    if not pattern.matches then return true end

    local stat = vim.uv.fs_stat(current_path)
    return stat and pattern.matches == (stat.type == "directory" and "folder" or "file")
end

local for_each_client = function(data, operation, callback)
    local old_uri = compat.uri_from_fname(data.source)
    local params = {
        files = {
            { oldUri = old_uri, newUri = compat.uri_from_fname(data.destination) },
        },
    }

    -- Match the original path even after the file has moved.
    local path = vim.fs.normalize(data.source)
    local current_path = operation == "willRename" and data.source or data.destination

    for _, client in ipairs(vim.lsp.get_clients()) do
        local registration = vim.tbl_get(client.server_capabilities, "workspace", "fileOperations", operation)

        if registration and in_workspace(client, old_uri) then
            for _, filter in ipairs(registration.filters) do
                if matches_filter(filter, path, current_path) then
                    callback(client, params)
                    break
                end
            end
        end
    end
end

M.apply_edits_before_rename = function(data)
    for_each_client(data, "willRename", function(client, params)
        local response

        if has_nvim_011 then
            response = client:request_sync("workspace/willRenameFiles", params, 1000)
        else
            response = client.request_sync("workspace/willRenameFiles", params, 1000)
        end

        if response and not response.err and type(response.result) == "table" then
            vim.lsp.util.apply_workspace_edit(response.result, client.offset_encoding)
        end
    end)
end

M.notify_rename_completed = function(data)
    for_each_client(data, "didRename", function(client, params)
        if has_nvim_011 then
            client:notify("workspace/didRenameFiles", params)
        else
            client.notify("workspace/didRenameFiles", params)
        end
    end)
end

return M
