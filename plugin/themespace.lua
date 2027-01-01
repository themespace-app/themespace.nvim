-- ThemeSpace in Neovim. `:ThemeSpace` lists the themes. If the ThemeSpace hub has Neovim,
-- a pick is for every app in its group. If not, it's for Neovim, and nothing else is needed.
-- The hub installs this file alone. `lua/themespace` has what only works without it.
if vim.g.loaded_themespace or vim.fn.has("nvim-0.10") == 0 then
  return
end
vim.g.loaded_themespace = 1

local modes = { "both", "light", "dark" }
local swatches = { "background", "surface", "muted", "accent", "syntaxString", "syntaxKeyword", "syntaxNumber" }
local space = vim.api.nvim_create_namespace("themespace")
local kept_at = vim.fn.stdpath("state") .. "/themespace.json"
local has_alone, alone = pcall(require, "themespace.alone")
--- What Neovim wore before what was picked here.
local theirs
local function remember()
  theirs = { name = vim.g.colors_name, background = vim.o.background }
end
remember()

local function say(text, level)
  vim.notify("ThemeSpace: " .. text, level or vim.log.levels.ERROR)
end

local function read(path)
  local file = io.open(path)
  local text = file and file:read("*a")
  if file then
    file:close()
  end
  return text
end

--- What was picked here: `own`, a theme Neovim had, or `light` and `dark`, two of ours.
local function kept()
  local ok, pick = pcall(vim.json.decode, read(kept_at) or "", { luanil = { object = true } })
  return ok and type(pick) == "table" and pick or nil
end

local function keep(pick)
  if not pick then
    os.remove(kept_at)
    return true
  end
  vim.fn.mkdir(vim.fs.dirname(kept_at), "p")
  local file, why = io.open(kept_at, "w")
  if not file then
    say(why)
    return false
  end
  file:write(vim.json.encode(pick))
  file:close()
  return true
end

local function wear(name)
  local ok, why = pcall(vim.cmd.colorscheme, name)
  if not ok then
    say(tostring(why):gsub("^.-:(E%d+)", "%1"))
  end
  return ok
end

--- Puts on what was picked here, unless the hub gave Neovim a theme since.
local function restore()
  local pick = kept()
  local name = pick and (pick.own or has_alone and pick.dark and "themespace")
  if not name or vim.g.colors_name == name then
    return
  end
  local mine = vim.uv.fs_stat(kept_at)
  local hubs = vim.uv.fs_stat(vim.fn.stdpath("config") .. "/colors/themespace-hub-auto.lua")
  local function newer(a, b)
    return a.sec > b.sec or a.sec == b.sec and a.nsec > b.nsec
  end
  if hubs and mine and newer(hubs.mtime, mine.mtime) then
    return keep(nil)
  end
  remember()
  -- It may be gone, which isn't worth a message each time Neovim starts.
  pcall(vim.cmd.colorscheme, name)
end

--- The hub's program, if it left its name.
local function program()
  local data = vim.env.XDG_DATA_HOME or vim.fs.normalize("~/.local/share")
  return vim.trim(read(data .. "/themespace/program") or "")
end

--- Asks the hub. `without` is for when there's none, or it doesn't have Neovim. `failed` gets
--- what went wrong, or someone is told.
local function hub(args, done, without, failed)
  local path = program()
  local ok = path ~= ""
    and pcall(
      vim.system,
      vim.list_extend({ path, "pick", "--app", "neovim" }, args),
      { text = true },
      vim.schedule_wrap(function(out)
        if out.code == 0 then
          done(out.stdout)
        elseif out.code == 3 then
          without()
        else
          (failed or say)(vim.trim(out.stderr))
        end
      end)
    )
  if not ok then
    without()
  end
end

