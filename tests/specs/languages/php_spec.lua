--- PHP.

test("brackets", function()
  setup_only()
  levels.php([[
      <?php
      function f(array $a) { return [$a[0], g("(")]; }
    ~           1        1 1        2  3 3   3   32  1
  ]])
end)
