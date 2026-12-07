return {
    {
        'MeanderingProgrammer/render-markdown.nvim',
        dependencies = { 'nvim-treesitter/nvim-treesitter', 'echasnovski/mini.nvim' }, -- if you use the mini.nvim suite
        -- dependencies = { 'nvim-treesitter/nvim-treesitter', 'echasnovski/mini.icons' }, -- if you use standalone mini plugins
        -- dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' }, -- if you prefer nvim-web-devicons
        ---@module 'render-markdown'
        ---@type render.md.UserConfig
        opts = {},
    },
    {
        -- Live preview in the system default browser, served on localhost.
        -- The build step needs npm, so the plugin is skipped where npm is missing.
        'iamcco/markdown-preview.nvim',
        enabled = vim.fn.executable('npm') == 1,
        build = 'cd app && npm install',
        ft = { 'markdown' },
        cmd = { 'MarkdownPreview', 'MarkdownPreviewStop', 'MarkdownPreviewToggle' },
        init = function()
            vim.g.mkdp_auto_close = 0
        end,
        keys = {
            { '<leader>mp', '<cmd>MarkdownPreview<CR>', ft = 'markdown', desc = 'Markdown preview open' },
            { '<leader>ms', '<cmd>MarkdownPreviewStop<CR>', ft = 'markdown', desc = 'Markdown preview stop' },
        },
    },
}
