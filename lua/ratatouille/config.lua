--- Options. `M.schema` describes each one once: what it takes, its default and
--- its text. The defaults and the checks below come from it.
local log = require("ratatouille.log")
local validator = require("ratatouille.validator")

local t = validator.types

---@class (exact) ratatouille.Brackets
---@field round boolean
---@field square boolean
---@field curly boolean
---@field angle boolean

---@class (exact) ratatouille.Colors
---@field dark string[]
---@field light string[]

---@class (exact) ratatouille.Config
---@field brackets ratatouille.Brackets
---@field colors ratatouille.Colors

---@class ratatouille.config : ratatouille.Config
local M = {}

---@type table<string, ratatouille.SchemaElement>
M.schema = {
  brackets = {
    description = [[
      Which brackets are colored.
    ]],
    fields = {
      round = { type = t.boolean, default = true, description = [[`()`.]] },
      square = { type = t.boolean, default = true, description = [=[`[]`.]=] },
      curly = { type = t.boolean, default = true, description = [[`{}`.]] },
      angle = { type = t.boolean, default = true, description = [[`<>` of generics and templates.]] },
    },
  },
  colors = {
    description = [[
      The colors of the levels.
    ]],
    fields = {
      dark = {
        type = t.array(t.color, 1),
        default = {
          "#e8ba36",
          "#54a857",
          "#359ff4",
          "#5060bb",
          "#c57bdb",
          "#e06c75",
          "#3fb8af",
        },
        description = [[
          One color for each level when 'background' is dark, repeated for
          deeper levels.
        ]],
      },
      light = {
        type = t.array(t.color, 1),
        default = {
          "#b07d00",
          "#2e7d32",
          "#0b6bcb",
          "#3949ab",
          "#8e24aa",
          "#c62828",
          "#00796b",
        },
        description = [[
          The same when it is light.
        ]],
      },
    },
  },
}

---@type ratatouille.Config
M.defaults = validator.defaults(M.schema)

---@type ratatouille.Config
local options = vim.deepcopy(M.defaults)

--- Replaces the options with the defaults overridden by `opts`: tables merge,
--- lists replace. A wrong value is a warning, and that option keeps its default.
---@param opts? ratatouille.Config|{}
function M.setup(opts)
  local warnings = {}
  options, warnings = validator.validate(opts == nil and {} or opts, M.schema)
  if #warnings > 0 then
    log.warn("ratatouille:\n  %s", table.concat(warnings, "\n  "))
  end
end

-- A function, because `setup()` replaces the table of the options.
return setmetatable(M, {
  __index = function(_, name) return options[name] end,
})
