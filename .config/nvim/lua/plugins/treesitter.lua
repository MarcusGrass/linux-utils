local languages = {
    "html",
    "json",
    "jsonnet",
    "markdown",
    "markdown_inline",
    "ron",
    "toml",
    "xml",
    "yaml",
    "bash",
    "c",
    "cpp",
    "dart",
    "go",
    "java",
    "javascript",
    "lua",
    "python",
    "rust",
    "sql",
    "typescript",
    "zig",
    "css",
    "csv",
    "cmake",
    "diff",
    "dockerfile",
    "git_config",
    "git_rebase",
    "make",
    "meson",
    "regex",
    "terraform",
    "vim",
    "vimdoc",
}

return {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = function()
        local ok = require("nvim-treesitter").update(nil, { max_jobs = 4 }):wait(300000)
        if ok == false then
            error("Tree-sitter parser update failed; see :messages")
        end
    end,
    config = function()
        local treesitter = require("nvim-treesitter")
        treesitter.setup({ install_dir = vim.fn.stdpath("data") .. "/site" })
        treesitter.install(languages, { max_jobs = 4 })

        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup("config_treesitter", { clear = true }),
            callback = function(event)
                local lang = vim.treesitter.language.get_lang(vim.bo[event.buf].filetype)
                if lang and #vim.api.nvim_get_runtime_file("parser/" .. lang .. ".*", false) > 0 then
                    vim.treesitter.start(event.buf, lang)
                end
            end,
        })
    end,
}
