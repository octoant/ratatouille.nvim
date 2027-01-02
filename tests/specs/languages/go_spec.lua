--- Go.

test("brackets", function()
  setup_only()
  levels.go([[
      package main
      var m = map[string][]int{"a": {1}}
    ~            1      111   1     2 21
      func f[T any](a T) (int, error) { return g(a < b), nil }
    ~       1     11   1 1          1 1         2     2      1
  ]])
end)
