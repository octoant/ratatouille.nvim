--- HLSL.

test("brackets", function()
  setup_only()
  levels.hlsl([[
      float4 main(float2 a : TEXCOORD0) : SV_Target {
    ~            1                    1             1
        return float4(a[0], (1), 0, 1);
    ~                2 3 3  3 3      2
      }
    ~ 1
  ]])
end)
