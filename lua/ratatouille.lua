--- The public entry point: the functions a user calls from their config. The
--- work is done by the modules it delegates to.
---
--- ```lua
--- require("ratatouille").setup()
--- ```
local M = {}

--- Stores the options, defines the highlight groups and starts drawing.
--- Safe to call again: each call replaces the options as a whole.
---@param opts? ratatouille.Config|{} see `ratatouille.config`
function M.setup(opts)
  require("ratatouille.config").setup(opts)
  require("ratatouille.highlights").setup()
  require("ratatouille.render").setup()
end

--- Turns the plugin on, everywhere or in the current buffer.
---@param buffer? boolean true: the current buffer only
function M.enable(buffer) require("ratatouille.render").enable(buffer) end

--- Turns the plugin off, everywhere or in the current buffer.
---@param buffer? boolean true: the current buffer only
function M.disable(buffer) require("ratatouille.render").disable(buffer) end

--- Toggles the plugin, everywhere or in the current buffer.
---@param buffer? boolean true: the current buffer only
function M.toggle(buffer) require("ratatouille.render").toggle(buffer) end

return M
