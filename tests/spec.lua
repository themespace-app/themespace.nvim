-- Runs inside Neovim, with the plugin installed as the README says. See tests/run.sh.
local step = vim.env.STEP
local function color(group, half)
  return ("#%06x"):format(vim.api.nvim_get_hl(0, { name = group, link = false })[half] or 0)
end
local function is(a, b, what)
  if a ~= b then
    error(("%s: %s, not %s"):format(what, vim.inspect(a), vim.inspect(b)), 2)
  end
end
local function press(keys)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "x", false)
end
local function list()
  vim.cmd.ThemeSpace()
  is(vim.wait(4000, function()
    return vim.bo.filetype == "themespace"
  end), true, "it opens")
  return vim.api.nvim_buf_get_lines(0, 0, -1, false)
end
--- Whether a row's colors came, from the Neovim nobody sees.
local function drawn(name)
  return vim.wait(6000, function()
    vim.fn.search("^  . " .. vim.pesc(name) .. "$", "w")
    local row = vim.api.nvim_win_get_cursor(0)[1] - 1
    local space = vim.api.nvim_get_namespaces().themespace
    for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(0, space, { row, 0 }, { row, -1 }, { details = true })) do
      for _, part in ipairs(mark[4].virt_text or {}) do
        if part[1] == "██" then
          return true
        end
      end
    end
  end)
end
local function pick(name)
  is(vim.fn.search("^  . " .. vim.pesc(name) .. "$", "w") > 0, true, name .. " is in the list")
  press("<CR>")
end

local said
vim.notify = function(text)
  said = text
end
local function rows()
  return vim.api.nvim_buf_get_lines(0, 0, -1, false)
end
--- What the list says when it's empty.
local function note()
  local space = vim.api.nvim_get_namespaces().themespace
  local mark = vim.api.nvim_buf_get_extmarks(0, space, 0, { 0, -1 }, { details = true })[1]
  return mark and vim.trim(mark[4].virt_text[1][1])
end
local function soon(what, check)
  is(vim.wait(6000, check, 20), true, what)
end
local function title()
  return vim.trim(vim.api.nvim_win_get_config(0).title[1][1])
end
--- Whether a row has its star.
local function starred()
  local space, row = vim.api.nvim_get_namespaces().themespace, vim.api.nvim_win_get_cursor(0)[1] - 1
  for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(0, space, { row, 0 }, { row, -1 }, { details = true })) do
    if vim.startswith((mark[4].virt_text or { { "" } })[1][1], "★") then
      return true
    end
  end
  return false
end
vim.g.themespace_server = vim.env.SITE