--- Themes Neovim has already, by name, and whether each came with Neovim. Plugin managers
--- keep some out of its sight until they're used.
local function installed()
  local paths = vim.o.runtimepath
  local lazy = package.loaded["lazy.core.util"]
  if lazy and lazy.get_unloaded_rtp then
    paths = paths .. "," .. table.concat((lazy.get_unloaded_rtp("")), ",")
  end
  paths = paths .. "," .. table.concat(vim.fn.globpath(vim.o.packpath, "pack/*/opt/*", true, true), ",")
  local found = {}
  local built_in = vim.fs.normalize(vim.env.VIMRUNTIME)
  for _, kind in ipairs({ "vim", "lua" }) do
    for _, file in ipairs(vim.fn.globpath(paths, "colors/*." .. kind, true, true)) do
      local name = vim.fn.fnamemodify(file, ":t:r")
      if not vim.startswith(name, "themespace") then
        found[name] = found[name] ~= false and vim.startswith(vim.fs.normalize(file), built_in)
      end
    end
  end
  return found, paths
end

--- Their colors, from a Neovim of its own that nobody sees, so this one never changes.
local function colors_of(names, paths, done)
  local code = [[
    local asked = vim.json.decode(vim.env.THEMESPACE_ASKED)
    vim.o.runtimepath = asked.paths
    for _, name in ipairs(asked.names) do
      vim.cmd("highlight clear")
      vim.o.background = asked.background
      if pcall(vim.cmd.colorscheme, name) then
        local function color(half, ...)
          for _, group in ipairs({ ... }) do
            local look = vim.api.nvim_get_hl(0, { name = group, link = false })
            local value = look[look.reverse and (half == "fg" and "bg" or "fg") or half]
            if value then return ("#%06x"):format(value) end
          end
        end
        io.stdout:write(vim.json.encode({ name = name, colors = {
          background = color("bg", "Normal"), foreground = color("fg", "Normal"),
          surface = color("bg", "StatusLine", "Pmenu"), hover = color("bg", "CursorLine", "Visual"),
          muted = color("fg", "Comment"), accent = color("fg", "Function", "Identifier"),
          syntaxString = color("fg", "String", "Constant"), syntaxKeyword = color("fg", "Keyword", "Statement"),
          syntaxNumber = color("fg", "Number", "Constant"),
        } }) .. "\n")
      end
    end
    vim.cmd("qa!")
  ]]
  local nowhere = vim.fn.tempname()
  local asked = vim.json.encode({ names = names, paths = paths, background = vim.o.background })
  pcall(
    vim.system,
    { vim.v.progpath, "--clean", "--noplugin", "--headless", "-c", "lua " .. code:gsub("\n%s*", " ") },
    {
      text = true,
      timeout = 5000,
      -- Some themes keep files, and these aren't the ones to keep.
      env = { THEMESPACE_ASKED = asked, XDG_CACHE_HOME = nowhere, XDG_STATE_HOME = nowhere, XDG_DATA_HOME = nowhere },
    },
    vim.schedule_wrap(function(out)
      vim.fn.delete(nowhere, "rf")
      local all = {}
      for line in (out.stdout or ""):gmatch("[^\n]+") do
        local ok, one = pcall(vim.json.decode, line)
        if ok and one.colors.background and one.colors.foreground then
          all[one.name] = setmetatable(one.colors, { __index = { hover = one.colors.background } })
        end
      end
      done(all)
    end)
  )
end

--- The half of a theme to show: the one asked for, or the one it has.
local function half(theme, mode)
  local function of(name)
    return theme[name] ~= vim.NIL and theme[name] or nil
  end
  if theme.own then
    return theme.colors
  elseif mode ~= "both" then
    return of(mode)
  end
  return of(vim.o.background) or of("dark") or of("light")
end

local community = "Community"
local tabs = { "All", "Favorites", "Mine", "Official", community, "Collections" }
local empty = {
  Favorites = "Press f on a theme, and it's here next time.",
  Mine = "Themes you import or install are here. Press i to import one.",
  [community] = "Nobody has shared one yet.",
}

