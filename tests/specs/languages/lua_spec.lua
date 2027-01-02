--- Lua.

test("brackets", function()
  setup_only()
  levels.lua([[
      f(a[1], { b = (c) })
    ~  1 2 2  2     3 3 21
      f("(", [=[ { ]=]) -- (x)
    ~  1              1
      x = (a < b) and (c > d)
    ~     1     1     1     1
  ]])
end)
