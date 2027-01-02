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

test("a buffer can be on while the others are off", function()
  open_sample()
  plugin.disable()
  plugin.enable(true)
  ok(is_drawn())
end)

test("a buffer can be off while the others are on", function()
  open_sample()
  plugin.toggle(true)
  ok(not is_drawn())
end)

test(":Ratatouille toggles", function()
  open_sample()
  vim.cmd("Ratatouille")
  ok(not is_drawn())
  vim.cmd("Ratatouille")
  ok(is_drawn())
end)
