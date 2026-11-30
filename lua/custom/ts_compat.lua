-- nvim-treesitter is pinned to the archived `master` branch, which only
-- supports Neovim <= 0.11. Since 0.12, predicate/directive handlers receive
-- each capture as a LIST of nodes, but master's handlers
-- (nvim-treesitter/query_predicates.lua) expect a single node, so markdown
-- code-block injections crash with:
--   treesitter.lua:197: attempt to call method 'range' (a nil value)
-- on every .md file. This re-registers master's handlers with each capture
-- unwrapped to its last node. Drop this file once nvim-treesitter is migrated
-- to the `main` branch.
local M = {}

function M.apply()
  if vim.fn.has "nvim-0.12" == 0 then return end
  local q = vim.treesitter.query
  local add_predicate, add_directive = q.add_predicate, q.add_directive

  local function unwrap(handler)
    return function(match, ...)
      local single = {}
      for id, nodes in pairs(match) do
        single[id] = type(nodes) == "table" and nodes[#nodes] or nodes
      end
      return handler(single, ...)
    end
  end

  -- patch only while nvim-treesitter's file (re)registers its handlers
  q.add_predicate = function(name, handler, opts) return add_predicate(name, unwrap(handler), opts) end
  q.add_directive = function(name, handler, opts) return add_directive(name, unwrap(handler), opts) end
  package.loaded["nvim-treesitter.query_predicates"] = nil
  local ok, err = pcall(require, "nvim-treesitter.query_predicates")
  q.add_predicate, q.add_directive = add_predicate, add_directive
  if not ok then
    vim.notify("ts_compat: " .. tostring(err), vim.log.levels.ERROR)
  end
end

return M
