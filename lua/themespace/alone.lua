-- What the plugin does without the ThemeSpace hub: the themes it carries, and wearing one.
local M = {}

local function carried()
  local here = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2))
  local file = assert(io.open(here .. "/themes.json"))
  local all = vim.json.decode(file:read("*a"))
  file:close()
  return all
end

--- Its colors by name, from the text that has them all.
local function colors(names, text)
  local found = {}
  for i, name in ipairs(names) do
    found[name] = "#" .. text:sub(i * 6 - 5, i * 6)
  end
  return found
end

--- Every theme, those worn now first.
function M.list(pick)
  local all = carried()
  local worn, rest = {}, {}
  local light, dark = vim.tbl_get(pick or {}, "light", "id"), vim.tbl_get(pick or {}, "dark", "id")
  for _, theme in ipairs(all.themes) do
    for _, mode in ipairs({ "light", "dark" }) do
      theme[mode] = theme[mode] and colors(all.colors, theme[mode])
    end
    table.insert((theme.id == light or theme.id == dark) and worn or rest, theme)
  end
  return { others = {}, light = light, dark = dark, themes = vim.list_extend(worn, rest) }
end

--- The pick with a theme put on, for both modes, or the one it has or someone chose. Its
--- colors are kept too, so starting reads no more than that.
function M.with(pick, theme, mode)
  if mode == "both" then
    mode = not theme.light and "dark" or not theme.dark and "light" or mode
  end
  local half = {
    light = { id = theme.id, colors = theme.light or theme.dark },
    dark = { id = theme.id, colors = theme.dark or theme.light },
  }
  local old = pick and not pick.own and pick or {}
  return {
    light = mode ~= "dark" and half.light or old.light or half.light,
    dark = mode ~= "light" and half.dark or old.dark or half.dark,
  }
end

--- What `:colorscheme themespace` does, also when Neovim turns light or dark.
function M.wear(pick)
  local half = pick and pick[vim.o.background]
  if not half then
    local all = M.list()
    half = { colors = all.themes[1][vim.o.background] }
  end
  require("themespace.highlights")(half.colors)
  vim.g.colors_name = "themespace"
end

return M
