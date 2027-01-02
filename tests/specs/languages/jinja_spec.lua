--- Jinja.

test("brackets", function()
  setup_only()
  levels.jinja([[
      {{ f(a[1]) }}
    ~     1 2 21
  ]])
end)
