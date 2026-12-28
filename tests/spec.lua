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
  press("<Tab>")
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
-- With a stand-in for the hub's program.
function steps.hub()
  local lines = list()
  is(vim.wo.winbar, "  Also changes Zed", "whom it changes too")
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
