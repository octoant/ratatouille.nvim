--- Vim script.

test("brackets", function()
  setup_only()
  levels.vim([[
      let a = {'b': [1, f(2)]}
    ~         1     2    3 321
      call g((3), '(')
    ~       12 2     1
  ]])
end)
