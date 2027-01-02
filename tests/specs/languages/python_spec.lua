--- Python.

test("brackets", function()
  setup_only()
  levels.python([[
      print(f"a ({x[0]})", {1: (2,)})
    ~      1     2 3 32    2   3  321
      a = [b < c] # (
    ~     1     1
  ]])
end)
