<div align="center">

<img src="assets/ratatouille-icon-transparent.png" width="160" alt="">

# ratatouille.nvim

[![CI](https://github.com/octoant/ratatouille.nvim/actions/workflows/ci.yml/badge.svg)](https://github.com/octoant/ratatouille.nvim/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/octoant/ratatouille.nvim)](https://github.com/octoant/ratatouille.nvim/releases)
![Neovim](https://img.shields.io/badge/Neovim-0.12%2B-57A143?logo=neovim&logoColor=white)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

</div>

Colors the nesting of code for Neovim: brackets, tags and keywords by level,
the block around the cursor, and guides along each block in its color.
Like the dish, it is made of layers of different colors.

> Status: early, not released yet.

## Requirements

- Neovim >= 0.12
- A treesitter parser for each language you edit.

## Installation

With the built-in package manager:

```lua
vim.pack.add({ "https://github.com/octoant/ratatouille.nvim" })
require("ratatouille").setup()
```

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{ "octoant/ratatouille.nvim", opts = {} }
```

## Usage

### Commands

| Command                                  |                                          |
|------------------------------------------|------------------------------------------|
| `:Ratatouille [toggle\|enable\|disable]` | the switch; with `!` for the buffer only |

`vim.g.ratatouille = false` and `vim.b.ratatouille = false` are the switch from a config.

### Highlight groups

`RatatouilleN` for level `N`. Define any of them to replace it.

## License

[MIT](LICENSE)
