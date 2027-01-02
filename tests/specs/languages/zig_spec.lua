--- Zig.

test("brackets", function()
  setup_only()
  levels.zig([[
      fn f(a: [2]u8) void {
    ~     1   2 2  1      1
          g(.{ a[0], "(" });
    ~      2 3  4 4      32
      }
    ~ 1
  ]])
end)
