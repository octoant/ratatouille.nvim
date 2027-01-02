--- The actions of `:Ratatouille`.
local log = require("ratatouille.log")

local M = {}

---@class ratatouille.Action
---@field name string
---@field desc string
---@field run fun(argument: string?, bang: boolean)
---@field bang? boolean `!` limits it to the current buffer

--- The first one is the default.
---@type ratatouille.Action[]
M.actions = {
  {
    name = "toggle",
    bang = true,
    desc = "Turns the plugin on or off.",
    run = function(_, bang) require("ratatouille").toggle(bang) end,
  },
  {
    name = "enable",
    bang = true,
    desc = "Turns the plugin on.",
    run = function(_, bang) require("ratatouille").enable(bang) end,
  },
  {
    name = "disable",
    bang = true,
    desc = "Turns the plugin off.",
    run = function(_, bang) require("ratatouille").disable(bang) end,
  },
}

---@param name string
---@return ratatouille.Action?
local function find(name)
  return vim.iter(M.actions):find(function(action) return action.name == name end)
end

---@return string[]
local function names()
  return vim.tbl_map(function(action) return action.name end, M.actions)
end

---@param msg string
local function fail(msg) log.error("Ratatouille: %s", msg) end

---@param args vim.api.keyset.create_user_command.command_args
function M.run(args)
  local name, argument = args.fargs[1] or M.actions[1].name, args.fargs[2]
  local action = find(name)
  if not action then
    fail("expected one of " .. table.concat(names(), ", "))
  elseif argument then
    fail("unexpected " .. argument)
  else
    action.run(argument, args.bang)
  end
end

---@param lead string
---@return string[]
function M.complete(lead)
  return vim.tbl_filter(function(name) return vim.startswith(name, lead) end, names())
end

return M
