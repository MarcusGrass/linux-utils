-- Lsp
return {
    "neovim/nvim-lspconfig",
    dependencies = { "saghen/blink.cmp", "ranjithshegde/ccls.nvim" },
    config = function()
        local lsp_on_attach = require("util.lsp_attach").lsp_do_attach
        local all_capabilities = require("blink.cmp").get_lsp_capabilities()
        vim.lsp.config("harper_ls", {
            capabilities = all_capabilities,
            on_attach = lsp_on_attach,
            settings = {
                ["harper-ls"] = {
                    userDictPath = vim.fn.stdpath("config") .. "/spell/harper",
                },
            },
        })
        vim.lsp.config("gopls", {
            capabilities = all_capabilities,
            on_attach = lsp_on_attach,
        })
        vim.lsp.config("lua_ls", {
            capabilities = all_capabilities,
            on_init = function(client)
                local workspace = client.workspace_folders and client.workspace_folders[1]
                local path = workspace and workspace.name
                if path and (vim.uv.fs_stat(path .. "/.luarc.json") or vim.uv.fs_stat(path .. "/.luarc.jsonc")) then
                    return
                end

                client.config.settings.Lua = vim.tbl_deep_extend("force", client.config.settings.Lua, {
                    runtime = {
                        -- Tell the language server which version of Lua you're using
                        -- (most likely LuaJIT in the case of Neovim)
                        version = "LuaJIT",
                    },
                    -- Make the server aware of Neovim runtime files
                    workspace = {
                        checkThirdParty = false,
                        library = {
                            vim.env.VIMRUNTIME,
                            -- Depending on the usage, you might want to add additional paths here.
                            -- "${3rd}/luv/library"
                            -- "${3rd}/busted/library",
                        },
                        -- or pull in all of 'runtimepath'. NOTE: this is a lot slower
                        -- library = vim.api.nvim_get_runtime_file("", true)
                    },
                    format = {
                        enable = false,
                    },
                })
            end,
            on_attach = lsp_on_attach,
            settings = {
                Lua = {},
            },
        })
        vim.lsp.config("pylsp", {
            capabilities = all_capabilities,
            on_attach = lsp_on_attach,
        })
        vim.lsp.config("ccls", {
            capabilities = all_capabilities,
            cmd = { "ccls" },
            init_options = {
                cache = {
                    directory = vim.fs.normalize("~/.cache/ccls/"),
                },
            },
            root_markers = { "compile_commands.json", "compile_flags.txt", ".ccls", ".git" },
            on_attach = lsp_on_attach,
        })
        vim.lsp.enable({ "harper_ls", "gopls", "lua_ls", "pylsp", "ccls" })
        vim.g.rustaceanvim = {
            tools = {
                enable_clippy = true,
                float_win_config = {
                    auto_focus = true,
                },
            },
            server = {
                auto_attach = true,
                capabilities = all_capabilities,
                on_attach = lsp_on_attach,
                default_settings = {
                    ["rust-analyzer"] = {
                        -- enable clippy on save
                        checkOnSave = true,
                        inlayHints = {
                            -- never truncate inlay hints
                            maxLength = 9999,
                        },
                    },
                },
            },
        }
    end,
}
