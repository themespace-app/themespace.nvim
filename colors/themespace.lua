-- The theme picked with `:ThemeSpace`, or ThemeSpace's own before anyone picked.
local file = io.open(vim.fn.stdpath("state") .. "/themespace.json")
local ok, pick = pcall(vim.json.decode, file and file:read("*a") or "")
if file then
  file:close()
end
require("themespace.alone").wear(ok and pick or nil)
