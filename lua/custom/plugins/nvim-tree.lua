-- File manager: nvim-tree
-- Single source of truth for the tree (previously duplicated inline in
-- init.lua and in lua/kickstart/plugins/nvim-tree.lua; neo-tree removed).
--
-- Keymaps live under the <leader>n namespace to avoid clashing with
-- <leader>f (format buffer) and <leader>r (rename group).

return {
  'nvim-tree/nvim-tree.lua',
  version = '*',
  dependencies = {
    'nvim-tree/nvim-web-devicons', -- optional, for file icons
  },
  init = function()
    -- Disable netrw so nvim-tree is the file explorer (must happen before netrw loads)
    vim.g.loaded_netrw = 1
    vim.g.loaded_netrwPlugin = 1

    -- Open the tree automatically when Neovim is started with a directory (e.g. `nvim .`)
    vim.api.nvim_create_autocmd('VimEnter', {
      callback = function(data)
        if vim.fn.isdirectory(data.file) == 1 then
          vim.cmd.cd(data.file)
          require('nvim-tree.api').tree.open()
        end
      end,
    })
  end,
  cmd = { 'NvimTreeToggle', 'NvimTreeFocus', 'NvimTreeFindFile', 'NvimTreeRefresh' },
  keys = {
    { '<leader>n', '<cmd>NvimTreeToggle<CR>', desc = 'Toggle NvimTree', silent = true },
    { '<leader>nr', '<cmd>NvimTreeRefresh<CR>', desc = 'Refresh NvimTree', silent = true },
    { '<leader>nf', '<cmd>NvimTreeFindFile<CR>', desc = 'Find file in NvimTree', silent = true },
  },
  opts = {
    view = {
      width = 30,
      side = 'left',
    },
    renderer = {
      icons = {
        glyphs = {
          folder = {
            default = '',
            open = '',
          },
        },
      },
    },
    actions = {
      open_file = {
        quit_on_open = true,
      },
    },
    on_attach = function(bufnr)
      local api = require 'nvim-tree.api'
      local function map_opts(desc)
        return { desc = 'nvim-tree: ' .. desc, buffer = bufnr, noremap = true, silent = true, nowait = true }
      end
      -- Apply the default mappings, then override the keys we want
      api.map.on_attach.default(bufnr)
      vim.keymap.set('n', 'h', api.node.navigate.parent_close, map_opts('Close folder'))
      vim.keymap.set('n', 'l', api.node.open.edit, map_opts('Open file/folder'))
      vim.keymap.set('n', 'a', api.fs.create, map_opts('Create file/folder'))
      vim.keymap.set('n', 'd', api.fs.remove, map_opts('Delete file/folder'))
      vim.keymap.set('n', 'r', api.fs.rename, map_opts('Rename file/folder'))
      vim.keymap.set('n', 'y', api.fs.copy.filename, map_opts('Copy name to clipboard'))
      vim.keymap.set('n', 'Y', api.fs.copy.absolute_path, map_opts('Copy full path to clipboard'))
      vim.keymap.set('n', 'x', api.fs.cut, map_opts('Cut file/folder'))
      vim.keymap.set('n', 'p', api.fs.paste, map_opts('Paste file/folder'))
      vim.keymap.set('n', 's', api.node.open.horizontal, map_opts('Open file in horizontal split'))
      vim.keymap.set('n', 'v', api.node.open.vertical, map_opts('Open file in vertical split'))
    end,
  },
}
