--- JSON.

test("brackets", function()
  setup_only()
  levels.json([[
      { "a": [{ "b": [] }], "c": "{" }
    ~ 1      23      44 32           1
  ]])
end)
