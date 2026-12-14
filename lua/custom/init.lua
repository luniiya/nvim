local theme_cycle = require "custom.theme_cycle"

-- The compiled base46 cache only regenerates on plugin install/update or a
-- manual toggle, so a plain startup can render yesterday's compiled colors
-- against today's randomly-picked theme (washed-out/unreadable mismatch).
-- Force a recompile + colorscheme apply for today's picked theme once
-- plugins are up, every single startup, so it never goes stale again.
vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    local info = theme_cycle.ensure()
    theme_cycle.apply(info.primary)
    pcall(function()
      require("custom.configs.blink_highlights").apply()
    end)
  end,
})

if vim.g.neovide then
  vim.o.guifont = "JetBrainsMono Nerd Font:h13"
  vim.g.neovide_padding_top = 8
  vim.g.neovide_padding_bottom = 8
  vim.g.neovide_padding_left = 10
  vim.g.neovide_padding_right = 10
end

if vim.lsp and vim.lsp.get_clients and vim.lsp.get_active_clients then
  local original = vim.lsp.get_active_clients
  vim.lsp.get_active_clients = function(opts)
    return vim.lsp.get_clients(opts) or original(opts)
  end
end

vim.api.nvim_create_user_command("ThemeShuffle", function(opts)
  local info = theme_cycle.shuffle()
  if opts.bang then
    theme_cycle.apply(info.primary)
  end
  local message = string.format(
    "%s (%s) secondary %s",
    info.primary,
    info.phase,
    info.secondary or info.primary
  )
  local note = opts.bang and "Applied immediately" or "Will load next start"
  vim.notify(
    note .. ": " .. message,
    vim.log.levels.INFO,
    { title = "Theme Shuffle", timeout = 3000 }
  )
end, { bang = true })

