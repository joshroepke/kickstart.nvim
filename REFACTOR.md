# Neovim Config Refactor Plan

Tracking doc for the refactor of this kickstart.nvim-based config.
Check items off as they are completed. No changes are made by this document itself.

- **Base:** kickstart.nvim (heavily customized)
- **Scope:** `init.lua` (~1100 lines), `lua/kickstart/plugins/*`, `lua/custom/plugins/*`
- **Created:** 2026-12-06

---

## Decisions

### File manager: go with `nvim-tree`

**Decision:** Consolidate on **`nvim-tree`** and remove `neo-tree`.

Rationale:
- It was already the active, working manager (previously loaded inline in `init.lua`) and was customized to this workflow (`quit_on_open`, custom mappings, icon glyphs, width 30). Standardizing on it meant the least behavioral change.
- Simpler dependency tree — no `nui.nvim` needed.
- Removes one of the three competing definitions and the unused `neo-tree` dependency.

Choose `neo-tree` instead **only if** you want a single tree that also surfaces git status / buffers and a richer floating UX out of the box. If so, port the nvim-tree customizations (mappings, `quit_on_open`) to neo-tree before deleting nvim-tree.

Regardless of choice: end state must be **exactly one** file-manager plugin with **one** config source.

**Status:** implemented — single config at `lua/custom/plugins/nvim-tree.lua`, loaded via `{ import = 'custom.plugins' }`.
- Note: the installed nvim-tree is a newer major rewrite; mappings are configured via `on_attach` (`api.map.on_attach.default(bufnr)` + `vim.keymap.set`), **not** a `mappings` / `view.mappings` table.
- netrw is disabled (`vim.g.loaded_netrw` / `loaded_netrwPlugin`) and the tree auto-opens on `nvim <dir>` via a `VimEnter` autocmd.

### Fork policy: do not sync upstream (yet)

**Decision:** Keep `joshroepke/kickstart.nvim` as a personal fork and do **not** use GitHub's "Sync fork". Treat upstream `nvim-lua/kickstart.nvim` as a reference, not a base to track.

Context: the fork is **18 commits ahead / 138 behind** upstream `master`. Nearly all local changes live in the single, heavily customized `init.lua`, which upstream has also rewritten — so a wholesale sync would create large conflicts and could break a working config. Syncing also would not fix issues like the nvim-tree config, since nvim-tree is a local addition (upstream kickstart does not include it).

If upstream changes are wanted later, port deliberately:
1. `git remote add upstream https://github.com/nvim-lua/kickstart.nvim.git` (if missing)
2. `git fetch upstream`
3. On a scratch branch, diff `upstream/master:init.lua` against local and manually port specific changes (or `git cherry-pick` individual commits) instead of merging.

---

## High priority (correctness / dead code)

- [x] **Two file-manager configs, three definitions.** `init.lua` loaded `nvim-tree` inline (`lazy = false`), while `lua/kickstart/plugins/nvim-tree.lua` and `lua/kickstart/plugins/neo-tree.lua` also existed but were never loaded (the neo-tree require was commented out). Pick one manager, keep a single source of truth, delete the rest.
  - **DONE:** consolidated into `lua/custom/plugins/nvim-tree.lua`, loaded via `{ import = 'custom.plugins' }`. Deleted `lua/kickstart/plugins/neo-tree.lua` and `lua/kickstart/plugins/nvim-tree.lua`. Keymaps moved to the `<leader>n` namespace (`<leader>n` toggle, `<leader>nr` refresh, `<leader>nf` find).
- [x] **`lazy-lock.json` is ignored and untracked** (`.gitignore:7`), so plugin versions aren't reproducible — despite the README recommending tracking it (`README.md:86-88`). Unignore and commit it.
  - **DONE (unignore):** removed from `.gitignore`; now shows as untracked. **Commit still pending** (`git add lazy-lock.json`).
- [x] **Bug: `vim.fn.has 'termguicolors'`** — the old check always returned `0` (not a `has()` feature), so `termguicolors` was never set.
  - **DONE:** enabled globally via `vim.opt.termguicolors = true` at `init.lua:114`; removed the broken per-fugitive block.
- [ ] **Global `vim.deprecate` monkeypatch** at `init.lua:685-701` suppresses lspconfig warnings by swapping a core function globally, then restoring it. Fragile. The inline comment ("migrate to `vim.lsp.config` later") is the real fix: move to native LSP and drop the `lspconfig` dependency.

## Medium priority (structure / maintainability)

