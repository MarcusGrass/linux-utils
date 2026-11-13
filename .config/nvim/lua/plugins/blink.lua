return {
    "saghen/blink.cmp",
    dependencies = { "saghen/blink.lib", "rafamadriz/friendly-snippets" },
    build = function()
        require("blink.cmp").build():wait()
    end,
    opts = {
        keymap = {
            preset = "default",
            ["<TAB>"] = {
                "select_and_accept",
                "fallback",
            },
            ["<ENTER>"] = {
                "select_and_accept",
                "fallback",
            },
        },
        completion = {
            documentation = { auto_show = true, auto_show_delay_ms = 0, update_delay_ms = 50 },
            ghost_text = {
                enabled = true,
            },
            menu = {
                max_height = 50,
            },
        },
        sources = {
            default = { "lsp", "path", "snippets", "buffer" },
        },
        fuzzy = { implementation = "prefer_rust_with_warning" },
    },
    opts_extend = { "sources.default" },
}
