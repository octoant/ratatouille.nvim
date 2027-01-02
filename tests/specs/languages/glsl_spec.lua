--- GLSL.

test("brackets", function()
  setup_only()
  levels.glsl([[
      void main() {
    ~          11 1
        float a[2] = float[2](1.0, (x < y) ? 1.0 : 0.0);
    ~          2 2        2 22     3     3            2
      }
    ~ 1
  ]])
end)
