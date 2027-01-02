--- Runs one spec file in a fresh Neovim: `nvim --headless --clean -u NONE -l tests/harness.lua <spec>`.

-- The globals below are the API of the specs
---@diagnostic disable: lowercase-global

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
vim.opt.rtp:append(vim.env.PARSERS or (root .. "/deps/parsers"))
vim.cmd("runtime plugin/ratatouille.lua")
vim.cmd("silent! NoMatchParen") -- it paints over the bracket under the cursor
vim.o.termguicolors = true
vim.o.columns = 80
vim.o.lines = 40
vim.o.swapfile = false

--- A warning that the test does not wait for fails it.
---@diagnostic disable-next-line: duplicate-set-field
function vim.notify(message, level)
  if (level or 0) >= vim.log.levels.WARN then
    error(message, 0)
  end
end

--- How many columns of the window are compared.
local COLUMNS = 60

--- Thrown to skip the test.
local SKIP = {}

local counts = { passed = 0, failed = 0, skipped = 0 }

local function report(status, name, detail)
  io.stdout:write(("%s %s%s\n"):format(status, name, detail and ("  " .. detail) or ""))
end

--- Runs what is scheduled, and draws.
function draw()
  for _ = 1, 3 do
    vim.cmd("redraw")
    local ran = false
    vim.schedule(function() ran = true end)
    vim.wait(1000, function() return ran end)
  end
  vim.cmd("redraw")
end

--- Draws everything from scratch. Defining highlight groups renumbers the
--- colors in Neovim, and cells drawn before that keep the old numbers. Not
--- part of `screen()`: that a change redraws what it must is tested too.
function settle()
  draw()
  vim.cmd("redraw!")
  vim.api.nvim__inspect_cell(1, 0, 0) -- the first look is what renumbers them
  vim.cmd("redraw!")
end

--- A table that calls `fn` with the key that is read: `fn.lua(text)`.
---@param fn fun(key: string, ...)
---@param default? string the key when the table itself is called
---@return table
local function by_key(fn, default)
  return setmetatable({}, {
    __index = function(_, key)
      return function(...) return fn(key, ...) end
    end,
    __call = function(_, ...) return fn(assert(default, "a key is needed"), ...) end,
  })
end

function setup(opts)
  require("ratatouille").setup(opts)
  settle()
end

function setup_only(opts) setup(vim.tbl_deep_extend("force", {}, opts or {})) end

function has_parser(lang)
  local ok, added = pcall(vim.treesitter.language.add, lang)
  return ok and added == true
end

local function need_parser(filetype)
  local lang = vim.treesitter.language.get_lang(filetype) or filetype
  if not has_parser(lang) then
    error(SKIP)
  end
end

--- Runs a test. It starts with one window, and with the plugin turned on.
---@param name string
---@param fn fun()
function test(name, fn)
  vim.cmd("silent! only!")
  vim.g.ratatouille, vim.b.ratatouille = nil, nil
  ---@type string? the line of the spec where it failed
  local place
  local passed, err = xpcall(fn, function(err)
    place = debug.traceback():match("tests/specs/[^:]+:%d+")
    return err
  end)
  if passed then
    counts.passed = counts.passed + 1
    report("ok  ", name)
  elseif err == SKIP then
    counts.skipped = counts.skipped + 1
    report("skip", name, "no parser")
  else
    counts.failed = counts.failed + 1
    report("FAIL", name, ("(%s)\n%s"):format(place or "?", err))
  end
end

-- =============================================================================
-- Expectations
-- =============================================================================

function ok(value, got)
  if not value then
    error(got == nil and "not true" or "not true, got " .. vim.inspect(got), 0)
  end
end

function equals(got, expected)
  if not vim.deep_equal(got, expected) then
    error(("expected %s\ngot %s"):format(vim.inspect(expected), vim.inspect(got)), 0)
  end
end

--- A block of text without the indentation its lines share.
---@param text string
---@return string[]
function lines_of(text) return vim.split(vim.text.indent(0, (text:gsub("\n%s*$", ""))), "\n", { plain = true }) end

function move(row, col)
  vim.api.nvim_win_set_cursor(0, { row, col })
  vim.api.nvim_exec_autocmds("CursorMoved", {})
end

