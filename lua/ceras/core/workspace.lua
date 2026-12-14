local config = require("ceras.config")
local platform = require("ceras.environment.platform")

local M = {}

local supported_modes = { "auto", "git", "file", "manual" }
local selectable_modes = vim.list_extend({ "inherit" }, supported_modes)

local root_markers = {}

local marker_key = function(path)
    return platform.is_windows and path:lower() or path
end

local add_marker = function(marker)
    if type(marker) ~= "string" or marker == "" then return end

    marker = marker:gsub("\\", "/")

    -- Require relative paths. Surround the marker with slashes so the last
    -- check also rejects "." and ".." as the first or last path component.
    if marker:match("^/")
        or marker:match("^%a:")
        or marker:match("/$")
        or marker:find("//", 1, true)
        or ("/" .. marker .. "/"):find("/%.%.?/")
    then
        return
    end

    root_markers[marker_key(marker)] = marker
end

for _, marker in ipairs(config.workspace.root_markers) do
    add_marker(marker)
end

for _, marker in ipairs(config.workspace.extra_root_markers) do
    add_marker(marker)
end

local config_path = vim.fs.normalize(vim.fn.stdpath("config"))

local project_parents = {
    [vim.fs.normalize("~/.config")] = true,
}

local directories = config.workspace.projects_directories or { config.workspace.projects_directory }

for _, directory in ipairs(directories) do
    if type(directory) == "string" and directory ~= "" then
        project_parents[vim.fs.normalize(directory)] = true
    end
end

local root_cache = {}

local resolve_root = function(bufnr, mode)
    local filename = vim.api.nvim_buf_get_name(bufnr)
    local cached = root_cache[bufnr]

    if cached
        and cached.filename == filename
        and cached.mode == mode
    then
        return cached.root
    end

    local root

    if mode == "auto" then
        root = M.find_project_root(bufnr) or M.get_file_directory(bufnr)
    elseif mode == "git" then
        root = M.find_git_root(bufnr)
    elseif mode == "file" then
        root = M.get_file_directory(bufnr)
    end

    if not root then
        root_cache[bufnr] = nil
        return nil
    end

    root_cache[bufnr] = {
        filename = filename,
        mode = mode,
        root = root,
    }

    return root
end

M.is_root_marker = function(filename)
    local path = marker_key(filename:gsub("\\", "/"))

    -- Git mode always recognizes .git independently of auto mode.
    if vim.fs.basename(path) == ".git" then return true end

    for marker in pairs(root_markers) do
        if path == marker or vim.endswith(path, "/" .. marker) then
            return true
        end
    end

    return false
end

M.invalidate_cache = function(bufnr)
    if bufnr then
        root_cache[bufnr] = nil
    else
        root_cache = {}
    end
end

local mode_descriptions = {
    inherit = "Follow project preference or default mode",
    auto = "Nearest project root",
    git = "Git repository root",
    file = "Current file directory",
    manual = "Disable automatic directory switching",
}

M.setup_editorconfig = function()
    require("editorconfig").properties.nvim_workspace_mode = function(_, value)
        local is_valid_mode = vim.tbl_contains(supported_modes, value)

        if not is_valid_mode then
            error("Invalid workspace mode: " .. value, 0)
        end
    end
end

M.find_project_root = function(bufnr)
    local filename = vim.api.nvim_buf_get_name(bufnr)

    if filename == "" then return end

    filename = vim.fs.normalize(filename, { expand_env = false })

    for path in vim.fs.parents(filename) do
        if path == config_path or project_parents[vim.fs.dirname(path)] then
            if vim.fn.isdirectory(path) == 1 then
                return path
            end
        end

        for _, marker in pairs(root_markers) do
            if vim.uv.fs_stat(vim.fs.joinpath(path, marker)) then
                return path
            end
        end
    end
end

M.find_git_root = function(bufnr)
    return vim.fs.root(bufnr, ".git")
end

M.get_file_directory = function(bufnr)
    local filename = vim.api.nvim_buf_get_name(bufnr)

    if filename == "" then return nil end

    return vim.fs.dirname(filename)
end

M.get_project_mode = function(bufnr)
    local editorconfig = vim.b[bufnr].editorconfig

    if type(editorconfig) ~= "table" then return nil end

    local mode = editorconfig.nvim_workspace_mode

    if vim.tbl_contains(supported_modes, mode) then
        return mode
    end

    return nil
end

M.get_mode = function(bufnr)
    bufnr = bufnr or vim.api.nvim_get_current_buf()

    return vim.w.workspace_mode
        or M.get_project_mode(bufnr)
        or config.workspace.default_mode
end

M.update = function(bufnr)
    if vim.bo[bufnr].buftype ~= "" then
        return nil, "Cannot resolve workspace for special buffers"
    end

    if vim.api.nvim_buf_get_name(bufnr) == "" then
        return nil, "Current buffer has no file name"
    end

    local mode = M.get_mode(bufnr)

    if mode == "manual" then return end

    local root = resolve_root(bufnr, mode)
    if root and vim.fn.isdirectory(root) ~= 1 then
        M.invalidate_cache(bufnr)

        root = resolve_root(bufnr, mode)

        if root and vim.fn.isdirectory(root) ~= 1 then
            M.invalidate_cache(bufnr)
            return nil, "Workspace directory does not exist"
        end
    end

    if not root then
        return nil, mode == "git" and "No Git repository found" or "Cannot resolve workspace root"
    end

    if vim.fn.haslocaldir() == 1
        and vim.fs.normalize(vim.fn.getcwd(), { expand_env = false }) == root
    then
        return root
    end

    vim.cmd.lcd({
        args = { root },
        magic = { file = false },
    })

    return root
end

M.set_mode = function(mode)
    if not vim.tbl_contains(selectable_modes, mode) then
        vim.notify("Invalid workspace mode: " .. tostring(mode), vim.log.levels.WARN, { title = "Workspace" })
        return
    end

    if mode == "inherit" then
        vim.w.workspace_mode = nil
    else
        vim.w.workspace_mode = mode
    end

    local bufnr = vim.api.nvim_get_current_buf()
    local effective_mode = M.get_mode(bufnr)

    if effective_mode == "manual" then
        vim.notify(
            "Workspace mode: manual\nAutomatic directory switching disabled",
            vim.log.levels.INFO,
            { title = "Workspace" }
        )

        return
    end

    local root, err = M.update(bufnr)

    if err then
        vim.notify(
            err .. "\nWorking directory unchanged",
            vim.log.levels.WARN,
            { title = "Workspace" }
        )

        return
    end

    if root then
        vim.notify(
            "Workspace mode: " .. effective_mode .. "\nDirectory: " .. vim.fn.fnamemodify(root, ":~"),
            vim.log.levels.INFO,
            { title = "Workspace" }
        )
    end
end

M.select_mode = function()
    local winid = vim.api.nvim_get_current_win()

    local current_mode = M.get_mode()
    local selected_mode = vim.w.workspace_mode or "inherit"

    local label = selected_mode == "inherit" and ("inherit → " .. current_mode) or selected_mode

    vim.ui.select(
        selectable_modes,
        {
            prompt = "Select workspace mode (current: " .. label .. ")",
            format_item = function(mode)
                local per_mode_label = mode .. " - " .. mode_descriptions[mode]

                if mode == selected_mode then
                    per_mode_label = per_mode_label .. " (selected)"
                end

                return per_mode_label
            end,
        },
        function(choice)
            if not choice then return end
            if not vim.api.nvim_win_is_valid(winid) then return end

            vim.api.nvim_win_call(winid, function()
                M.set_mode(choice)
            end)
        end
    )
end

return M
