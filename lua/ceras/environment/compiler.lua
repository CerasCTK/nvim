local platform = require("ceras.environment.platform")

local M = {}

local candidates = platform.is_windows and { "cl.exe", "gcc", "clang" }
    or { "cc", "gcc", "clang" }

M.cc = function()
    local cc = vim.env.CC

    if cc ~= nil then return cc end

    for _, name in ipairs(candidates) do
        if vim.fn.executable(name) == 1 then return name end
    end
end

return M
