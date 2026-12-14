-- Appends every vim.notify (plugins, LSP, deprecation warnings...) to
-- ~/.local/state/nvim/notify.log so notifications can be read after the popup
-- is gone: `tail ~/.local/state/nvim/notify.log`.
-- nvim-notify and noice both replace vim.notify, so wrap() is called again
-- after each of them (custom/plugins.lua + VeryLazy below); it's idempotent.
local M = {}

M.path = vim.fn.stdpath "state" .. "/notify.log"

local level_names = {}
for name, num in pairs(vim.log.levels) do
  level_names[num] = name
end

local current_wrapper

local function write(msg, level, opts)
  local f = io.open(M.path, "a")
  if not f then
    return
  end
  local title = type(opts) == "table" and opts.title and (" [" .. opts.title .. "]") or ""
  local lvl = level_names[level or vim.log.levels.INFO] or tostring(level)
  f:write(string.format("%s %s%s %s\n", os.date "%Y-%m-%d %H:%M:%S", lvl, title, tostring(msg)))
  f:close()
end

function M.wrap()
  if vim.notify == current_wrapper then
    return
  end
  local inner = vim.notify
  current_wrapper = function(msg, level, opts)
    -- noice re-calls itself via vim.schedule in fast events: log only once
    if not vim.in_fast_event() then
      pcall(write, msg, level, opts)
    end
    return inner(msg, level, opts)
  end
  -- noice's health checker errors when vim.notify is not exactly its own
  -- function, so when noice owns vim.notify, swap its function in place too.
  local noice = package.loaded["noice.source.notify"]
  if noice and inner == noice.notify then
    noice.notify = current_wrapper
  end
  vim.notify = current_wrapper
end

function M.setup()
  M.wrap()
  vim.api.nvim_create_autocmd("User", {
    pattern = "VeryLazy",
    once = true,
    callback = function()
      vim.schedule(M.wrap)
      vim.defer_fn(M.wrap, 1000)
    end,
  })
end

return M
