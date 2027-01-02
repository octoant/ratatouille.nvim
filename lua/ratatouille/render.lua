--- Draws the colored brackets.
---
--- A decoration provider: Neovim asks for each line as it draws it, and the
--- marks last for that redraw only. Lines off the screen cost nothing, and
--- there are no marks to keep in step with the text.
local M = {}

local buffer_of = require("ratatouille.buffer")
local highlights = require("ratatouille.highlights")

local NAMESPACE = vim.api.nvim_create_namespace("ratatouille")
local AUGROUP = "ratatouille.render"

-- Treesitter highlights with 100 and semantic tokens go up to 127;
-- diagnostics start at 150.
local PRIORITY = 130

local SKIPPED_BUFTYPES = { prompt = true, quickfix = true, terminal = true }

--- The buffer of the window being drawn, set by `on_win`.
---@type ratatouille.Buffer
local drawing

---@param bufnr integer 0 for the current buffer
---@return boolean
local function is_enabled(bufnr)
  local on = vim.b[bufnr].ratatouille
  if on == nil then
    on = vim.g.ratatouille
  end
  return on ~= false
end

---@param on boolean
---@param buffer? boolean true: the current buffer only
local function set_enabled(on, buffer)
  if buffer then
    vim.b.ratatouille = on
  else
    vim.g.ratatouille = on
  end
  M.redraw()
end

---@param buffer? boolean true: the current buffer only
function M.enable(buffer) set_enabled(true, buffer) end

---@param buffer? boolean true: the current buffer only
function M.disable(buffer) set_enabled(false, buffer) end

--- In the buffer, flips what is in effect there.
---@param buffer? boolean true: the current buffer only
function M.toggle(buffer)
  local on = vim.g.ratatouille ~= false
  if buffer then
    on = is_enabled(0)
  end
  set_enabled(not on, buffer)
end

--- The state of the buffer, nil when nothing is drawn in it.
---@param bufnr integer
---@return ratatouille.Buffer?
local function drawn_buffer(bufnr)
  local is_drawn = is_enabled(bufnr) and not SKIPPED_BUFTYPES[vim.bo[bufnr].buftype]
  local buffer = is_drawn and buffer_of.get(bufnr)
  return buffer and buffer.parser and buffer or nil
end

--- Draws everything again on the next redraw. Without `flush = false` Neovim
--- would redraw right here, and a parse that reports it is done would start
--- the next one before it ends.
---@param bufnr? integer default: every buffer
function M.redraw(bufnr)
  if not bufnr then
    vim.api.nvim__redraw({ valid = false, flush = false })
  elseif vim.api.nvim_buf_is_valid(bufnr) then
    vim.api.nvim__redraw({ buf = bufnr, valid = false, flush = false })
  end
end

local function on_win(_, _, bufnr, top, bottom)
  local buffer = drawn_buffer(bufnr)
  if not buffer then
    return false
  end
  buffer:parse(top, bottom + 1, function() M.redraw(bufnr) end)
  drawing = buffer
end

local function on_range(_, _, bufnr, first, _, last, last_col)
  for row = first, last_col == 0 and last - 1 or last do
    for _, part in ipairs(drawing:colored_on(row)) do
      vim.api.nvim_buf_set_extmark(bufnr, NAMESPACE, row, part.col, {
        end_col = part.end_col,
        hl_group = highlights.group(part.level),
        strict = false,
        ephemeral = true,
        priority = PRIORITY,
      })
    end
  end
end

--- Starts drawing. Calling it again applies changed options.
function M.setup()
  buffer_of.forget()

  local redraws = {} ---@type table<integer, true>
  buffer_of.on_change = function(bufnr)
    if redraws[bufnr] then
      return
    end
    redraws[bufnr] = true
    vim.schedule(function()
      redraws[bufnr] = nil
      M.redraw(bufnr)
    end)
  end

  local augroup = vim.api.nvim_create_augroup(AUGROUP, { clear = true })
  vim.api.nvim_create_autocmd({ "BufUnload", "FileType" }, {
    group = augroup,
    callback = function(args) buffer_of.forget(args.buf) end,
  })
  vim.api.nvim_set_decoration_provider(NAMESPACE, { on_win = on_win, on_range = on_range })
  M.redraw()
end

return M
