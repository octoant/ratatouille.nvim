--- Installs the treesitter parsers that the specs of languages need:
---   nvim --headless --clean -u NONE -l tests/parsers.lua <nvim-treesitter> <install dir>
---
--- A spec is named after its parser: `python_spec.lua` needs `python`.
local TIMEOUT = 5 * 60 * 1000

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local plugin_dir = vim.fn.fnamemodify(_G.arg[1], ":p")
local install_dir = vim.fn.fnamemodify(_G.arg[2], ":p")

---@param spec string path
---@return string
local function language_of(spec) return (vim.fs.basename(spec):gsub("_spec%.lua$", "")) end

---@return string[]
local function needed_languages()
  local specs = vim.fn.globpath(root .. "/tests/specs/languages", "*_spec.lua", false, true)
  return vim.tbl_map(language_of, specs)
end

---@param language string
---@return boolean
local function is_missing(language)
  local parser = vim.fs.joinpath(install_dir, "parser", language .. ".so")
  return vim.uv.fs_stat(parser) == nil
end

--- Installs what is missing, and updates what is older than nvim-treesitter.
---@param languages string[]
local function install(languages)
  vim.opt.rtp:prepend(plugin_dir)
  local treesitter = require("nvim-treesitter")
  treesitter.setup({ install_dir = install_dir })
  treesitter.install(languages, { summary = true }):wait(TIMEOUT)
  treesitter.update(languages, { summary = true }):wait(TIMEOUT)
end

local languages = needed_languages()
install(languages)

local missing = vim.tbl_filter(is_missing, languages)
if #missing > 0 then
  io.stderr:write("\nno parser for: " .. table.concat(missing, ", ") .. "\n")
  os.exit(1)
end
