--- What is known about the blocks of a buffer: its parser, the syntax trees
--- (embedded languages included) and the marks of the lines drawn
--- so far. All of it is dropped when the text or a tree changes.
local M = {}

local language = require("ratatouille.language")
local pairs = require("ratatouille.pairs")

---@class ratatouille.Colored a piece of a line to color
---@field col integer
---@field end_col integer
---@field level integer

---@class ratatouille.Buffer
---@field bufnr integer
---@field filetype string
---@field parser vim.treesitter.LanguageTree? nil without a parser
---@field tick integer `changedtick` the rest was computed at
---@field trees ratatouille.Tree[]? embedded languages before the ones they are in
---@field colored table<integer, ratatouille.Colored[]> by row
local Buffer = {}
Buffer.__index = Buffer

---@type table<integer, ratatouille.Buffer>
local buffers = {}

--- Parsers that already report their changes, so `setup()` twice does not
--- register twice.
---@type table<vim.treesitter.LanguageTree, true>
local watched = setmetatable({}, { __mode = "k" })

--- Called with the buffer number after its trees changed; set by the renderer.
---@type fun(bufnr: integer)
M.on_change = function() end

---@param parser vim.treesitter.LanguageTree
---@param bufnr integer
local function watch(parser, bufnr)
  if watched[parser] then
    return
  end
  watched[parser] = true
  parser:register_cbs({
    on_changedtree = function()
      if buffers[bufnr] then
        buffers[bufnr]:clear()
        M.on_change(bufnr)
      end
    end,
  }, true)
end

--- The state of a buffer, made on first use and after its filetype changed.
---@param bufnr integer
---@return ratatouille.Buffer
function M.get(bufnr)
  local buffer = buffers[bufnr]
  local filetype = vim.bo[bufnr].filetype
  if not buffer or buffer.filetype ~= filetype then
    local ok, parser = pcall(vim.treesitter.get_parser, bufnr, nil, { error = false })
    buffer = setmetatable({ bufnr = bufnr, filetype = filetype, parser = ok and parser or nil }, Buffer)
    buffer:clear()
    buffers[bufnr] = buffer
    if buffer.parser then
      watch(buffer.parser, bufnr)
    end
  end
  local tick = vim.api.nvim_buf_get_changedtick(bufnr)
  if buffer.tick ~= tick then
    buffer:clear()
    buffer.tick = tick
  end
  return buffer
end

---@param bufnr? integer default: every buffer
function M.forget(bufnr)
  if bufnr then
    buffers[bufnr] = nil
  else
    buffers = {}
  end
end

function Buffer:clear()
  self.trees, self.colored = nil, {}
end

--- Parses the rows, embedded languages included. Neovim splits a long parse
--- over several ticks; until it is done the lines keep their old trees.
---@param first integer
---@param last integer exclusive
---@param on_done fun() called only when the parse did not finish right away
function Buffer:parse(first, last, on_done)
  local returned = false
  self.parser:parse({ first, last }, function()
    if returned then
      on_done()
    end
  end)
  returned = true
end

---@return ratatouille.Tree[]
function Buffer:get_trees()
  if not self.trees then
    self.trees = {}
    self.parser:for_each_tree(function(tree, ltree)
      local lang = language.get(ltree:lang())
      if lang then
        table.insert(self.trees, 1, pairs.new(tree, lang, ltree ~= self.parser))
      end
    end)
  end
  return self.trees
end

---@param row integer
---@return ratatouille.Colored[]
function Buffer:colored_on(row)
  if self.colored[row] then
    return self.colored[row]
  end
  local list = {}
  for _, tree in ipairs(self:get_trees()) do
    if tree:has_row(row) then
      for _, item in ipairs(tree:marks_on(self.bufnr, row)) do
        table.insert(list, { col = item.col, end_col = item.mark.end_col, level = tree:level(item.mark.pair) })
      end
    end
  end
  self.colored[row] = list
  return list
end

return M
