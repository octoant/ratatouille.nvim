--- The pairs of brackets of one syntax tree and how deep they nest.
---
--- Nothing walks the whole tree. The brackets of a pair are children of one
--- node, so the pairs around a place are found by going up from it, and every
--- node on the way is remembered. Drawing a line costs what the line and its
--- ancestors cost, however long the file is.
local config = require("ratatouille.config")
local language = require("ratatouille.language")

local M = {}

---@class ratatouille.Pair
---@field kind ratatouille.Kind
---@field node TSNode the one both brackets are children of
---@field open integer[] row, column where it starts, 0-based
---@field stop integer[] row, column right after it
---@field level? integer see `Tree:level()`
---@field outer? ratatouille.Pair|false see `Tree:outer()`

---@class ratatouille.Mark a part to color
---@field pair ratatouille.Pair
---@field end_col integer

---@class ratatouille.Found the blocks that a node makes
---@field list ratatouille.Pair[] in the order they close: inner before outer
---@field marks table<string, ratatouille.Mark> by position

---@class ratatouille.Tree
---@field root TSNode
---@field ranges Range4[]? the parts of the buffer an embedded tree covers
---@field lang ratatouille.Language
---@field pairs table<string, ratatouille.Found> by node id
---@field around table<string, ratatouille.Pair|false> by node id
local Tree = {}
Tree.__index = Tree

---@param row integer
---@param col integer
---@param other integer[] row, column
local function before(row, col, other) return row < other[1] or (row == other[1] and col < other[2]) end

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
---@param embedded boolean whether the tree covers only parts of the buffer
---@return ratatouille.Tree
function M.new(tree, lang, embedded)
  return setmetatable({
    root = tree:root(),
    ranges = embedded and tree:included_ranges(false) or nil,
    lang = lang,
    pairs = {},
    around = {},
  }, Tree)
end

--- Whether some part of the row belongs to the tree.
---@param row integer
---@return boolean
function Tree:has_row(row)
  if not self.ranges then
    return true
  end
  local first, last = self.ranges[1], self.ranges[#self.ranges]
  return first ~= nil and first[1] <= row and row <= last[3]
end

--- Whether the pair is around the place, its own brackets included.
---@param pair ratatouille.Pair
---@param row integer
---@param col integer
---@return boolean
local function contains(pair, row, col) return not before(row, col, pair.open) and before(row, col, pair.stop) end

--- The innermost of the pairs around the place.
---@param found ratatouille.Found
---@param row integer
---@param col integer
---@return ratatouille.Pair?
local function innermost(found, row, col)
  for _, pair in ipairs(found.list) do
    if contains(pair, row, col) then
      return pair
    end
  end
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
  local open = {} ---@type { close: string, node: TSNode, first: integer }[]
  for _, child in ipairs(children_of(node)) do
    local token = not child:named() and self.lang.tokens[child:type()]
    if
      not token
      or not config.brackets[token.kind]
      or (token.kind == "angle" and not language.has_angles(node_type))
    then
      goto continue
    end
    if token.is_open then
      -- Pairs found from here on, up to its closing bracket, are inside it
      table.insert(open, { close = token.close, node = child, first = #found.list + 1 })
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
      for i = opener.first, #found.list do
        found.list[i].outer = found.list[i].outer or pair
      end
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

--- The innermost block around a node; nil at the top level.
---@param node TSNode
---@return ratatouille.Pair?
function Tree:pair_around(node)
  local passed, result = {}, false
  while true do
    local id = node:id()
    if self.around[id] ~= nil then
      result = self.around[id]
      break
    end
    table.insert(passed, id)
    local parent = node:parent()
    if not parent then
      break
    end
    local row, col = node:start()
    local pair = innermost(self:pairs_in(parent), row, col)
    if pair then
      result = pair
      break
    end
    node = parent
  end
  for _, id in ipairs(passed) do
    self.around[id] = result
  end
  return result or nil
end

--- The block right around another one; nil when it is at the top level.
---@param pair ratatouille.Pair
---@return ratatouille.Pair?
function Tree:outer(pair)
  if pair.outer == nil then
    pair.outer = self:pair_around(pair.node) or false
  end
  return pair.outer or nil
end

--- How deep a block is nested: 1 at the top level.
---@param pair ratatouille.Pair
---@return integer
function Tree:level(pair)
  -- A loop and not a recursion: data files nest thousands deep
  local inner = {}
  local current = pair ---@type ratatouille.Pair?
  while current and not current.level do
    table.insert(inner, current)
    current = self:outer(current)
  end
  local level = current and current.level or 0
  for i = #inner, 1, -1 do
    level = level + 1
    inner[i].level = level
  end
  return pair.level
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
