--- Bash.

test("brackets", function()
  setup_only()
  levels.bash([[
      f() { echo "$(ls ${a[1]})"; }
    ~  11 1        2    3 4 432   1
      b=(1 2)
    ~   1   1
      # (comment) "(string)"
  ]])
end)
