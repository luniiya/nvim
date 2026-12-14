local util = require("lspconfig.util")

-- Load default configurations from NvChad
local default_lspconfig = require("plugins.configs.lspconfig")

-- Define common setup options
local common_setup = {
  on_attach = default_lspconfig.on_attach,
  capabilities = default_lspconfig.capabilities,
  on_init = default_lspconfig.on_init,
}

local function with_common(opts)
  return vim.tbl_deep_extend("force", {}, common_setup, opts or {})
end

-- none-ls already provides formatting for these filetypes (clang-format,
-- prettierd, stylua), so disable the LSP's own formatter to stop
-- `vim.lsp.buf.format` from hitting two conflicting formatters at once.
local function without_native_format(opts)
  local resolved = with_common(opts)
  local base_on_attach = resolved.on_attach
  resolved.on_attach = function(client, bufnr)
    base_on_attach(client, bufnr)
    client.server_capabilities.documentFormattingProvider = false
    client.server_capabilities.documentRangeFormattingProvider = false
  end
  return resolved
end

-- Setup for Rust
vim.lsp.config("rust_analyzer", with_common({
  filetypes = { "rust" },
  root_dir = util.root_pattern("Cargo.toml"),
  settings = {
    ["rust_analyzer"] = {
      cargo = {
        allFeatures = true,
      },
    },
  },
}))

-- Setup for Zig
vim.lsp.config("zls", with_common())

-- Setup for C and C++ using clangd (clang-format via none-ls handles formatting)
vim.lsp.config("clangd", without_native_format())

-- Setup for JavaScript / TypeScript (prettierd via none-ls handles formatting)
vim.lsp.config("ts_ls", without_native_format())

-- lua_ls formatting is handled by stylua via none-ls
vim.lsp.config("lua_ls", without_native_format())

-- Java (jdtls installed by Mason, needs a JDK from bin/install-deps.sh)
vim.lsp.config("jdtls", with_common({
  init_options = {
    -- lets jdtls answer `gd` on JDK/library classes (String, List...) with
    -- jdt:// URIs whose contents we fetch below
    extendedClientCapabilities = { classFileContentsSupport = true },
  },
}))

-- Python. Point it at the project's uv `.venv` when there is one, so imports
-- like torch resolve to the packages installed there.
vim.lsp.config("basedpyright", with_common({
  before_init = function(_, config)
    local root = config.root_dir
    if not root then return end
    local python = root .. "/.venv/bin/python"
    if vim.uv.fs_stat(python) then
      config.settings = vim.tbl_deep_extend("force", config.settings or {}, {
        python = { pythonPath = python },
      })
    end
  end,
}))

-- Open jdt:// buffers (library/JDK classes) by asking jdtls for their source.
-- Shows real source if openjdk-src is installed, decompiled code otherwise.
vim.api.nvim_create_autocmd("BufReadCmd", {
  pattern = "jdt://*",
  callback = function(args)
    local buf, uri = args.buf, args.match
    local client = vim.lsp.get_clients({ name = "jdtls" })[1]
    if not client then
      vim.notify("jdtls not running, can't open " .. uri, vim.log.levels.ERROR)
      return
    end
    local resp = client:request_sync("java/classFileContents", { uri = uri }, 10000, buf)
    if not resp or resp.err or not resp.result then
      vim.notify("jdtls failed to load class: " .. uri, vim.log.levels.ERROR)
      return
    end
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(resp.result, "\n", { plain = true }))
    vim.bo[buf].filetype = "java"
    vim.bo[buf].modifiable = false
    vim.bo[buf].modified = false
    vim.bo[buf].buftype = "nofile"
    vim.lsp.buf_attach_client(buf, client.id) -- so gd works inside it too
  end,
})

vim.lsp.enable({ "rust_analyzer", "zls", "clangd", "ts_ls", "lua_ls", "jdtls", "basedpyright" })
