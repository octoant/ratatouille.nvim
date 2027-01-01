local M = {}

--- A wrong value, and what should be in its place.
---@class (exact) ratatouille.Mismatch
---@field path string where the wrong value is, such as `colors.dark[2]`
---@field expected string what it should be, such as "a boolean"
---@field value any the wrong value

--- Makes a mismatch.
---@param path string where the wrong value is
---@param expected string what it should be
---@param value any the wrong value
---@return ratatouille.Mismatch
local function mismatch_at(path, expected, value) return { path = path, expected = expected, value = value } end

--- The first mismatch in a table; `map()` leaves out what has none.
---@param check fun(key: any, value: any): ratatouille.Mismatch?
---@param ... any what `pairs()` or `ipairs()` returns
---@return ratatouille.Mismatch?
local function first_mismatch(check, ...) return vim.iter(...):map(check):next() end

--- What a value has to be, and the check for it.
---@class (exact) ratatouille.Type
---@field expected string what a warning says the value should be
---@field type string the annotation for the editor, such as `string[]`
---@field check fun(value: any, path: string): ratatouille.Mismatch? nothing when the value is right

--- Makes a type out of the check of a value.
---@param expected string what a warning says the value should be
---@param type string the annotation for the editor
---@param is_right fun(value: any): boolean the check of the value itself
---@return ratatouille.Type
local function new_type(expected, type, is_right)
  return {
    expected = expected,
    type = type,
    check = function(value, path)
      if not is_right(value) then
        return mismatch_at(path, expected, value)
      end
    end,
  }
end

--- Makes a check for what `type()` returns.
---@param name type such as "table"
---@return fun(value: any): boolean
local function is(name)
  return function(value) return type(value) == name end
end

local function is_color(value) return type(value) == "string" and value:find("^#%x%x%x%x%x%x$") ~= nil end

--- The types a field can have: each function makes one.
M.types = {}

--- A boolean: `true` or `false`.
---@type ratatouille.Type
M.types.boolean = new_type("a boolean", "boolean", is("boolean"))

--- Any table, whatever is in it. It replaces the default whole; for a table that
--- merges with its defaults, give the element `fields` instead.
---@type ratatouille.Type
M.types.table = new_type("a table", "table", is("table"))

--- A color as `#rrggbb`.
---@type ratatouille.Type
M.types.color = new_type('a color like "#e8ba36"', "string", is_color)

--- A value of any of the given types.
---@param ... ratatouille.Type the types
---@return ratatouille.Type
function M.types.any_of(...)
  local types = { ... }
  local expected = vim.iter(types):map(function(item) return item.expected end):join(" or ")
  local type = vim.iter(types):map(function(item) return item.type end):join("|")
  local function is_any(value)
    return vim.iter(types):any(function(item) return not item.check(value, "") end)
  end

  return new_type(expected, type, is_any)
end

--- A list where every item is of one type.
---@param item ratatouille.Type the type of every item
---@param min? integer the smallest number of items (default: 0)
---@return ratatouille.Type
function M.types.array(item, min)
  min = min or 0
  local is_union = item.type:find("|", 1, true)
  local expected = min > 0 and ("a list with %d or more items"):format(min) or "a list"
  local type = (is_union and "(%s)[]" or "%s[]"):format(item.type)

  return {
    expected = expected,
    type = type,
    -- stylua: ignore
    check = function(list, path)
      if not vim.islist(list) or #list < min then
        return mismatch_at(path, expected, list)
      end
      local function check_item(i, value)
        return item.check(value, ("%s[%d]"):format(path, i))
      end
      return first_mismatch(check_item, ipairs(list))
    end,
  }
end

--- One entry of a schema: its type, its default and its text in the help.
---@class (exact) ratatouille.SchemaElement
---@field description string the text for the help: paragraphs, lists of `- `, ```lua examples and |links|
---@field type? ratatouille.Type what the value has to be; not needed when there are `fields`
---@field default? any the value when the user gives none
---@field fields? table<string, ratatouille.SchemaElement> the value is a table of these; with a `type` too, it is either

--- A new table with the default of every field.
---@param schema table<string, ratatouille.SchemaElement>
---@return table
function M.defaults(schema)
  local opts = {}
  for name, opt in pairs(schema) do
    if opt.fields and not opt.type then
      opts[name] = M.defaults(opt.fields)
    else
      opts[name] = vim.deepcopy(opt.default)
    end
  end
  return opts
end

--- What a field takes; one with fields of its own takes a table of them too.
---@param element ratatouille.SchemaElement the entry of the schema
---@return ratatouille.Type
local function type_of(element)
  if not element.fields then
    return element.type
  end
  return element.type and M.types.any_of(element.type, M.types.table) or M.types.table
end

--- The text of a warning, with the default that is used instead.
---@param mismatch ratatouille.Mismatch what is wrong
---@param default? any what is used instead; tables are not shown
---@return string
local function describe(mismatch, default)
  -- stylua: ignore
  local value = vim.inspect(mismatch.value, {
    newline = " ",
    indent  = "",
  })
  local text = ("%s: expected %s, got %s"):format(mismatch.path, mismatch.expected, value)
  if default ~= nil and type(default) ~= "table" then
    text = text .. "; using " .. vim.inspect(default)
  end
  return text
end

--- The values out of what the user gives: a table with `fields` merges with the
--- defaults, any other value replaces its default whole. A field with a wrong
--- value keeps its default, and one that does not exist is left out; the warnings
--- tell about both.
---@param given any what the user gives
---@param schema table<string, ratatouille.SchemaElement>
---@param path? string where the table is, when it is inside of another one
---@return table opts
---@return string[] warnings
function M.validate(given, schema, path)
  local opts, warnings = M.defaults(schema), {}
  local not_table = M.types.table.check(given, path or "opts")
  if not_table then
    return opts, { describe(not_table) }
  end

  for name, value in pairs(given) do
    local opt, at = schema[name], (path and path .. "." or "") .. tostring(name)
    local mismatch = opt and type_of(opt).check(value, at)
    if not opt then
      table.insert(warnings, at .. ": there is no such option")
    elseif mismatch then
      table.insert(warnings, describe(mismatch, opt.default))
    elseif opt.fields and type(value) == "table" then
      local nested, more = M.validate(value, opt.fields, at)
      opts[name] = nested
      vim.list_extend(warnings, more)
    else
      opts[name] = vim.deepcopy(value)
    end
  end
  table.sort(warnings)
  return opts, warnings
end

return M
