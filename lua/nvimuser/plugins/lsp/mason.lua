return {
    {
        "mason-org/mason.nvim",
        config = function()
            require("mason").setup({
                ui = {
                    width = .45,
                    icons = {
                        package_installed = "✓",
                        package_pending = "➜",
                        package_uninstalled = "✗",
                    },
                },
            })
        end,
    },
    {
        "mason-org/mason-lspconfig.nvim",
        -- :Mason - opens a graphical status window
        -- :MasonUpdate - updates all managed registries
        -- :MasonInstall <package> ... - installs/re-installs the provided packages
        -- :MasonUninstall <package> ... - uninstalls the provided packages
        -- :MasonUninstallAll - uninstalls all packages
        -- :MasonLog - opens the mason.nvim log file in a new tab window

        opts = {
            automatic_installation = true, -- not the same as ensure_installed
            automatic_enable = {
                "bashls",
                "cmake",
                "cssls",
                "html",
                "jsonls",
                "lua_ls",
                -- "pylsp",
                -- "ruff",
                "terraformls",
                "tofu_ls",
                "ts_ls",
                -- "ty",
            },
            -- Installed through Mason from LSP list
            ensure_installed = {
                "bashls",
                "cmake",
                "cssls",
                "html",
                "jsonls",
                "lua_ls",
                -- "pylsp",
                -- "ruff",
                "terraformls",
                "tofu_ls",
                "ts_ls",
                -- "ty",
            }
            -- Install manually through Mason UI, from Linter or Formatter list
            -- :MasonInstall black isort flake8
            -- :MasonInstall ruff ty
            -- :MasonInstall bash-language-server cmake-language-server css-lsp fixjson
            -- :MasonInstall html-lsp json-lsp lua-language-server prettier python-lsp-server
            -- :MasonInstall sqlls terraform terraform-ls tflint tofu-ls typescript-language-server
        },
        dependencies = {
            {
                "mason-org/mason.nvim", opts = {}
            },
            "neovim/nvim-lspconfig",
        },
    },
}