open = by_key(function(filetype, text)
  vim.cmd("enew!")
  local lines, cursor = lines_of(text), { 1, 0 }
  for i, line in ipairs(lines) do
    local at = line:find("‸", 1, true)
    if at then
      cursor = { i, at - 1 }
      lines[i] = line:gsub("‸", "")
    end
  end
  vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
  vim.bo.filetype = filetype
  move(cursor[1], cursor[2])
  settle()
end)

function hl(name) return vim.api.nvim_get_hl(0, { name = name }) end

local function matches(text, attrs, group, hl)
  -- A bright guide has the color of the brackets
  if group:find("Guide") and text ~= "│" then
    return false
  end
  return (hl.fg == nil or attrs.foreground == hl.fg)
    and (hl.bg == nil or attrs.background == hl.bg)
    and (not hl.bold or attrs.bold or false) -- bold may come from the syntax
end

--- The groups `Ratatouille{name}N` by the character that stands for them.
---@param name string
---@return { char: string, name: string, hl: vim.api.keyset.get_hl_info }[]
local function groups_of(name)
  local groups = {}
  for level = 1, #require("ratatouille.config").colors.dark do
    groups[level] = {
      char = tostring(level),
      name = name,
      hl = hl("Ratatouille" .. name .. level),
    }
  end
  return groups
end

function screen(name)
  local groups = groups_of(name or "") -- before drawing: a lookup can renumber the colors, see settle()
  draw()
  local lines = {}
  for row = 1, vim.api.nvim_buf_line_count(0) do
    local line = ""
    for col = 0, COLUMNS - 1 do
      local text, attrs = unpack(vim.api.nvim__inspect_cell(1, row - 1, col))
      local char = " "
      for _, group in ipairs(groups) do
        if matches(text, attrs or {}, group.name, group.hl) then
          char = group.char
        end
      end
      line = line .. char
    end
    lines[row] = line:gsub("%s+$", "")
  end
  return lines
end

--- Splits a text with `~` lines into the code and what is drawn over it.
---@param text string
---@return string[] code
---@return string[] drawn
local function split(text)
  local code, drawn = {}, {}
  for _, line in ipairs(lines_of(text)) do
    if line:sub(1, 1) ~= "~" then
      table.insert(code, line:sub(3))
      drawn[#code] = ""
    else
      local start, last = line:sub(3):match("^(.*(.))…$")
      drawn[#code] = start and start .. last:rep(COLUMNS - #start) or line:sub(3)
    end
  end
  return code, drawn
end

--- The opposite of `split()`, to show what went wrong.
---@param code string[]
---@param drawn string[]
---@return string
local function join(code, drawn)
  local lines = {}
  for i, line in ipairs(code) do
    table.insert(lines, "    " .. line)
    if drawn[i] ~= "" then
      table.insert(lines, "  ~ " .. drawn[i])
    end
  end
  return table.concat(lines, "\n")
end

local function expect_screen(name, text)
  local code, drawn = split(text)
  local buffer, got = vim.api.nvim_buf_get_lines(0, 0, -1, false), screen(name)
  if not vim.deep_equal(buffer, code) then
    error("the text in the window is another one:\n" .. table.concat(buffer, "\n"), 0)
  elseif not vim.deep_equal(got, drawn) then
    error(("expected\n%s\ngot\n%s"):format(join(code, drawn), join(code, got)), 0)
  end
end

shows = by_key(expect_screen, "")

shows_nothing = by_key(function(name)
  local got = screen(name)
  if table.concat(got) ~= "" then
    error("expected no colors, got\n" .. join(vim.api.nvim_buf_get_lines(0, 0, -1, false), got), 0)
  end
end, "")

levels = by_key(function(filetype, text)
  need_parser(filetype)
  open[filetype](table.concat(split(text), "\n"))
  expect_screen("", text)
end)

local spec = assert(_G.arg[1], "usage: harness.lua <spec>")
local loaded, err = xpcall(dofile, debug.traceback, spec)
if not loaded then
  counts.failed = counts.failed + 1
  report("FAIL", spec, err)
end
if vim.v.errmsg ~= "" then
  counts.failed = counts.failed + 1
  report("FAIL", "error message", vim.v.errmsg)
end
io.stdout:write(("RESULT %d %d %d\n"):format(counts.passed, counts.failed, counts.skipped))
vim.cmd(counts.failed > 0 and "cquit 1" or "qall!")
