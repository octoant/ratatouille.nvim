--- Elixir.

test("brackets", function()
  setup_only()
  levels.elixir([[
      f(%{a: [1, {2, 3}]}, "(")
    ~  1 2   3   4    432     1
      "#{g(x)}"
    ~   1 2 21
  ]])
end)