-- <C-b> in markdown: turn line into a checkbox, or cycle an existing one.
--   "foo"        -> "- [ ] foo"
--   "- foo"      -> "- [ ] foo"
--   "- [ ] foo"  -> "- [/] foo"        (in progress: bin/todo-timer.py starts a timer)
--   "- [/] foo"  -> "- [x] foo (47m)"  (done: time spent, read from the timer's state)
--   "- [x] foo"  -> "- [ ] foo"
local TODO_TIMER_STATE = vim.fn.expand "~/.local/state/todo-timer/state.json"

-- strip the "(47m)" / "(1h 30m)" / "(2h)" suffix; must match task_name() in bin/todo-timer.py
local function strip_duration(text)
  for _, pat in ipairs { "%s*%(%d+h %d+m%)%s*$", "%s*%(%d+h%)%s*$", "%s*%(%d+m%)%s*$" } do
    local s = text:gsub(pat, "")
    if s ~= text then return s end
  end
  return text
end

local function task_name(text)
  return vim.trim(strip_duration(text))
end

-- "(47m)" for a task todo-timer.py is timing in this buffer's file, or nil
local function timer_suffix(name)
  local ok, lines = pcall(vim.fn.readfile, TODO_TIMER_STATE)
  if not ok then return nil end
  local ok2, state = pcall(vim.json.decode, table.concat(lines, "\n"))
  if not ok2 or type(state) ~= "table" then return nil end
  local file = vim.fn.resolve(vim.api.nvim_buf_get_name(0))
  local t = state[file .. "::" .. name]
  if not t then return nil end
  local minutes = math.max(1, math.floor((os.time() - t.start) / 60 + 0.5))
  local h, m = math.floor(minutes / 60), minutes % 60
  if h == 0 then return "(" .. m .. "m)" end
  if m == 0 then return "(" .. h .. "h)" end
  return "(" .. h .. "h " .. m .. "m)"
end

local function md_toggle_checkbox(line)
  local indent, bullet, state, rest = line:match "^(%s*)([-*+]%s+)%[([ xX/])%]%s?(.*)$"
  if state then
    if state == " " then
      return indent .. bullet .. "[/] " .. rest
    elseif state == "/" then
      local name = task_name(rest)
      local suffix = timer_suffix(name)
      return indent .. bullet .. "[x] " .. name .. (suffix and (" " .. suffix) or "")
    else
      return indent .. bullet .. "[ ] " .. task_name(rest)
    end
  end
  indent, bullet, rest = line:match "^(%s*)([-*+]%s+)(.*)$"
  if bullet then
    return indent .. bullet .. "[ ] " .. rest
  end
  indent, rest = line:match "^(%s*)(.*)$"
  return indent .. "- [ ] " .. rest
end

local function md_toggle_checkbox_range(first, last)
  local buf = 0
  local lines = vim.api.nvim_buf_get_lines(buf, first - 1, last, false)
  for i, l in ipairs(lines) do
    lines[i] = md_toggle_checkbox(l)
  end
  vim.api.nvim_buf_set_lines(buf, first - 1, last, false, lines)
  -- todosh files: save right away so todo-timer.py sees the change
  if vim.api.nvim_buf_get_name(buf):find("/todosh/", 1, true) then
    vim.cmd "silent! write"
  end
end

-- on save of a todosh file: any [x] task that todo-timer.py is still timing
-- (checked by hand instead of <C-b>) gets its "(47m)" suffix
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*/todosh/*.md",
  callback = function(ev)
    local lines = vim.api.nvim_buf_get_lines(ev.buf, 0, -1, false)
    local changed = false
    for i, l in ipairs(lines) do
      local head, rest = l:match "^(%s*[-*+]%s+%[[xX]%]%s?)(.*)$"
      if head and strip_duration(rest) == rest then
        local suffix = timer_suffix(task_name(rest))
        if suffix then
          lines[i] = head .. task_name(rest) .. " " .. suffix
          changed = true
        end
      end
    end
    if changed then vim.api.nvim_buf_set_lines(ev.buf, 0, -1, false, lines) end
  end,
})

-- Treesitter sees custom checkbox states like "[/]" as shortcut links and
-- conceals their brackets, so "- [/]" showed as "- /". Drop that one conceal
-- rule (user wants every checkbox as plain ASCII). Done on the first markdown
-- buffer so nvim-treesitter's queries are on the runtimepath by then.
local md_query_patched = false
local function md_keep_shortcut_link_brackets(buf)
  if not md_query_patched then
    md_query_patched = true
    local parts = {}
    for _, f in ipairs(vim.treesitter.query.get_files("markdown_inline", "highlights")) do
      local text = table.concat(vim.fn.readfile(f), "\n")
      text = text:gsub("%(shortcut_link%s*%[%s*\"%[\"%s*\"%]\"%s*%]%s*@markup%.link%s*%(#set! conceal \"\"%)%)", "")
      table.insert(parts, text)
    end
    vim.treesitter.query.set("markdown_inline", "highlights", table.concat(parts, "\n"))
  end
  -- restart the highlighter in case it already started with the old query
  if vim.treesitter.highlighter.active[buf] then vim.treesitter.start(buf) end
end

vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function(ev)
    md_keep_shortcut_link_brackets(ev.buf)
    -- runtime ftplugin/markdown.vim sets shiftwidth=4; lists here use 2,
    -- so >> / << used to overshoot sibling items
    vim.bo[ev.buf].shiftwidth = 2
    vim.bo[ev.buf].softtabstop = 2
    vim.bo[ev.buf].tabstop = 2
    local opts = { buffer = ev.buf, desc = "Toggle markdown checkbox" }
    vim.keymap.set("n", "<C-b>", function()
      local row = vim.api.nvim_win_get_cursor(0)[1]
      md_toggle_checkbox_range(row, row)
    end, opts)
    vim.keymap.set("i", "<C-b>", function()
      local row = vim.api.nvim_win_get_cursor(0)[1]
      local before = #vim.api.nvim_get_current_line()
      md_toggle_checkbox_range(row, row)
      -- keep the cursor on the same text after the prefix changes length
      local delta = #vim.api.nvim_get_current_line() - before
      local col = vim.api.nvim_win_get_cursor(0)[2]
      vim.api.nvim_win_set_cursor(0, { row, math.max(0, col + delta) })
    end, opts)
    vim.keymap.set("x", "<C-b>", function()
      local first = vim.fn.line "v"
      local last = vim.fn.line "."
      if first > last then first, last = last, first end
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
      md_toggle_checkbox_range(first, last)
    end, opts)
  end,
})

-- Notification log: every vim.notify is appended to
-- ~/.local/state/nvim/notify.log (see custom/notify_log.lua).
require("custom.notify_log").setup()
