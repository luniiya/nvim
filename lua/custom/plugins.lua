local plugins = {
  {
      "benlubas/molten-nvim",
      dependencies = { "3rd/image.nvim" },
      build = ":UpdateRemotePlugins",
      init = function()
          -- these are examples, not defaults. Please see the readme
          if vim.uv.guess_handle(1) == "tty" then
            vim.g.molten_image_provider = "image.nvim"
          end
          vim.g.molten_output_win_max_height = 20
      end,
  },
  {
    -- see the image.nvim readme for more information about configuring this plugin
    "3rd/image.nvim",
    cond = function()
      return vim.uv.guess_handle(1) == "tty"
    end,
    opts = {
      backend = "kitty", -- ghostty and kitty both speak the kitty graphics protocol
      max_width = 100,
      max_height = 12,
      max_height_window_percentage = math.huge,
      max_width_window_percentage = math.huge,
      window_overlap_clear_enabled = true, -- toggles images when windows are overlapped
      window_overlap_clear_ft_ignore = { "cmp_menu", "cmp_docs", "" },
      integrations = {
        markdown = {
          enabled = true,
          clear_in_insert_mode = false,
          download_remote_images = true,
          only_render_image_at_cursor = false,
          floating_windows = false, -- if true, images will be rendered in floating markdown windows
          filetypes = { "markdown", "vimwiki" }, -- markdown extensions (ie. quarto) can go here
        },
      },
    },
    lazy = false,
  },
  {
    "mfussenegger/nvim-dap",
    event = "VeryLazy",
    dependencies = {
      {
        "rcarriga/nvim-dap-ui",
        dependencies = { "nvim-neotest/nvim-nio" },
      },
      "jay-babu/mason-nvim-dap.nvim",
    },
    config = function()
      require "custom.configs.dap"
    end,
  },
  {
    "christoomey/vim-tmux-navigator",
    lazy = false,
  },
  {
    "xiyaowong/transparent.nvim",
    lazy = false
  },
  {
    "nvzone/showkeys",
    cmd = "ShowkeysToggle",
    opts = {
      timeout = 1,
      maxkeys = 5,
      position = "bottom-right"
    }
  },
  {
    "neovim/nvim-lspconfig",
    config = function ()
      require "plugins.configs.lspconfig"
      require "custom.configs.lspconfig"
    end,
  },
  {
    -- mason's own `ensure_installed` is documentation only, it never actually
    -- installs anything on its own; this plugin is what makes that list real.
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "williamboman/mason.nvim" },
    event = "VimEnter",
    opts = {
      ensure_installed = require("plugins.configs.mason").ensure_installed,
      auto_update = false,
      run_on_start = true,
    },
    config = function(_, opts)
      require("mason-tool-installer").setup(opts)
    end,
  },
  {
    "nvimtools/none-ls.nvim",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      require "custom.configs.none-ls"
    end,
  },
  {
    "gbprod/substitute.nvim",
    opts = {
        -- your configuration comes here
        -- or leave it empty to use the default settings
        -- refer to the configuration section below
    }
  },
  {
    "kdheepak/lazygit.nvim",
    lazy = true,
    cmd = {
        "LazyGit",
        "LazyGitConfig",
        "LazyGitCurrentFile",
        "LazyGitFilter",
        "LazyGitFilterCurrentFile",
    },
    dependencies = {
        "nvim-lua/plenary.nvim",
    },
    keys = {
      { "<leader>gl", "<cmd>LazyGit<cr>", desc = "LazyGit" }
    },
  },
  {
    "olimorris/codecompanion.nvim",
    version = "v17.33.0",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
    },
    config = function()
      require("codecompanion").setup({
        adapters = {
          http = {
            ollama = function()
              return require("codecompanion.adapters").extend("openai_compatible", {
                env = {
                  url = "http://192.168.1.212:11434",
                  chat_url = "/v1/chat/completions",
                },
                schema = {
                  model = { default = "qwen3" },
                },
              })
            end,
          },
        },
        strategies = {
          chat = {
            adapter = "ollama",
          },
          inline = {
            adapter = "ollama",
          },
        },
      })
    end,
    lazy = false
  },
  {
    "rcarriga/nvim-notify",
    lazy = false,
    config = function()
      local notify = require "notify"
      notify.setup {
        level = vim.log.levels.INFO,
        render = "compact",
        timeout = 3000,
        stages = "fade_in_slide_out",
        top_down = false,
      }
      vim.notify = notify
      require("custom.notify_log").wrap()
    end,
  },
  {
    "folke/noice.nvim",
    event = "VeryLazy",
    -- Neovide (0.17+) draws messages/cmdline itself via ext_messages/ext_cmdline,
    -- so noice errors on every start there; only load it in terminal nvim
    cond = function() return not vim.g.neovide end,
    dependencies = {
      "MunifTanjim/nui.nvim",
      "rcarriga/nvim-notify",
    },
    opts = {
      presets = {
        bottom_search = true,
        command_palette = true,
        long_message_to_split = true,
        inc_rename = false,
        lsp_doc_border = true,
      },
      lsp = {
        progress = {
          -- off: jdtls floods the corner with Validate/Publish/Update lines
          enabled = false,
          view = "mini",
        },
        hover = { enabled = true },
        signature = { enabled = true },
        message = { enabled = true },
        override = {
          ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
          ["vim.lsp.util.stylize_markdown"] = true,
          ["cmp.entry.get_documentation"] = true,
        },
      },
      messages = { view_search = "mini" },
      routes = {
        {
          filter = { event = "msg_show", find = "written" },
          opts = { skip = true },
        },
        -- nvim 0.12 sends the :w message as kind "progress" ("bidule.c" then
        -- "... written"); the first part slipped past the filter above
        {
          filter = { event = "msg_show", kind = "progress" },
          opts = { skip = true },
        },
        -- "1 change; before #6  1 second ago" on every u / Ctrl-r
        {
          filter = { event = "msg_show", kind = "undo" },
          opts = { skip = true },
        },
      },
    },
  },
  {
    "folke/trouble.nvim",
    cmd = "Trouble",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      focus = true,
      use_diagnostic_signs = true,
      modes = {
        diagnostics = {
          win = { position = "bottom", size = 12 },
        },
      },
    },
    keys = {
      { "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", desc = "Diagnostics (Trouble)" },
      { "<leader>xw", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Buffer Diagnostics (Trouble)" },
      { "<leader>xr", "<cmd>Trouble lsp toggle focus=false win.position=right<cr>", desc = "References (Trouble)" },
      { "<leader>xs", "<cmd>Trouble symbols toggle focus=false win.position=right<cr>", desc = "Symbols (Trouble)" },
    },
  },
  {
    -- select-only now; input is handled by snacks.nvim below
    "stevearc/dressing.nvim",
    event = "VeryLazy",
    opts = {
      input = { enabled = false },
      select = {
        backend = { "telescope", "builtin" },
        builtin = {
          winblend = 10,
          preview = false,
        },
      },
    },
  },
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {
      jump = {
        autojump = true,
      },
      highlight = {
        backdrop = false,
      },
      modes = {
        char = {
          enabled = true,
          keys = { "f", "F", "t", "T" },
        },
      },
    },
    keys = {
      { "s", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash Jump" },
      { "S", mode = { "n", "o", "x" }, function() require("flash").treesitter() end, desc = "Flash Treesitter" },
      { "r", mode = "o", function() require("flash").remote() end, desc = "Remote Flash" },
      { "R", mode = { "o", "x" }, function() require("flash").treesitter_search() end, desc = "Flash Treesitter Search" },
      { "<c-s>", mode = { "c" }, function() require("flash").toggle() end, desc = "Toggle Flash Search" },
    },
  },
  {
    -- folds zen-mode.nvim + twilight.nvim (dimming) + dressing's input half
    -- into one of folke's own plugins instead of three
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = {
      input = { enabled = true },
      indent = { enabled = true },
      scroll = { enabled = true },
      statuscolumn = { enabled = true },
      words = { enabled = true },
      zen = {
        toggles = { dim = true },
        win = {
          backdrop = { transparent = true, blend = 90 },
          width = 0.6,
        },
      },
    },
    keys = {
      { "<leader>zz", function() require("snacks").zen() end, desc = "Toggle Zen Mode" },
    },
  },
  {
    "saghen/blink.cmp",
    event = "InsertEnter",
    dependencies = { "L3MON4D3/LuaSnip" },
    version = "1.*",
    opts = {
      keymap = { preset = "super-tab" },
      appearance = { nerd_font_variant = "mono" },
      completion = {
        documentation = { auto_show = true },
        menu = {
          draw = {
            columns = { { "kind_icon" }, { "label", "label_description", gap = 1 }, { "kind" } },
          },
        },
      },
      snippets = { preset = "luasnip" },
      sources = {
        default = { "lsp", "path", "snippets", "buffer" },
      },
      signature = { enabled = true },
    },
    config = function(_, opts)
      require("blink.cmp").setup(opts)
      require("custom.configs.blink_highlights").apply()
    end,
  },
  {
    "echasnovski/mini.nvim",
    event = "VeryLazy",
    config = function()
      -- replaces nvim-autopairs
      require("mini.pairs").setup()
      -- vim-surround-style motions; moved off the bare "s"/"sX" prefix
      -- since flash.nvim already owns "s"/"S" for jumping in this config
      require("mini.surround").setup {
        mappings = {
          add = "gsa",
          delete = "gsd",
          find = "gsf",
          find_left = "gsF",
          highlight = "gsh",
          replace = "gsr",
          update_n_lines = "gsn",
        },
      }
      -- better a/i text objects (functions, arguments, etc.)
      require("mini.ai").setup()
    end,
  },
  {
    -- renders markdown in the buffer (headings, lists, checkboxes, tables, code
    -- blocks); shows raw text in insert mode and on the cursor line.
    -- markdown / markdown_inline treesitter parsers ship with nvim itself.
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown" },
    dependencies = { "nvim-tree/nvim-web-devicons" },
    -- list bullets and checkboxes stay as plain "- [ ]" ASCII text (user preference)
    opts = { checkbox = { enabled = false }, bullet = { enabled = false } },
    keys = {
      { "<leader>mr", "<cmd>RenderMarkdown buf_toggle<CR>", ft = "markdown", desc = "Toggle markdown render" },
    },
  },
}

return plugins
