--- C.

test("brackets", function()
  setup_only()
  levels.c([[
      int f(int a[2]) {
    ~      1     2 21 1
        return (a[0] < 1) ? g("(") : 0; // (
    ~          2 3 3    2    2   2
      }
    ~ 1
  ]])
end)