--- Shows `all`. `act` has what to do: `pick` with a theme and a mode, `search` with words for
--- Community, `star`, `import` with codes, and `remove` where the list can.
local function open(all, act)
  local mode, tab, words, shown = 1, 1, "", {}
  --- The collection that's open, and what people published by what was searched for.
  local inside, online = nil, {}
  local collections, starred, by_id = all.collections or {}, {}, {}
  for _, id in ipairs(all.favorites or {}) do
    starred[id] = true
  end
  for _, theme in ipairs(all.themes) do
    if theme.id then
      by_id[theme.id] = theme
    end
  end
  -- Favorites are near the top, and stay put while someone stars a few.
  local first, rest = {}, {}
  for _, theme in ipairs(all.themes) do
    table.insert((theme.on or starred[theme.id]) and first or rest, theme)
  end
  all.themes = vim.list_extend(first, rest)

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "themespace"
  local width = math.min(76, vim.o.columns - 4)
  local height = math.max(4, math.min(20, vim.o.lines - 6))
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    border = "rounded",
    title = " ThemeSpace ",
    title_pos = "center",
  })
  vim.wo[win].cursorline = true
  vim.wo[win].winfixbuf = true

  local function current()
    return shown[vim.api.nvim_win_get_cursor(win)[1]]
  end

  --- What's open and what the keys do.
  local function frame()
    local title = #all.others > 0 and "ThemeSpace, also for " .. table.concat(all.others, ", ") or "ThemeSpace"
    if words ~= "" then
      title = "Search: " .. words
    end
    if vim.fn.strdisplaywidth(title) > width - 6 then
      title = vim.fn.strcharpart(title, 0, width - 7) .. "…"
    end
    local name = modes[mode] == "both" and "light+dark" or modes[mode]
    local keys = { "⏎ put on", "⇥ tabs", "m " .. name, "f star", "/ search", "i import", "q close" }
    if tabs[tab] == "Collections" and not inside then
      keys = { "⏎ open", "⇥ tabs", "/ search", "i import", "q close" }
    elseif tabs[tab] == "Mine" and act.remove then
      keys[4] = "x remove"
    end
    vim.api.nvim_win_set_config(win, {
      title = " " .. title .. " ",
      title_pos = "center",
      footer = { { " " .. table.concat(keys, " · ") .. " ", "FloatFooter" } },
      footer_pos = "center",
    })
    local bar = {}
    for i, one in ipairs(tabs) do
      bar[i] = ("%%#%s# %s %%*"):format(i == tab and "ThemeSpaceTab" or "ThemeSpaceQuiet", one)
    end
    -- The one that's open stays in sight in a narrow window.
    table.insert(bar, math.max(1, tab - 1), "%<")
    -- How many there are, so it's plain that there's more below.
    local count = #shown > 0 and ("%%=%%#ThemeSpaceQuiet#%d%%*  "):format(#shown) or ""
    vim.wo[win].winbar = " " .. table.concat(bar) .. count
  end

  --- The window looks like the theme under the cursor.
  local function preview()
    local theme = current()
    local c = theme and not theme.inside and half(theme, modes[mode])
    if not c then
      -- As it was: a list of collections, or nothing found.
      c = all.themes[1] and half(all.themes[1], "both")
    end
    if not c then
      vim.api.nvim_win_set_hl_ns(win, 0)
      return
    end
    local own = vim.api.nvim_create_namespace("themespace.window")
    local function set(name, look)
      vim.api.nvim_set_hl(own, name, look)
    end
    set("NormalFloat", { fg = c.foreground, bg = c.background })
    set("Normal", { fg = c.foreground, bg = c.background })
    set("FloatBorder", { fg = c.accent, bg = c.background })
    set("FloatTitle", { fg = c.accent, bg = c.background, bold = true })
    set("FloatFooter", { fg = c.muted, bg = c.background })
    set("CursorLine", { bg = c.hover })
    set("WinBar", { fg = c.muted, bg = c.background })
    set("WinBarNC", { fg = c.muted, bg = c.background })
    set("ThemeSpaceOn", { fg = c.accent })
    set("ThemeSpaceQuiet", { fg = c.muted })
    set("ThemeSpaceTab", { fg = c.background, bg = c.accent, bold = true })
    for i, one in ipairs(shown) do
      local colors = not one.inside and half(one, modes[mode]) or {}
      for j, name in ipairs(swatches) do
        set(("ThemeSpace%d_%d"):format(i, j), { fg = colors[name], bg = c.background })
      end
    end
    vim.api.nvim_win_set_hl_ns(win, own)
  end

  local function found(name)
    return words == "" or name:lower():find(words:lower(), 1, true) ~= nil
  end

  --- What the tab has, and what to say when that's nothing.
  local function rows()
    local name = tabs[tab]
    if name == "Collections" and not inside then
      local list = {}
      for _, one in ipairs(collections) do
        list[#list + 1] = { inside = one, name = one.name }
      end
      return list, "There are no collections."
    elseif name == community then
      local got = online[words] or {}
      if not got.themes then
        return {}, "Looking…"
      end
      local none = words ~= "" and ("Nobody shared a theme called \u{201c}%s\u{201d}."):format(words) or nil
      return got.themes, got.why or none
    end
    local list = {}
    for _, theme in ipairs(inside and inside.themes or all.themes) do
      theme = inside and by_id[theme] or theme
      local fits = type(theme) == "table" and not (inside and theme.own)
      if fits and name == "Favorites" then
        fits = starred[theme.id]
      elseif fits and name == "Mine" then
        fits = theme.mine or theme.own and not theme.built_in
      elseif fits and name == "Official" then
        fits = theme.official
      end
      if fits and (not theme.forget or name == "All" and words == "") and found(theme.name) then
        list[#list + 1] = theme
      end
    end
    return list, words ~= "" and ("No theme here is called \u{201c}%s\u{201d}. Press 5 to look in Community."):format(words) or nil
  end

  local function draw()
    local list, none = rows()
    shown = vim.tbl_filter(function(theme)
      if theme.forget or theme.inside then
        return true
      elseif theme.own then
        -- One that Neovim had isn't for a mode.
        return modes[mode] == "both"
      end
      return half(theme, modes[mode]) ~= nil
    end, list)
    local lines = {}
    for i, theme in ipairs(shown) do
      lines[i] = ("  %s %s"):format(theme.on and "●" or " ", (theme.name:gsub("%c", " ")))
    end
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.api.nvim_buf_clear_namespace(buf, space, 0, -1)
    if #shown == 0 then
      none = none or #list > 0 and ("None here are for %s."):format(modes[mode]) or empty[tabs[tab]] or ""
      vim.api.nvim_buf_set_extmark(buf, space, 0, 0, { virt_text = { { "    " .. none, "ThemeSpaceQuiet" } }, virt_text_pos = "overlay" })
    end
    for i, line in ipairs(lines) do
      local theme = shown[i]
      local parts = {}
      if theme.inside then
        local count = #theme.inside.themes
        parts[1] = { count .. (count == 1 and " theme" or " themes"), "ThemeSpaceQuiet" }
      elseif theme.own then
        parts[1] = { theme.built_in and "built in  " or "installed  ", "ThemeSpaceQuiet" }
      elseif starred[theme.id] then
        parts[1] = { "★  ", "ThemeSpaceOn" }
      end
      if not theme.inside and half(theme, modes[mode]) then
        for j = 1, #swatches do
          parts[#parts + 1] = { "██", ("ThemeSpace%d_%d"):format(i, j) }
        end
      elseif theme.own then
        parts[#parts + 1] = { (" "):rep(2 * #swatches) }
      end
      parts[#parts + 1] = { " " }
      vim.api.nvim_buf_set_extmark(buf, space, i - 1, 0, { virt_text = parts, virt_text_pos = "right_align", hl_mode = "combine" })
      if line:find("●", 1, true) then
        vim.api.nvim_buf_set_extmark(buf, space, i - 1, 2, { end_col = 5, hl_group = "ThemeSpaceOn" })
      end
    end
    frame()
    preview()
  end

  --- Draws again, and goes to `theme`, or stays on the same one.
  local function again(theme)
    theme = theme or current()
    draw()
    for i, one in ipairs(shown) do
      if one == theme or theme and one.inside and one.inside == theme.inside then
        vim.api.nvim_win_set_cursor(win, { i, 0 })
      end
    end
    preview()
  end
  local function top()
    draw()
    vim.api.nvim_win_set_cursor(win, { 1, 0 })
    preview()
  end

  --- Asks what people published, once for the same words unless that failed.
  local function look()
    if tabs[tab] ~= community or online[words] and not online[words].why then
      return
    end
    local asked, for_words = {}, words
    online[for_words] = asked
    act.search(for_words, function(got, why)
      asked.why, asked.themes = why, {}
      for _, theme in ipairs(got or {}) do
        -- One that's in the list already is that one, and Official has ThemeSpace's own.
        theme = by_id[theme.id] or theme
        by_id[theme.id] = theme
        if not theme.official then
          table.insert(asked.themes, theme)
        end
      end
      if vim.api.nvim_win_is_valid(win) and tabs[tab] == community and words == for_words then
        top()
      end
    end)
  end
  local function go(to)
    tab, inside = to, nil
    look()
    top()
  end

  local function map(key, run)
    vim.keymap.set("n", key, run, { buffer = buf, nowait = true, silent = true })
  end
  local function close()
    pcall(vim.api.nvim_win_close, win, true)
  end
  map("q", close)
  -- A step back: the search, the collection, and then the window.
  local function back()
    if words ~= "" then
      words = ""
      look()
      again()
    elseif inside then
      local was = { inside = inside }
      inside = nil
      again(was)
    else
      close()
    end
  end
  map("<Esc>", back)
  map("<BS>", back)
  map("<Tab>", function()
    go(tab % #tabs + 1)
  end)
  map("<S-Tab>", function()
    go((tab - 2) % #tabs + 1)
  end)
  for i in ipairs(tabs) do
    map(tostring(i), function()
      go(i)
    end)
  end
  map("m", function()
    mode = mode % #modes + 1
    again()
  end)
  map("/", function()
    local was = { words = words, tab = tab }
    -- A search is for themes, not for the names of collections.
    if tabs[tab] == "Collections" and not inside then
      tab = 1
    end
    local typing = tabs[tab] ~= community
      and vim.api.nvim_create_autocmd("CmdlineChanged", {
        pattern = "@",
        callback = function()
          words = vim.trim(vim.fn.getcmdline())
          top()
          vim.cmd.redraw()
        end,
      })
    local said = vim.fn.input({ prompt = "Search: ", default = words, cancelreturn = "\27" })
    if typing then
      vim.api.nvim_del_autocmd(typing)
    end
    if said == "\27" then
      words, tab = was.words, was.tab
      return again()
    end
    words = vim.trim(said)
    look()
    top()
  end)
  map("f", function()
    local theme = current()
    if not theme or not theme.id then
      return theme and theme.own and say("Only ThemeSpace's themes can be favorites.", vim.log.levels.INFO)
    end
    local now = not starred[theme.id]
    act.star(theme, now, function()
      starred[theme.id] = now or nil
      if by_id[theme.id] and not vim.tbl_contains(all.themes, theme) then
        table.insert(all.themes, 1, theme)
      end
      if vim.api.nvim_win_is_valid(win) then
        again()
      end
    end)
  end)
  map("i", function()
    local text = vim.fn.input({ prompt = "Import, a theme's code or link: ", cancelreturn = "\27" })
    if text == "\27" or vim.trim(text) == "" then
      return
    end
    act.import(text, function(got)
      if not vim.api.nvim_win_is_valid(win) then
        return
      end
      local last
      for _, theme in ipairs(got) do
        last = by_id[theme.id] or theme
        last.mine = not last.official or nil
        if not vim.tbl_contains(all.themes, last) then
          by_id[last.id] = last
          table.insert(all.themes, 1, last)
        end
      end
      words, inside, mode = "", nil, 1
      -- What comes with ThemeSpace isn't in Mine.
      tab = last.official and 4 or 3
      again(last)
    end)
  end)
  map("x", function()
    local theme = current()
    if theme and theme.mine and act.remove then
      act.remove(theme, function()
        theme.mine = nil
        again()
      end)
    end
  end)
  map("<CR>", function()
    local theme = current()
    if theme and theme.inside then
      inside = theme.inside
      return top()
    end
    close()
    if theme then
      act.pick(theme, modes[mode])
    end
  end)
  vim.api.nvim_create_autocmd("CursorMoved", { buffer = buf, callback = preview })
  vim.api.nvim_create_autocmd("BufLeave", { buffer = buf, once = true, callback = vim.schedule_wrap(close) })
  draw()
  return function()
    if vim.api.nvim_win_is_valid(win) then
      again()
    end
  end
end

--- Adds what Neovim had: those someone installed first, and the ones it came with last.
local function with_installed(all)
  local pick = kept()
  local found, paths = installed()
  local names = vim.tbl_keys(found)
  table.sort(names)
  local own = pick and pick.own
  local mine, built_in, by_name = {}, {}, {}
  for _, name in ipairs(names) do
    local theme = { own = name, name = name, built_in = found[name], on = name == own }
    by_name[name] = theme
    table.insert(theme.built_in and built_in or mine, theme)
  end
  for _, theme in ipairs(all.themes) do
    theme.on = not own and (theme.id == all.light or theme.id == all.dark)
  end
  local worn, rest = {}, {}
  for _, list in ipairs({ mine, all.themes, built_in }) do
    for _, theme in ipairs(list) do
      table.insert(theme.on and worn or rest, theme)
    end
  end
  local themes = vim.list_extend(worn, rest)
  if pick then
    themes[#themes + 1] = { forget = true, name = "My own settings" }
  end
  all.themes = themes
  return all, function(redraw)
    colors_of(names, paths, function(colors)
      for name, theme in pairs(by_name) do
        theme.colors = colors[name]
      end
      redraw()
    end)
  end
end

local function forget()
  keep(nil)
  vim.o.background = theirs.background
  wear(theirs.name or "default")
end

--- What a pick here does with a theme Neovim had, or none.
local function own(theme)
  if not kept() then
    remember()
  end
  if theme.forget then
    forget()
  elseif wear(theme.own) then
    keep({ own = theme.own })
  end
end

local function without_hub()
  if not has_alone then
    return say("Neovim isn't in the ThemeSpace hub any more.")
  end
  local all, colors = with_installed(alone.list(kept()))
  --- Says what went wrong, or goes on.
  local function saved(why, done)
    if why then
      return say(why)
    end
    done()
  end
  colors(open(all, {
    pick = function(theme, mode)
      if theme.own or theme.forget then
        return own(theme)
      end
      if not kept() then
        remember()
      end
      local pick = alone.with(kept(), theme, mode)
      if keep(pick) then
        vim.o.background = theirs.background
        wear("themespace")
      end
    end,
    search = alone.search,
    star = function(theme, starred, done)
      saved(alone.star(theme, starred), done)
    end,
    remove = function(theme, done)
      saved(alone.own(theme, false), done)
    end,
    import = function(text, done)
      alone.import(text, function(found, why)
        if not found then
          return say(why)
        end
        for _, theme in ipairs(found) do
          if not theme.official then
            local failed = alone.own(theme, true)
            if failed then
              return say(failed)
            end
          end
        end
        done(found)
      end)
    end,
  }))
end

vim.api.nvim_create_user_command("ThemeSpace", function()
  hub({ "--json" }, function(text)
    local all, colors = with_installed(vim.json.decode(text))
    local function gone()
      say("Neovim isn't in the ThemeSpace hub any more.")
    end
    colors(open(all, {
      pick = function(theme, mode)
        if theme.own or theme.forget then
          return own(theme)
        end
        hub({ theme.id, "--mode", mode }, function()
          keep(nil)
          -- The hub only tells Neovim when its theme isn't the one it had.
          wear("themespace-hub-auto")
        end, without_hub)
      end,
      search = function(words, found)
        hub({ "--online", "--json", "--", words }, function(answer)
          found(vim.json.decode(answer).themes)
        end, function()
          found(nil, "Neovim isn't in the ThemeSpace hub any more.")
        end, function(why)
          found(nil, why)
        end)
      end,
      star = function(theme, _, done)
        hub({ "--star", "--", theme.id }, done, gone)
      end,
      import = function(words, done)
        hub({ "--import", "--json", "--", words }, function(answer)
          done(vim.json.decode(answer).themes)
        end, gone)
      end,
    }))
  end, without_hub)
end, { desc = "Pick a theme" })

restore()
if vim.v.vim_did_enter == 0 then
  -- Some settings put their own on once everything has loaded.
  vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = vim.schedule_wrap(restore) })
end
