--- The pairs of brackets of one syntax tree.
local M = {}

local config = require("ratatouille.config")
local language = require("ratatouille.language")

---@class ratatouille.Pair
---@field kind ratatouille.Kind
---@field node TSNode the one both brackets are children of
---@field open integer[] row, column where it starts, 0-based
---@field stop integer[] row, column right after it

---@class ratatouille.Mark a part to color
---@field pair ratatouille.Pair
---@field end_col integer

---@class ratatouille.Found the blocks that a node makes
---@field list ratatouille.Pair[]
---@field marks table<string, ratatouille.Mark> by position

---@class ratatouille.Tree
---@field root TSNode
---@field lang ratatouille.Language
---@field pairs table<string, ratatouille.Found> by node id
local Tree = {}
Tree.__index = Tree

--- A node with more children than this has its brackets, if any, among the
--- first and the last `ENDS` of them: a long list, or the statements of a
--- block. Looking at all the children would cost time on every edit of a
--- long data file. A node with a syntax error can have them anywhere.
local MANY_CHILDREN = 200
local ENDS = 10

---@type ratatouille.Found
local NOTHING = { list = {}, marks = {} }

---@param tree TSTree
---@param lang ratatouille.Language
---@return ratatouille.Tree
function M.new(tree, lang)
  return setmetatable({
    root = tree:root(),
    lang = lang,
    pairs = {},
  }, Tree)
end

--- The children of a node that can matter: all, or the ends of a long list.
---@param node TSNode
---@return TSNode[]
local function children_of(node)
  local list, count = {}, node:child_count()
  if count > MANY_CHILDREN and node:type() ~= "ERROR" then
    for i = 0, ENDS - 1 do
      table.insert(list, node:child(i))
    end
    for i = count - ENDS, count - 1 do
      table.insert(list, node:child(i))
    end
  else
    for child in node:iter_children() do
      table.insert(list, child)
    end
  end
  return list
end

---@param found ratatouille.Found
---@param pair ratatouille.Pair
---@param node TSNode
---@param col? integer where to start, default the start of the node
local function add_mark(found, pair, node, col)
  local row, start_col, end_row, end_col = node:range()
  col = col or start_col
  if row == end_row and end_col > col then
    found.marks[row .. ":" .. col] = { pair = pair, end_col = end_col }
  end
end

--- The pairs whose brackets are children of `node`. A bracket without its
--- partner is in no pair, so a half-typed one does not recolor what follows.
---@param node TSNode
---@return ratatouille.Found
function Tree:pairs_in(node)
  local id = node:id()
  local known = self.pairs[id]
  if known then
    return known
  end
  local found = { list = {}, marks = {} }

  local node_type = node:type()
  local open = {} ---@type { close: string, node: TSNode }[]
  for _, child in ipairs(children_of(node)) do
    local token = not child:named() and self.lang.tokens[child:type()]
    if
      not token
      or not config.options.brackets[token.kind]
      or (token.kind == "angle" and not language.has_angles(node_type))
    then
      goto continue
    end
    if token.is_open then
      table.insert(open, { close = token.close, node = child })
      goto continue
    end
    local index = #open
    while index > 0 and open[index].close ~= token.close do
      index = index - 1
    end
    if index > 0 then
      local opener = open[index]
      for i = #open, index, -1 do
        open[i] = nil
      end
      local open_row, _, _, open_end = opener.node:range()
      local close_row, _, _, close_end = child:range()
      local pair = {
        kind = token.kind,
        node = node,
        open = { open_row, open_end - 1 }, -- only the bracket of `${`, not its prefix
        stop = { close_row, close_end },
      }
      table.insert(found.list, pair)
      add_mark(found, pair, opener.node, open_end - 1)
      add_mark(found, pair, child)
    end
    ::continue::
  end

  if #found.list == 0 then
    found = NOTHING
  end
  self.pairs[id] = found
  return found
end

--- What a captured node is a part of.
---@param node TSNode
---@return ratatouille.Mark?, integer? col
function Tree:mark_of(node)
  local row, _, _, end_col = node:range()
  local parent = node:parent()
  local mark = parent and self:pairs_in(parent).marks[row .. ":" .. (end_col - 1)]
  if mark and mark.end_col == end_col then
    return mark, end_col - 1
  end
end

--- The parts of blocks on a line.
---@param bufnr integer
---@param row integer
---@return { col: integer, mark: ratatouille.Mark }[]
function Tree:marks_on(bufnr, row)
  local marks, seen = {}, {}
  for _, node in self.lang.query:iter_captures(self.root, bufnr, row, row + 1) do
    local start_row, start_col, end_row = node:range()
    if start_row == row and end_row == row and not seen[start_col] then
      local mark, col = self:mark_of(node)
      if mark then
        seen[start_col] = true
        table.insert(marks, { col = col, mark = mark })
      end
    end
  end
  return marks
end

return M
