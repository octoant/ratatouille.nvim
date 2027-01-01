--- Which parts of a treesitter language are colored.
---
--- Brackets need no query file per language: a grammar lists its anonymous
--- tokens, and the brackets among them are found by their text. Brackets in
--- strings and comments are not tokens, so they are never found.
local M = {}

---@alias ratatouille.Kind "round"|"square"|"curly"|"angle"

---@class (exact) ratatouille.Token
---@field close string
---@field is_open boolean
---@field kind ratatouille.Kind

---@class (exact) ratatouille.Language
---@field tokens table<string, ratatouille.Token>
---@field query vim.treesitter.Query

local BRACKETS = {
  ["("] = { close = ")", kind = "round" },
  ["["] = { close = "]", kind = "square" },
  ["{"] = { close = "}", kind = "curly" },
}

--- Languages injected into comments, strings and inline markup, where a
--- bracket is punctuation of a text and not a block of code.
local TEXT_LANGUAGES = {}

--- Parts of the node types whose `<` and `>` are brackets: Java and
--- TypeScript `type_arguments`, C++ `template_parameter_list`, ...
local ANGLE_PARENTS = { "type_arg", "type_param", "template_arg", "template_param" }

---@type table<string, ratatouille.Language|false>
local cache = {}

---@type table<string, boolean>
local angle_parents = {}

--- Whether `<` and `>` right inside a node of this type are brackets.
---@param node_type string
---@return boolean
function M.has_angles(node_type)
  local known = angle_parents[node_type]
  if known == nil then
    -- stylua: ignore
    known = vim.iter(ANGLE_PARENTS):any(function(part)
      return node_type:find(part, 1, true) ~= nil
    end)
    angle_parents[node_type] = known
  end
  return known
end

--- The token for an anonymous node type, nil when it is not a bracket. An
--- opening bracket may have a prefix: `${`, `#{`, `$(`.
---@param text string
---@return ratatouille.Token?
local function token(text)
  if text == "<" or text == ">" then
    return { close = ">", is_open = text == "<", kind = "angle" }
  end
  local open = text:match("^[^%w%s%(%)%[%]{}<>]*([%(%[{])$")
  if open then
    return { close = BRACKETS[open].close, is_open = true, kind = BRACKETS[open].kind }
  end
  for _, bracket in pairs(BRACKETS) do
    if text == bracket.close then
      return { close = text, is_open = false, kind = bracket.kind }
    end
  end
end

local function quote(text) return '"' .. text:gsub("\\", "\\\\"):gsub('"', '\\"') .. '"' end

---@param language string
---@return ratatouille.Language|false
local function load(language)
  if TEXT_LANGUAGES[language] then
    return false
  end
  local named = vim.treesitter.language.inspect(language).symbols
  local tokens, quoted = {}, {}
  for symbol, is_named in pairs(named) do
    local text = not is_named and symbol:match('^"(.*)"$')
    local found = text and token(text)
    if found then
      tokens[text] = found
      table.insert(quoted, quote(text))
    end
  end
  if #quoted == 0 then
    return false
  end
  return {
    tokens = tokens,
    query = vim.treesitter.query.parse(language, "[" .. table.concat(quoted, " ") .. "] @mark"),
  }
end

--- What is colored in a language, false when nothing is.
---@param language string a language whose parser is loaded
---@return ratatouille.Language|false
function M.get(language)
  if cache[language] == nil then
    cache[language] = load(language)
  end
  return cache[language]
end

return M
