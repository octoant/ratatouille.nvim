local M = {}

---@param level integer a `vim.log.levels` value
---@param msg string a format string for `string.format`
---@param ... any its arguments
local function notify(level, msg, ...) vim.notify(msg:format(...), level, { title = "ratatouille.nvim" }) end

--- Something ignored or worked around, such as an unknown option.
---@param msg string
---@param ... any
function M.warn(msg, ...) notify(vim.log.levels.WARN, msg, ...) end

--- Something that failed, such as a command called with a wrong argument.
---@param msg string
---@param ... any
function M.error(msg, ...) notify(vim.log.levels.ERROR, msg, ...) end

return M
