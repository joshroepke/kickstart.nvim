-- [[ Basic Autocommands ]]
--  See `:help lua-guide-autocommands`

-- Highlight when yanking (copying) text
--  Try it with `yap` in normal mode
--  See `:help vim.highlight.on_yank()`
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true }),
  callback = function()
    vim.highlight.on_yank()
  end,
})

-- Automatically set filetype for Terraform files
vim.api.nvim_create_autocmd({ 'BufRead', 'BufNewFile' }, {
  desc = 'Set filetype for Terraform files',
  group = vim.api.nvim_create_augroup('kickstart-terraform-filetype', { clear = true }),
  pattern = { '*.tf', '*.tfvars' },
  callback = function()
    vim.bo.filetype = 'terraform'
  end,
})

-- Automatically set filetype for Helm template files
vim.api.nvim_create_autocmd({ 'BufRead', 'BufNewFile' }, {
  desc = 'Set filetype for Helm template files',
  group = vim.api.nvim_create_augroup('kickstart-helm-filetype', { clear = true }),
  pattern = { '*/templates/*.yaml', '*/templates/*.tpl', '*/templates/*.yml' },
  callback = function()
    vim.bo.filetype = 'helm'
  end,
})

-- Configure vim-fugitive colors and settings
vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'fugitive' },
  callback = function()
    -- Set different colors for different git status indicators
    vim.cmd [[
      hi fugitiveUntrackedHeading guifg=#F46868 ctermfg=Red
      hi fugitiveUntrackedModifier guifg=#F46868 ctermfg=Red
      hi fugitiveUnstagedHeading guifg=#F46868 ctermfg=Red
      hi fugitiveUnstagedModifier guifg=#F46868 ctermfg=Red
      hi fugitiveStagedHeading guifg=#90EE90 ctermfg=Green
      hi fugitiveStagedModifier guifg=#90EE90 ctermfg=Green
      hi fugitiveHeading guifg=#94e2d5 ctermfg=Cyan gui=bold cterm=bold
      hi fugitiveHeader guifg=#94e2d5 ctermfg=Cyan gui=bold cterm=bold
    ]]
  end,
})
