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

--- What someone found online and wears, as the plugin doesn't carry it.
local function kept(pick)
  local light, dark = vim.tbl_get(pick or {}, "light"), vim.tbl_get(pick or {}, "dark")
  local found = {}
  for _, half in pairs({ light = light, dark = dark }) do
    if half.name then
      found[half.id] = {
        id = half.id,
        name = half.name,
        online = true,
        light = half.only ~= "dark" and (light.id == half.id and light or half).colors or nil,
        dark = half.only ~= "light" and (dark.id == half.id and dark or half).colors or nil,
      }
    end
  end
  return vim.tbl_values(found)
end

--- Every theme, those worn now first.
function M.list(pick)
  local all = carried()
  local worn, rest = kept(pick), {}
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
  local only = not theme.light and "dark" or not theme.dark and "light" or nil
  local name = theme.online and theme.name or nil
  local half = {
    light = { id = theme.id, name = name, only = only, colors = theme.light or theme.dark },
    dark = { id = theme.id, name = name, only = only, colors = theme.dark or theme.light },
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

--- The themes in an answer. Anyone can share one, so only what's plainly a theme is kept.
function M.read(text)
  local ok, all = pcall(vim.json.decode, text, { luanil = { object = true, array = true } })
  if not ok or type(all) ~= "table" or type(all.colors) ~= "table" or type(all.themes) ~= "table" then
    return nil
  end
  local function half(digits)
    if type(digits) ~= "string" or #digits ~= #all.colors * 6 or digits:find("%X") then
      return nil
    end
    local found = colors(all.colors, digits)
    -- It may be from a newer ThemeSpace, which has others.
    for _, name in ipairs(carried().colors) do
      if not found[name] then
        return nil
      end
    end
    return found
  end
  local themes, ours = {}, {}
  for _, theme in ipairs(M.list().themes) do
    ours[theme.id] = theme
  end
  for _, theme in ipairs(all.themes) do
    local id, name = type(theme) == "table" and theme.id, type(theme) == "table" and theme.name
    if type(id) == "string" and id:find("^%w[%w-]*$") and #id <= 64 and type(name) == "string" then
      local one = { id = id, name = vim.fn.strcharpart(name:gsub("%c", " "), 0, 60), online = true }
      one.light, one.dark = half(theme.light), half(theme.dark)
      if ours[id] or one.light or one.dark then
        -- One the plugin carries is that one.
        themes[#themes + 1] = ours[id] or one
      end
    end
  end
  return themes
end

--- Looks on ThemeSpace for a name, an author or a code, and gives the themes or what went
--- wrong. It sends only that.
function M.search(words, done)
  local server = vim.g.themespace_server or "https://themespace.app"
  local function failed()
    done(nil, "Couldn't reach ThemeSpace.")
  end
  local ok = pcall(
    vim.system,
    { "curl", "-fsSL", "--max-time", "15", "--max-filesize", "4000000", "--proto", "=https,http", "--get", "--data-urlencode", "q=" .. words, server .. "/api/plugins/neovim/themes" },
    { text = true },
    vim.schedule_wrap(function(out)
      local themes = out.code == 0 and M.read(out.stdout)
      if themes then
        done(themes)
      else
        failed()
      end
    end)
  )
  if not ok then
    done(nil, "Searching online needs curl.")
  end
end

return M
