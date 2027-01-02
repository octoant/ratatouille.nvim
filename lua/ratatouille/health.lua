--- `:checkhealth ratatouille`
local M = {}

function M.check()
  vim.health.start("ratatouille")
  if vim.fn.has("nvim-0.12") == 0 then
    vim.health.error("ratatouille needs Neovim >= 0.12")
    return
  end
  vim.health.ok("Neovim " .. tostring(vim.version()))
  if not package.loaded["ratatouille.render"] then
    vim.health.warn('not started: call require("ratatouille").setup()')
  end
  if vim.g.ratatouille == false then
    vim.health.warn("turned off (vim.g.ratatouille == false)")
  end

  local missing = {}
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    local filetype = vim.bo[bufnr].filetype
    if vim.api.nvim_buf_is_loaded(bufnr) and vim.bo[bufnr].buftype == "" and filetype ~= "" then
      local lang = vim.treesitter.language.get_lang(filetype) or filetype
      if not vim.treesitter.language.add(lang) then
        missing[filetype] = true
      end
    end
  end
  for filetype in vim.spairs(missing) do
    vim.health.warn(("%s: no treesitter parser, its brackets are not colored"):format(filetype))
  end
end

return M
