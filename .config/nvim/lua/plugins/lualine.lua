-- Airline bottom bar
return {
    "nvim-lualine/lualine.nvim",
    dependencies = "nvim-tree/nvim-web-devicons",
    opts = {
        options = {
            theme = "catppuccin-nvim",
            globalstatus = true,
        },
        sections = {
            lualine_a = { "mode" },
            lualine_b = { "branch", "diff", "diagnostics" },
            lualine_c = { { "filename", file_status = true, path = 1 } },
            lualine_x = { "lsp_status" },
            lualine_y = {},
            lualine_z = {},
        },
    },
}
