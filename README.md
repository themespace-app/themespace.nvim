<a href="https://themespace.app"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/neovim-dark.svg"><img src="docs/readme/neovim-light.svg" width="100%" alt="ThemeSpace for Neovim: pick themes inside Neovim"></picture></a>

<p>
  <a href="LICENSE"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/license-dark.svg"><img src="docs/readme/license-light.svg" height="22" alt="license: MIT"></picture></a>
  <a href="https://themespace.app/explore"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/themes-dark.svg"><img src="docs/readme/themes-light.svg" height="22" alt="themes: 661"></picture></a>
</p>

Run `:ThemeSpace`, move to a theme, press Enter. It stays the next time Neovim starts.

- **661 themes come with it**, and the ones you already installed are in the same list.
- **Tabs** for your favorites, your own, ThemeSpace's, what people share, and collections.
- **More online.** Community has what people publish on [themespace.app](https://themespace.app/explore).
  `i` imports a theme by its code or link. What you pick or star there stays, also without internet.
- **The list looks like the theme under the cursor.** Leaving it changes nothing.
- **Different themes for light and dark**, with `m`. Neovim follows your terminal.
- **"My own settings"**, last in the list, goes back to what you had.

It works offline. Only Community and importing contact ThemeSpace. They send what you typed, and need curl.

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
