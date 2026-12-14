local options = {
  -- Every LSP comes from Mason, never from system packages (mason/bin is
  -- prepended to PATH in core/init.lua, so these win over any system copy).
  -- Adding a server: put it here AND in custom/configs/lspconfig.lua.
  ensure_installed = {
    -- language servers
    "lua-language-server",
    "clangd",
    "rust-analyzer",
    "zls",
    "typescript-language-server",
    "jdtls",
    "basedpyright",
    -- formatters / linters
    "clang-format",
    "stylua",
    "prettierd",
    "eslint_d",
  }, -- not an option from mason.nvim

  PATH = "skip",

  ui = {
    icons = {
      package_pending = " ",
      package_installed = "󰄳 ",
      package_uninstalled = " 󰚌",
    },

    keymaps = {
      toggle_server_expand = "<CR>",
      install_server = "i",
      update_server = "u",
      check_server_version = "c",
      update_all_servers = "U",
      check_outdated_servers = "C",
      uninstall_server = "X",
      cancel_installation = "<C-c>",
    },
  },

  max_concurrent_installers = 10,
}

return options
