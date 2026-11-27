return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "catppuccin",
      -- colorscheme = "everforest",
    },
  },
  {
    "thesimonho/kanagawa-paper.nvim",
    lazy = false,
    priority = 1000,
    opts = {},
  },
  {
    "mellow-theme/mellow.nvim",
  },
  {
    "catppuccin/nvim",
    lazy = false,
    priority = 1000,
    init = function()
      vim.cmd.colorscheme("catppuccin")
      require("catppuccin").setup({
        background = {
          light = "latte",
          -- dark = "macchiato",
          dark = "mocha", -- zedokai_oled
        },
        dim_inactive = {
          -- enabled = true,
        },
        transparent_background = false,
        integrations = {
          telescope = {
            enabled = true,
            style = "nvchad",
          },
          barbar = true,
          blink_cmp = true,
          diffview = true,
          fidget = true,
          snacks = true,
          lsp_trouble = true,
          which_key = true,
          fzf = true,
        },
        custom_highlights = function(C)
          return {
            Function = { fg = C.green },
            -- ["@punctuation.bracket"] = { C.subtext1 },

            FloatBorder = { fg = C.crust, bg = C.base },
            FloatTitle = { style = { "bold" }, fg = C.text, bg = C.crust },
            -- NormalFloat = { bg = C.crust },
            Folded = { bg = C.crust, fg = C.surface2 },
            -- `///` docs (after/queries/cpp/highlights.scm) upright and darker than italic `//` notes.
            ["@comment.documentation"] = { fg = C.subtext0, style = { "nocombine" } },
            ["@comment.documentation.marker"] = { fg = C.surface1, style = { "nocombine" } },

            -- One hue per kind: green added, red deleted, amber changed words, no tint on changed lines.
            -- Latte's green is nearly gray, so added lines use a literal green.
            DiffAdd = { bg = require("catppuccin.utils.colors").darken("#4f9a3c", 0.15, C.base) },
            DiffChange = { bg = C.base },
            DiffText = { bg = require("catppuccin.utils.colors").darken(C.yellow, 0.22, C.base) },
            DiffTextAdd = { bg = require("catppuccin.utils.colors").darken("#4f9a3c", 0.30, C.base) },

            -- Catppuccin tints hunks outside the cursor at 0.095, too faint to spot changes.
            NeogitDiffAdd = { bg = require("catppuccin.utils.colors").darken(C.green, 0.22, C.base), fg = C.green },
            NeogitDiffDelete = { bg = require("catppuccin.utils.colors").darken(C.red, 0.22, C.base), fg = C.red },

            -- No row background: plugins/neogit.lua draws file headers as pills.
            NeogitDiffHeader = { fg = C.text },
            NeogitDiffHeaderHighlight = { fg = C.text },

            -- LineNr = { bg = C.mantle },
            -- CursorLineNr = { bg = C.mantle },
            -- SignColumn = { bg = C.mantle },
            -- FoldColumn = { bg = C.mantle },

            NeoTreeNormal = { bg = C.mantle },
            NeoTreeNormalNC = { bg = C.mantle },
            NeoTreeEndOfBuffer = { bg = C.mantle },
            NeoTreeWinSeparator = { bg = C.mantle, fg = C.mantle },
            NeoTreeDimIcon = { fg = C.overlay1 },

            MarkviewInlineCode = { bg = C.none },

            WhichKey = { bg = C.base },
            WhichKeyNormal = { bg = C.base },

            SnacksPicker = { bg = C.mantle, fg = C.text },
            SnacksPickerInput = { bg = C.mantle, fg = C.text },
            SnacksPickerInputCursorLine = { bg = C.mantle, fg = C.text },
            SnacksPickerBorder = { bg = C.mantle, fg = C.crust },
            -- not working?
            -- SnacksPickerTitle = { bg = C.peach, fg = C.pink },
            -- SnacksPickerBoxTitle = { bg = C.peach, fg = C.pink },
            -- SnacksPickerInputTitle = { bg = C.peach, fg = C.pink },
            -- SnacksPickerInputSearch = { bg = C.peach, fg = C.pink },

            SnacksDashboardHeader = { fg = C.peach },
            SnacksDashboardIcon = { fg = C.yellow },
            SnacksDashboardDesc = { fg = C.text },
            SnacksDashboardFile = { fg = C.subtext1, style = { "bold" } },
            SnacksDashboardTitle = { fg = C.text, style = { "bold" } },
            SnacksDashboardKey = { fg = C.peach, style = { "bold" } },
            SnacksDashboardFooter = { fg = C.subtext0 },
            SnacksDashboardSpecial = { fg = C.peach, style = { "bold" } },

            lualine_c_normal = { bg = C.peach },
          }
        end,
        color_overrides = {
          -- ayu
          -- macchiato = {
          --   rosewater = "#F5B8AB",
          --   flamingo = "#F29D9D",
          --   pink = "#AD6FF7",
          --   mauve = "#FF8F40",
          --   red = "#E66767",
          --   maroon = "#EB788B",
          --   peach = "#FAB770",
          --   yellow = "#FACA64",
          --   green = "#70CF67",
          --   teal = "#4CD4BD",
          --   sky = "#61BDFF",
          --   sapphire = "#4BA8FA",
          --   blue = "#00BFFF",
          --   lavender = "#00BBCC",
          --   text = "#C1C9E6",
          --   subtext1 = "#A3AAC2",
          --   subtext0 = "#8E94AB",
          --   overlay2 = "#7D8296",
          --   overlay1 = "#676B80",
          --   overlay0 = "#464957",
          --   surface2 = "#3A3D4A",
          --   surface1 = "#2F313D",
          --   surface0 = "#1D1E29",
          --   base = "#0b0b12",
          --   mantle = "#11111a",
          --   crust = "#191926",
          -- },

          -- everforest orig
          -- macchiato = {
          --   green = "#A7C080",
          --   yellow = "#DBBC7F",
          --   peach = "#E69875",
          --   mauve = "#E69875",
          --   red = "#E67E80",
          --   maroon = "#E67E80",
          --   teal = "#83C092",
          --   sky = "#83C092",
          --   sapphire = "#83C092",
          --   blue = "#7FBBB3",
          --   lavender = "#7FBBB3",
          --   pink = "#D699B6",
          --   rosewater = "#D699B6",
          --   flamingo = "#D699B6",
          --
          --   text = "#D3C6AA",
          --   subtext1 = "#9DA9A0",
          --   subtext0 = "#859289",
          --   overlay2 = "#7A8478",
          --   overlay1 = "#56635f",
          --   overlay0 = "#62716c",
          --   surface2 = "#4F585E",
          --   surface1 = "#475258",
          --   surface0 = "#3D484D",
          -- base = "#2D353B",
          -- mantle = "#232A2E",
          -- crust = "#343F44",
          -- },

          -- hal_ristretto
          macchiato = {
            green = "#69a53f",
            yellow = "#eebe71",
            peach = "#c38a4d",
            mauve = "#dc74a1",
            red = "#f46871",
            maroon = "#ffa097",
            teal = "#00a8a8",
            sky = "#66d5e6",
            sapphire = "#4d9fce",
            blue = "#4d9fce",
            lavender = "#91caff",
            pink = "#ffa8c9",
            rosewater = "#ffa8c9",
            flamingo = "#ffa097",

            text = "#b8aeae",
            subtext1 = "#aa9d9d",
            subtext0 = "#9a8e8e",
            overlay2 = "#8b7e7e",
            overlay1 = "#796d6c",
            overlay0 = "#716565",
            surface2 = "#584e4e",
            surface1 = "#484040",
            surface0 = "#383030",
            base = "#2c2525",
            mantle = "#241e1e",
            crust = "#191515",
          },

          -- oled
          -- mocha = {
          --   text = "#f5f5f5",
          --   subtext1 = "#ebebeb",
          --   subtext0 = "#e0e0e0",
          --   overlay2 = "#cccccc",
          --   overlay1 = "#b3b3b3",
          --   overlay0 = "#999999",
          --   surface2 = "#424242",
          --   surface1 = "#3d3d3d",
          --   surface0 = "#202020",
          --   base = "#000000",
          --   mantle = "#0c0c0c",
          --   crust = "#141414",
          -- },

          -- zedokai_oled: hal_ristretto accents on black
          mocha = {
            green = "#69a53f",
            yellow = "#eebe71",
            peach = "#c38a4d",
            mauve = "#dc74a1",
            red = "#f46871",
            maroon = "#ffa097",
            teal = "#00a8a8",
            sky = "#66d5e6",
            sapphire = "#4d9fce",
            blue = "#4d9fce",
            lavender = "#91caff",
            pink = "#ffa8c9",
            rosewater = "#ffa8c9",
            flamingo = "#ffa097",

            text = "#b8aeae",
            subtext1 = "#aa9d9d",
            subtext0 = "#9a8e8e",
            overlay2 = "#8b7e7e",
            overlay1 = "#796d6c",
            overlay0 = "#716565",
            surface2 = "#584e4e",
            surface1 = "#484040",
            surface0 = "#211c1c",
            base = "#000000",
            mantle = "#0b0909",
            crust = "#161313",
          },

          -- white
          -- latte = {
          --   text = "#4f4f4f",
          --   subtext1 = "#5f5f5f",
          --   subtext0 = "#6f6f6f",
          --   overlay2 = "#7f7f7f",
          --   overlay1 = "#8f8f8f",
          --   overlay0 = "#a0a0a0",
          --   surface2 = "#b5b5b5",
          --   surface1 = "#c4c4c4",
          --   surface0 = "#d4d4d4",
          --   base = "#fcfcfc",
          --   mantle = "#ebebeb",
          --   crust = "#e3e3e3",
          -- },

          -- canvas_sun
          latte = {
            text = "#595b62",
            subtext1 = "#4c4c65",
            subtext0 = "#5c5c75",
            overlay2 = "#858479",
            overlay1 = "#919084",
            overlay0 = "#9d9c91",
            surface2 = "#a9a89e",
            surface1 = "#b8b4ac",
            surface0 = "#cfcdc6",
            base = "#f8efe7",
            mantle = "#ece5df",
            crust = "#dfd8d2",

            green = "#57786c",
            yellow = "#a67337",
            peach = "#b67e3d",
            mauve = "#ac7085",
            red = "#c75f6b",
            maroon = "#b35560",
            teal = "#526c79",
            sky = "#5d7a89",
            sapphire = "#618679",
            lavender = "#86aed7",
            blue = "#719ac2",
            pink = "#ac7085",
            rosewater = "#b57e91",
            flamingo = "#b35560",
          },
        },
      })
    end,
  },

  -- {
  --   "sainnhe/everforest",
  --   lazy = false,
  --   priority = 1000,
  --   config = function()
  --     -- Optionally configure and load the colorscheme
  --     -- directly inside the plugin declaration.
  --     vim.g.everforest_enable_italic = true
  --     -- vim.cmd.colorscheme("everforest")
  --   end,
  -- },
}
