--- Ruby.

test("brackets", function()
  setup_only()
  levels.ruby([[
      a = { b: [1, "#{f(2)}"] }
    ~     1    2     3 4 43 2 1
      c.each { |x| puts(x) }
    ~        1         2 2 1
      %w[a b]
  ]])
end)
