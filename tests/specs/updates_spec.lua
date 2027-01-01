-- The colors follow the text, the filetype and the colorscheme.

test("an edit changes the levels of other lines, and undo brings them back", function()
  setup_only()
  levels.lua([[
      x = {
    ~     1
        f(a)
    ~    2 2
      }
    ~ 1
  ]])
  vim.o.undolevels = vim.o.undolevels -- the edit is a change of its own
  vim.api.nvim_buf_set_lines(0, 0, 1, false, { "x = {{" })
  vim.api.nvim_buf_set_lines(0, 2, 3, false, { "}}" })
  shows([[
      x = {{
    ~     12
        f(a)
    ~    3 3
      }}
    ~ 21
  ]])
  vim.cmd("silent undo")
  shows([[
      x = {
    ~     1
        f(a)
    ~    2 2
      }
    ~ 1
  ]])
end)

test("another filetype", function()
  setup_only()
  open.lua("x = {}")
  vim.bo.filetype = "text"
  shows_nothing()
  vim.bo.filetype = "lua"
  equals(screen(), { "    11" })
end)

test("the user's own color is kept", function()
  vim.api.nvim_set_hl(0, "Ratatouille1", { fg = 0x123456 })
  setup_only()
  equals(hl("Ratatouille1").fg, 0x123456)
end)

test("a colorscheme clears the groups, and they are defined again", function()
  setup_only()
  open.lua("x = {}")
  vim.cmd("colorscheme habamax")
  equals(screen(), { "    11" })
end)
