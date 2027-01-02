--- SQL.

test("brackets", function()
  setup_only()
  levels.sql([[
      SELECT count(*), (a + (b)) FROM t WHERE c IN (1, 2);
    ~             1 1  1    2 21                   1    1
  ]])
end)
