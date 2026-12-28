#!/bin/sh
# Tries the plugin in the real Neovim, in a home of its own: tests/run.sh [nvim]
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
nvim=${1:-nvim}
home=$(mktemp -d)
trap 'rm -rf "$home"' EXIT
export HOME="$home" XDG_CONFIG_HOME="$home/.config" XDG_DATA_HOME="$home/.local/share" XDG_STATE_HOME="$home/.local/state" XDG_CACHE_HOME="$home/.cache"
plugins="$XDG_DATA_HOME/nvim/site/pack/themes/start"
mkdir -p "$plugins" "$XDG_CONFIG_HOME/nvim/colors" "$XDG_DATA_HOME/themespace"
cp -r "$here" "$plugins/themespace.nvim"
echo 'vim.cmd.colorscheme("habamax")' >"$XDG_CONFIG_HOME/nvim/init.lua"
printf 'highlight clear\nlet g:colors_name = "mine"\nhighlight Normal guifg=#abcdef guibg=#123456\n' >"$XDG_CONFIG_HOME/nvim/colors/mine.vim"
step() {
  STEP=$1 "$nvim" --headless -c "luafile $here/tests/spec.lua"
}
step first
step kept
step own
step none
# The hub, as the plugin sees it.
hub="$home/hub"
cat >"$hub" <<'END'
#!/bin/sh
[ "$3" = neovim ] || exit 1
[ "$4" = --json ] && echo '{"others":["Zed"],"light":null,"dark":null,"themes":[{"id":"x","name":"From the hub","light":null,"dark":{"background":"#010203","foreground":"#ffffff","surface":"#111111","hover":"#222222","muted":"#888888","accent":"#ff00ff","syntaxString":"#00ff00","syntaxKeyword":"#0000ff","syntaxNumber":"#ff0000"}}]}'
[ "$4" = x ] && printf 'highlight clear\nlet g:colors_name = "themespace-hub-auto"\n' >"$XDG_CONFIG_HOME/nvim/colors/themespace-hub-auto.vim"
exit 0
END
chmod +x "$hub"
echo "$hub" >"$XDG_DATA_HOME/themespace/program"
step hub
printf '#!/bin/sh\nexit 3\n' >"$hub"
step not_in_hub
rm "$hub"
step not_in_hub
