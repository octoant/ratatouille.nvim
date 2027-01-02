--- TOML.

test("brackets", function()
  setup_only()
  levels.toml([[
      [a]
    ~ 1 1
      b = [1, { c = [2] }]
    ~     1   2     3 3 21
  ]])
end)
