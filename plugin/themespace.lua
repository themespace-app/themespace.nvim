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

--- Shows `all`, and gives `pick` a theme and a mode, or nothing for the person's own. `search`
--- takes words, and gives the themes online or what went wrong.
local function open(all, pick, search)
  local mode, shown, rows = 1, {}, all.themes
  --- Where someone was in the list, while they're in what they found online.
  local back
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "themespace"
  local width = math.min(66, vim.o.columns - 4)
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

  local others = ""
  if #all.others > 0 then
    others = "  Also changes " .. table.concat(all.others, ", ")
  end

  local function frame()
    local name = modes[mode]
    local for_mode = name == "both" and "light and dark" or name
    vim.api.nvim_win_set_config(win, {
      footer = { { (" ⏎ put on · ⇥ for %s · / find · s online · q %s "):format(for_mode, back and "back" or "close"), "FloatFooter" } },
      footer_pos = "center",
    })
  end

  local function current()
    return shown[vim.api.nvim_win_get_cursor(win)[1]]
  end

  --- The window looks like the theme under the cursor.
  local function preview()
    local theme = current()
    local c = theme and half(theme, modes[mode])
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
    for i, one in ipairs(shown) do
      local colors = half(one, modes[mode]) or {}
      for j, name in ipairs(swatches) do
        set(("ThemeSpace%d_%d"):format(i, j), { fg = colors[name], bg = c.background })
      end
    end
    vim.api.nvim_win_set_hl_ns(win, own)
  end

  local function draw()
    shown = vim.tbl_filter(function(theme)
      -- One that Neovim had isn't for a mode.
      if theme.own then
        return modes[mode] == "both"
      end
      return theme.forget or half(theme, modes[mode]) ~= nil
    end, rows)
    local lines = {}
    for i, theme in ipairs(shown) do
      lines[i] = ("  %s %s"):format(theme.on and "●" or " ", (theme.name:gsub("%c", " ")))
    end
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.api.nvim_buf_clear_namespace(buf, space, 0, -1)
    for i, line in ipairs(lines) do
      local theme = shown[i]
      local parts = {}
      if theme.own then
        parts[1] = { theme.built_in and "built in  " or "installed  ", "ThemeSpaceQuiet" }
      end
      if half(theme, modes[mode]) then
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
    if others ~= "" then
      vim.wo[win].winbar = others:gsub("%%", "%%%%")
    end
    frame()
    preview()
  end

  --- Draws again, and stays on the same theme.
  local function again()
    local theme = current()
    draw()
    for i, one in ipairs(shown) do
      if one == theme then
        vim.api.nvim_win_set_cursor(win, { i, 0 })
      end
    end
    preview()
  end

  local function map(key, act)
    vim.keymap.set("n", key, act, { buffer = buf, nowait = true, silent = true })
  end
  local function close()
    pcall(vim.api.nvim_win_close, win, true)
  end
  local function title(text)
    vim.api.nvim_win_set_config(win, { title = " " .. text .. " ", title_pos = "center" })
  end
  local function leave()
    if not back then
      return close()
    end
    local row = back.row
    rows, back = all.themes, nil
    title("ThemeSpace")
    draw()
    vim.api.nvim_win_set_cursor(win, { math.min(row, #shown), 0 })
    preview()
  end
  map("q", leave)
  map("<Esc>", leave)
  map("s", function()
    local words = vim.fn.input({ prompt = "Search online, or type a theme's code: ", cancelreturn = "\27" })
    if words == "\27" then
      return
    end
    words = vim.trim(words)
    title("Looking…")
    search(words, function(found, why)
      if not vim.api.nvim_win_is_valid(win) then
        return
      end
      if not found or #found == 0 then
        title(back and back.title or "ThemeSpace")
        return say(why or "No theme online has that name or code.", not why and vim.log.levels.INFO or nil)
      end
      back = back or { row = vim.api.nvim_win_get_cursor(win)[1] }
      back.title = words == "" and "New online" or "Online: " .. words
      for _, theme in ipairs(found) do
        theme.on = theme.id == all.light or theme.id == all.dark
      end
      rows = found
      title(back.title)
      draw()
      vim.api.nvim_win_set_cursor(win, { 1, 0 })
      preview()
    end)
  end)
  map("<Tab>", function()
    mode = mode % #modes + 1
    again()
  end)
  map("<CR>", function()
    local theme = current()
    close()
    if theme then
      pick(theme, modes[mode])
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
  colors(open(all, function(theme, mode)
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
  end, alone.search))
end

vim.api.nvim_create_user_command("ThemeSpace", function()
  hub({ "--json" }, function(text)
    local all, colors = with_installed(vim.json.decode(text))
    colors(open(all, function(theme, mode)
      if theme.own or theme.forget then
        return own(theme)
      end
      hub({ theme.id, "--mode", mode }, function()
        keep(nil)
        -- The hub only tells Neovim when its theme isn't the one it had.
        wear("themespace-hub-auto")
      end, without_hub)
    end, function(words, found)
      local function failed(why)
        found(nil, why)
      end
      hub({ "--online", "--json", "--", words }, function(answer)
        found(vim.json.decode(answer).themes)
      end, function()
        failed("Neovim isn't in the ThemeSpace hub any more.")
      end, failed)
    end))
  end, without_hub)
end, { desc = "Pick a theme" })

restore()
if vim.v.vim_did_enter == 0 then
  -- Some settings put their own on once everything has loaded.
  vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = vim.schedule_wrap(restore) })
end
