--- GDScript.

test("brackets", function()
  setup_only()
  levels.gdscript([[
      var a = {"b": [f(1), "("]}
    ~         1     2 3 3     21
  ]])
end)
