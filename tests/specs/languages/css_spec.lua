--- CSS.

test("brackets", function()
  setup_only()
  levels.css([[
      @media (min-width: 1px) {
    ~        1              1 1
        a[href]:not(.b) { width: calc((1px + 2px) * 2); }
    ~    2    2    2  2 2            34         4    3  2
      }
    ~ 1
  ]])
end)
