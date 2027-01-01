--- Highlight groups: `RatatouilleN` for the brackets of each level `N`.
---
--- A group that the user or the colorscheme defines is left as it is.
local config = require("ratatouille.config")

local M = {}

local AUGROUP = "ratatouille.highlights"

--- What this module set, to tell its own definitions from the user's.
---@type table<string, vim.api.keyset.get_hl_info>
local own = {}
--- The number of colors.
local count = 0

--- The group for a level: the colors repeat.
---@param level integer
---@return string
function M.group(level) return "Ratatouille" .. ((level - 1) % count + 1) end

---@param name string
---@param value vim.api.keyset.highlight
local function define(name, value)
  local current = vim.api.nvim_get_hl(0, { name = name })
  if vim.tbl_isempty(current) or vim.deep_equal(current, own[name]) then
    vim.api.nvim_set_hl(0, name, value)
    own[name] = vim.api.nvim_get_hl(0, { name = name })
  end
end

--- Defines the groups for the current background and options.
function M.define()
  local palette = config.colors[vim.o.background]
  count = #palette
  for level, color in ipairs(palette) do
    define("Ratatouille" .. level, { fg = color })
  end
end

--- Defines the groups now and after every colorscheme, which clears them.
function M.setup()
  M.define()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup(AUGROUP, { clear = true }),
    callback = M.define,
  })
end

return M
