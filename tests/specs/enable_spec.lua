--- Turning the plugin on and off.
local plugin = require("ratatouille")

local function open_sample()
  setup_only()
  open.lua("x = (1)")
end

local function is_drawn() return screen()[1] == "    1 1" end

test("disable() and enable()", function()
  open_sample()
  plugin.disable()
  ok(not is_drawn())
  plugin.enable()
  ok(is_drawn())
end)
