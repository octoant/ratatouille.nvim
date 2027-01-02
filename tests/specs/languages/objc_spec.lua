--- Objective-C.

test("brackets and messages", function()
  setup_only()
  levels.objc([[
      int main() {
    ~         11 1
        [[A alloc] init:@{ @"(": @[ @1 ] }];
    ~   23       3       3        4    4 32
        f(a[0]);
    ~    2 3 32
      }
    ~ 1
  ]])
end)
