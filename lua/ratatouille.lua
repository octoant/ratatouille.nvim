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

return M
