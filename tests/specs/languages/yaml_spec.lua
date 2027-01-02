--- YAML.

test("brackets", function()
  setup_only()
  levels.yaml([[
      a: [1, {b: [2]}]
    ~    1   2   3 321
      c: "("
  ]])
end)