local steps = {}
function steps.first()
  is(vim.g.colors_name, "habamax", "installing it changes nothing")
  local lines = list()
  is(#lines > 450, true, "every theme")
  is(lines[1], "    mine", "someone's own theme is first")
  is(vim.tbl_contains(lines, "    Nord"), true, "ours")
  is(vim.tbl_contains(lines, "    My own settings"), false, "nothing to forget yet")
  is(drawn("mine"), true, "its colors")
  is(drawn("desert"), true, "the colors of a built-in one")
  is(vim.g.colors_name, "habamax", "looking changes nothing")
  press("q")
  is(vim.bo.filetype, "", "it closes")
  is(vim.g.colors_name, "habamax", "leaving changes nothing")
  list()
  pick("Nord")
  is(vim.g.colors_name, "themespace", "a pick is on")
  is(color("Normal", "bg"), "#2e3440", "in its colors")
end
function steps.kept()
  is(vim.g.colors_name, "themespace", "a pick stays")
  is(color("Normal", "bg"), "#2e3440", "in its colors")
  vim.o.background = "light"
  is(vim.g.colors_name, "themespace", "light has one too")
  is(color("Normal", "bg") ~= "#2e3440", true, "of its own")
  vim.o.background = "dark"
  is(list()[1], "  ● Nord", "it's marked")
  -- For light only.
  press("m")
  is(vim.fn.search("^  . mine$", "w"), 0, "a theme Neovim had isn't for a mode")
  pick("Gruvbox")
  is(color("Normal", "bg"), "#2e3440", "dark stays")
  list()
  pick("mine")
  is(vim.g.colors_name, "mine", "a theme Neovim had")
end
function steps.own()
  is(vim.g.colors_name, "mine", "that stays too")
  is(color("Normal", "bg"), "#123456", "in its colors")
  is(list()[1], "  ● mine", "it's marked")
  pick("My own settings")
  is(vim.g.colors_name, "habamax", "back to what the settings say")
end
function steps.none()
  is(vim.g.colors_name, "habamax", "and it stays so")
end
function steps.tabs()
  local all = list()
  press("3")
  is(vim.inspect(rows()), vim.inspect({ "    mine" }), "Mine has what was installed")
  press("2")
  is(note(), "Press f on a theme, and it's here next time.", "no favorites yet")
  press("4")
  is(#rows() > 600 and #rows() < #all, true, "Official has ThemeSpace's")
  is(vim.tbl_contains(rows(), "    mine"), false, "and only those")
  pcall(vim.fn.search, "^    Nord$", "w")
  press("f")
  is(starred(), true, "a star")
  press("2")
  is(vim.inspect(rows()), vim.inspect({ "    Nord" }), "it's a favorite")
  press("6")
  is(rows()[1], "    Classics", "the collections")
  press("<CR>")
  is(rows()[1], "    Catppuccin", "one opens to its themes")
  press("/nor<CR>")
  is(vim.inspect(rows()), vim.inspect({ "    Nord" }), "a search is for what's open")
  is(title(), "Search: nor", "and says so")
  press("<Esc>")
  is(rows()[1], "    Catppuccin", "a step back is without the search")
  press("<Esc>")
  is(rows()[1], "    Classics", "then out of the collection")
  press("<Tab>")
  is(#rows(), #all, "after the last tab is the first")
  press("/nothing like it<CR>")
  is(note(), "No theme here is called “nothing like it”. Press 5 to look in Community.", "nothing found")
  press("<Esc><Esc>")
  is(vim.bo.filetype, "", "and then it closes")
  is(list()[1], "    Nord", "favorites are first")
  is(vim.uv.fs_stat(vim.env.HOME .. "/asked"), nil, "none of it asks anybody")
  is(vim.g.colors_name, "habamax", "or changes anything")
end
function steps.online()
  local asked = vim.env.HOME .. "/asked"
  list()
  press("5")
  soon("what people shared", function()
    return rows()[1] == "    Moss by Ada"
  end)
  is(#rows(), 1, "what isn't a theme is left out")
  press("/moss & co<CR>")
  soon("a search", function()
    return rows()[1] == "    Moss by Ada"
  end)
  is(vim.fn.readfile(asked)[2], "/api/plugins/neovim/themes?q=moss+%26+co", "only what was typed")
  press("/<C-u>nord<CR>")
  soon("the plugin's own isn't someone's", function()
    return note() == "Nobody shared a theme called “nord”."
  end)
  press("<Esc>f")
  is(starred(), true, "a favorite from there")
  press("2")
  is(rows()[1], "    Moss by Ada", "is with the others")
  press("i nonsense!<CR>")
  is(said, "ThemeSpace: That isn't a theme's code or link.", "only codes are sent")
  press("ihttps://themespace.app/themes/k7m2-qx9z<CR>")
  is(said, "ThemeSpace: That isn't a theme's code or link.", "a link with no code")
  press("ihttps://themespace.app/themes/kqmx-htzr?x=1, BCDFG<CR>")
  soon("both came", function()
    return title() == "ThemeSpace" and rows()[1] and vim.api.nvim_get_current_line() == "    Nord"
  end)
  press("3")
  is(rows()[1], "    Fern", "what was imported is in Mine")
  press("<CR>")
  is(color("Normal", "bg"), "#0a0b0c", "and goes on")
end
function steps.online_kept()
  is(vim.g.colors_name, "themespace", "it stays")
  is(color("Normal", "bg"), "#0a0b0c", "in its colors")
  local lines = list()
  is(lines[1], "  ● Fern", "it's first")
  is(vim.tbl_contains(lines, "    Moss by Ada"), true, "the favorite stayed")
  press("<CR>")
  is(list()[1], "  ● Fern", "also once it's picked again")
  press("m")
  is(vim.fn.search("Fern", "w"), 0, "not for light, which it doesn't have")
  pick("Nord")
  vim.o.background = "light"
  is(color("Normal", "bg") ~= "#0a0b0c", true, "light is another")
  vim.o.background = "dark"
  is(color("Normal", "bg"), "#0a0b0c", "dark stays")
  list()
  press("3")
  vim.fn.search("Fern", "w")
  press("x")
  is(vim.tbl_contains(rows(), "  ● Fern"), false, "out of Mine")
  press("2")
  vim.fn.search("Moss", "w")
  press("f")
  press("q")
  is(vim.tbl_contains(list(), "    Moss by Ada"), false, "and a theme without its star is forgotten")
end
function steps.forget()
  list()
  pick("My own settings")
  is(vim.g.colors_name, "habamax", "back to what the settings say")
end
function steps.no_internet()
  local lines = list()
  press("5")
  soon("it says so", function()
    return note() == "Couldn't reach ThemeSpace."
  end)
  press("1")
  is(#rows(), #lines, "and its own themes work")
end
-- With a stand-in for the hub's program.
function steps.hub_looks()
  list()
  press("5")
  press("/-moss<CR>")
  soon("the hub asks", function()
    return rows()[1] == "    Moss"
  end)
  press("<CR>")
  is(vim.wait(4000, function()
    return vim.g.colors_name == "themespace-hub-auto"
  end), true, "and puts it on")
end
function steps.hub_keeps()
  list()
  press("2")
  is(rows()[1], "    From the hub", "its favorites")
  press("f")
  soon("the hub takes the star", function()
    return rows()[1] == ""
  end)
  press("iKQMX-HTZR<CR>")
  soon("and imports", function()
    return vim.api.nvim_get_current_line() == "    Fern"
  end)
  is(vim.inspect(vim.fn.readfile(vim.env.HOME .. "/told")), vim.inspect({ "--star -- x", "--import --json -- KQMX-HTZR" }), "it's told")
end
function steps.hub()
  local lines = list()
  is(title(), "ThemeSpace, also for Zed", "whom it changes too")
  is(vim.tbl_contains(lines, "    From the hub"), true, "the hub's themes")
  is(vim.tbl_contains(lines, "    Nord"), false, "and not the plugin's")
  is(vim.tbl_contains(lines, "    mine"), true, "with those Neovim had")
  pick("From the hub")
  is(vim.wait(4000, function()
    return vim.g.colors_name == "themespace-hub-auto"
  end), true, "the hub's file is on")
end
function steps.not_in_hub()
  is(vim.tbl_contains(list(), "    Nord"), true, "it works on its own")
end

vim.schedule(function()
  local ok, why = pcall(steps[step])
  io.stdout:write(ok and ("ok   " .. step .. "\n") or ("FAIL " .. step .. ": " .. why .. "\n"))
  vim.cmd(ok and "qa!" or "cq!")
end)
