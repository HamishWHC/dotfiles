local M = {}
M.command = "@browserCommand@"
M.choices = {
@choices@}

function M.current()
  local root = noctalia.getenv("XDG_STATE_HOME")
  if root == nil or root == "" then
    root = noctalia.getenv("HOME") .. "/.local/state"
  end
  local raw = noctalia.readFile(root .. "/default-browser/choice")
  local id = raw and string.match(raw, "^%s*(%S+)") or M.choices[1].id
  for _, choice in ipairs(M.choices) do
    if choice.id == id then return choice end
  end
  return M.choices[1]
end

return M