- [ ] **Monolithic `init.lua`.** Split into `lua/` modules (options, keymaps, autocmds, plugins). Scaffolding is already active: `{ import = 'custom.plugins' }` is enabled at `init.lua:1020` (nvim-tree + gitsigns live there), so new plugins can drop into `lua/custom/plugins/*.lua`. Options/keymaps/autocmds still live inline.
- [ ] **4 unused example plugin files.** Only `vim-be-good` is loaded; `debug`, `lint`, `autopairs`, `indent_line` remain dead (`neo-tree`, `nvim-tree`, `gitsigns` already removed/moved). Decide per file: wire it up or delete it.
- [x] **gitsigns configured twice.** Inline in `init.lua` and again in `lua/kickstart/plugins/gitsigns.lua` (with keymaps).
  - **DONE:** moved to `lua/custom/plugins/gitsigns.lua` with the signs config plus the recommended keymaps (`]c`/`[c`, `<leader>h*`, `<leader>t*`); removed the inline spec and deleted `kickstart/plugins/gitsigns.lua`. Verified keymaps apply in a real git buffer.
- [x] **Keymap namespace collisions / risk.** `<leader>f` = format buffer (`init.lua:711`) but unused `nvim-tree.lua` wants `<leader>f` = FindFile; `<leader>r` is a which-key "Rename" group (`init.lua:335`) but unused nvim-tree maps it to refresh. Clean up the leader namespace (`<leader>f` / `<leader>r` / `<leader>g`).
  - **DONE (nvim-tree):** tree keymaps now live under `<leader>n` (`nr` refresh, `nf` find), avoiding the `<leader>f` / `<leader>r` clashes.
- [ ] **Odd plugin spec** `{ require 'kickstart.plugins.vim-be-good' }` at `init.lua:284-286` — double-wrapped table. Should just be the bare `require(...)`.

## Low priority (performance / polish)

- [ ] **Startup cost.** `vim-be-good` (a game) is `lazy = false` and `snacks.nvim` is `priority = 1000, lazy = false` just for image rendering. Lazy-load the game and the `image` module. (nvim-tree is already lazy via `cmd`/`keys`.)
- [x] **Terraform config is redundant.** Filetype autocmd at `init.lua:215-223` plus an explicit `terraformls.setup { filetypes = {...} }` overlapped the `servers` table.
  - **DONE:** removed the redundant `terraformls.setup` override (`.tf`/`.tfvars` are mapped to filetype `terraform` by the autocmd, so `terraformls` attaches via its default filetypes).
- [ ] **CI never runs on your fork.** `.github/workflows/stylua.yml` has `if: github.repository == 'nvim-lua/kickstart.nvim'`, so the format check is skipped in your repo. Fix the guard (or drop it) if CI should matter; optionally add `luacheck`.
- [ ] **Stale scaffold/docs.** `lua/custom/plugins/init.lua` is empty and README still describes upstream kickstart. Minor.

---

## Suggested order of operations

1. **[DONE]** File manager decided (nvim-tree) and consolidated; losing configs removed.
2. **[DONE]** Quick correctness bugs: fixed `termguicolors` (enabled globally) and unignored `lazy-lock.json` (commit pending).
3. **[DONE]** Consolidated duplicated plugin configs (gitsigns moved to a module with keymaps; redundant Terraform setup removed).
4. Migrate LSP from `lspconfig` + `vim.deprecate` hack to native `vim.lsp.config` / `vim.lsp.enable`.
5. Continue modularizing `init.lua`: move options, keymaps, autocmds into `lua/` modules (`{ import = 'custom.plugins' }` is already enabled for plugins).
6. Performance pass: lazy-load the game and snacks `image` module.
7. Fix CI guard / add lint; tidy README.

## Progress log

- 2026-12-06 — Consolidated the file manager on nvim-tree (`lua/custom/plugins/nvim-tree.lua`); removed `neo-tree` and the duplicate `kickstart/plugins/nvim-tree.lua`. Adapted to the new nvim-tree `on_attach` mapping API, disabled netrw, added directory auto-open, and moved tree keymaps to `<leader>n`.
- 2026-12-06 — Decided **not** to sync the fork with upstream; port upstream changes selectively if needed.
- 2026-12-06 — Quick correctness fixes: enabled `termguicolors` globally (`init.lua:114`) and removed the broken per-fugitive check; unignored `lazy-lock.json` (commit pending).
- 2026-12-06 — Consolidated duplicates: moved gitsigns to `lua/custom/plugins/gitsigns.lua` with the recommended keymaps and deleted `kickstart/plugins/gitsigns.lua`; removed the redundant `terraformls.setup` override.

## Verification after each step

- `nvim --headless "+Lazy! sync" +qa` (plugins resolve)
- `:checkhealth` (LSP / treesitter / mason)
- Confirm keymaps: `:Telescope keymaps` or `<leader>sk`
- Run `stylua --check .` locally before committing
