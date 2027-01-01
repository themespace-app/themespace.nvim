<a href="https://themespace.app"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/neovim-dark.svg"><img src="docs/readme/neovim-light.svg" width="100%" alt="ThemeSpace for Neovim: pick themes inside Neovim"></picture></a>

<p>
  <a href="LICENSE"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/license-dark.svg"><img src="docs/readme/license-light.svg" height="22" alt="license: MIT"></picture></a>
  <a href="https://themespace.app/explore"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/themes-dark.svg"><img src="docs/readme/themes-light.svg" height="22" alt="themes: 447"></picture></a>
</p>

Run `:ThemeSpace`, move to a theme, press Enter. It stays the next time Neovim starts.

- **447 themes come with it**, and the ones you already installed are in the same list.
- **More online.** `s` searches [themespace.app](https://themespace.app/explore) for a name, an author
  or a theme's code. What you pick there stays, also without internet.
- **The list looks like the theme under the cursor.** Leaving it changes nothing.
- **Different themes for light and dark**, with Tab. Neovim follows your terminal.
- **"My own settings"**, last in the list, goes back to what you had.

It works offline, and needs nothing else installed but curl for searching online. It contacts ThemeSpace only when you search there,
and sends only what you typed.

## Install it

Neovim 0.10 or newer. With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{ "themespace-app/themespace.nvim", lazy = false }
```

With Neovim's own packages, from 0.12:

```lua
vim.pack.add({ "https://github.com/themespace-app/themespace.nvim" })
```

## With the ThemeSpace hub

If the [hub](https://github.com/themespace-app/hub) has Neovim, a theme picked here is for every app
in Neovim's group, and the list says which. The hub adds `:ThemeSpace` itself, so you don't need to
install this too.

## Working on it

`tests/run.sh` tries it in the real Neovim, in a home of its own. The themes and highlights are written
by [core](https://github.com/themespace-app/core): `scripts/themes.sh` writes them again, from the
commit in `core.txt`. The hub ships `plugin/themespace.lua` as it is here.

[MIT](LICENSE)
