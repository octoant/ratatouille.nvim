--- JavaScript and JSX.

test("brackets", function()
  setup_only()
  levels.javascript([[
      const a = `(${f(x)})`
    ~              1 2 21
      g({ b: [1, (2)] }, "(") // (
    ~  12    3   4 43 2     1
  ]])
end)
