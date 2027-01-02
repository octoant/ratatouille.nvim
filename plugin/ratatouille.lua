-- :Ratatouille {action}, see `ratatouille.commands`.
if vim.g.loaded_ratatouille then
  return
end
vim.g.loaded_ratatouille = true

vim.api.nvim_create_user_command("Ratatouille", function(args) require("ratatouille.commands").run(args) end, {
  nargs = "*",
  bang = true,
  complete = function(...) return require("ratatouille.commands").complete(...) end,
  desc = "ratatouille: switch (! for the current buffer)",
})
