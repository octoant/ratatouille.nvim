--- Pug.

test("brackets", function()
  setup_only()
  levels.pug([[
      a(b="(" c="d")
    ~  1           1
  ]])
end)
