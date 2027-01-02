--- Runs the specs, each in a fresh Neovim:
---   nvim --headless --clean -u NONE -l tests/run.lua [pattern]
--- `pattern` picks the spec files whose path contains it ("rust", "core/").
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local pattern = _G.arg[1]
local nvim = vim.v.progpath
local specs = vim.fn.globpath(root .. "/tests", "**/*_spec.lua", false, true)
table.sort(specs)

local totals = { passed = 0, failed = 0, skipped = 0 }

--- Runs a spec.
---@param spec string path
---@return { passed: integer, failed: integer, skipped: integer } counts
---@return string output
local function run(spec)
  local command = { nvim, "--headless", "--clean", "-u", "NONE", "-l", root .. "/tests/harness.lua", spec }
  local result = vim.system(command, { text = true }):wait()
  local output = (result.stdout or "") .. (result.stderr or "")
  local passed, failed, skipped = output:match("RESULT (%d+) (%d+) (%d+)")
  -- stylua: ignore
  -- A spec that did not get to its result failed
  return {
    passed = tonumber(passed) or 0,
    failed = tonumber(failed) or 1,
    skipped = tonumber(skipped) or 0,
  }, output
end

--- Prints a line for a spec, and what went wrong in it.
---@param name string
---@param counts { passed: integer, failed: integer, skipped: integer }
---@param output string
local function report(name, counts, output)
  local line = ("%-4s %-42s %3d passed"):format(counts.failed > 0 and "FAIL" or "ok", name, counts.passed)
  for _, key in ipairs({ "failed", "skipped" }) do
    line = line .. (counts[key] > 0 and (", %d %s"):format(counts[key], key) or "")
  end
  io.stdout:write(line .. "\n")
  for detail in output:gmatch("[^\n]+") do
    if counts.failed > 0 and not (detail:match("^ok ") or detail:match("^skip ") or detail:match("^RESULT ")) then
      io.stdout:write("    " .. detail .. "\n")
    end
  end
end

for _, spec in ipairs(specs) do
  local name = spec:sub(#root + 2)
  if not pattern or name:find(pattern, 1, true) then
    local counts, output = run(spec)
    report(name, counts, output)
    for key, count in pairs(counts) do
      totals[key] = totals[key] + count
    end
  end
end
io.stdout:write(("\n%d passed, %d failed, %d skipped\n"):format(totals.passed, totals.failed, totals.skipped))
os.exit(totals.failed > 0 and 1 or 0)
