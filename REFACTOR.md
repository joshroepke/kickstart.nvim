# Neovim Config Refactor Plan

Tracking doc for the refactor of this kickstart.nvim-based config.
Check items off as they are completed. No changes are made by this document itself.

- **Base:** kickstart.nvim (heavily customized)
- **Scope:** `init.lua` (~900 lines), `lua/config/*`, `lua/custom/plugins/*`, `lua/kickstart/plugins/*`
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
  - **DONE:** removed from `.gitignore`; `lazy-lock.json` is now tracked and not ignored.
- [x] **Bug: `vim.fn.has 'termguicolors'`** — the old check always returned `0` (not a `has()` feature), so `termguicolors` was never set.
  - **DONE:** enabled globally via `vim.opt.termguicolors = true` at `init.lua:114`; removed the broken per-fugitive block.
- [x] **Global `vim.deprecate` monkeypatch** suppressed lspconfig warnings by swapping a core function globally, then restoring it. Fragile.
  - **DONE:** migrated to native `vim.lsp.config` / `vim.lsp.enable`. Per-server overrides are registered with `vim.lsp.config(server, cfg)` (deep-merged over nvim-lspconfig's `lsp/<server>.lua`), capabilities broadcast via `vim.lsp.config('*', ...)`, and mason-lspconfig v2 auto-enables the installed servers (`automatic_enable = vim.tbl_keys(servers)`). Removed the `lspconfig.setup` handler and the `vim.deprecate` monkeypatch; also fixed the deprecated `client.supports_method` → `client:supports_method`. Verified lua_ls + gopls attach with no deprecation warnings.

## Medium priority (structure / maintainability)

- [x] **Monolithic `init.lua`.** Split into `lua/` modules (options, keymaps, autocmds, plugins).
  - **DONE:** options/keymaps/autocmds moved to `lua/config/{options,keymaps,autocmds}.lua` (required at the top of `init.lua`); plugins live under `lua/custom/plugins/*.lua` via `{ import = 'custom.plugins' }` (`init.lua:873`). `init.lua` dropped from ~1077 to ~900 lines (remaining bulk is the plugin spec list + tutorial header).
- [x] **4 unused example plugin files.** `debug`, `lint`, `autopairs`, `indent_line` were dead.
  - **DECISION:** kept as reference examples (per user); not wired up. `vim-be-good` moved to `lua/custom/plugins/vim-be-good.lua`; `neo-tree`/`nvim-tree`/`gitsigns` already removed/moved.
- [x] **gitsigns configured twice.** Inline in `init.lua` and again in `lua/kickstart/plugins/gitsigns.lua` (with keymaps).
  - **DONE:** moved to `lua/custom/plugins/gitsigns.lua` with the signs config plus the recommended keymaps (`]c`/`[c`, `<leader>h*`, `<leader>t*`); removed the inline spec and deleted `kickstart/plugins/gitsigns.lua`. Verified keymaps apply in a real git buffer.
- [x] **Keymap namespace collisions / risk.** `<leader>f` = format buffer (`init.lua:565`) but unused `nvim-tree.lua` wanted `<leader>f` = FindFile; `<leader>r` is a which-key "Rename" group (`init.lua:189`) but unused nvim-tree mapped it to refresh. Clean up the leader namespace (`<leader>f` / `<leader>r` / `<leader>g`).
  - **DONE (nvim-tree):** tree keymaps now live under `<leader>n` (`nr` refresh, `nf` find), avoiding the `<leader>f` / `<leader>r` clashes.
- [x] **Odd plugin spec** `{ require 'kickstart.plugins.vim-be-good' }` — double-wrapped table.
  - **DONE:** replaced by `lua/custom/plugins/vim-be-good.lua` with `cmd = 'VimBeGood'` (lazy-loaded); deleted `kickstart/plugins/vim-be-good.lua`.

## Low priority (performance / polish)

- [x] **Startup cost.** `vim-be-good` (a game) was `lazy = false` and `snacks.nvim` was `priority = 1000, lazy = false` just for image rendering.
  - **DONE:** `vim-be-good` is now lazy via `cmd = 'VimBeGood'`; `snacks` is lazy via the `<leader>ip` key trigger (verified not loaded at startup). (nvim-tree already lazy via `cmd`/`keys`.)
- [x] **Terraform config is redundant.** Filetype autocmd (now in `lua/config/autocmds.lua`) plus an explicit `terraformls.setup { filetypes = {...} }` overlapped the `servers` table.
  - **DONE:** removed the redundant `terraformls.setup` override (`.tf`/`.tfvars` are mapped to filetype `terraform` by the autocmd, so `terraformls` attaches via its default filetypes).
- [x] **CI never runs on your fork.** `.github/workflows/stylua.yml` had `if: github.repository == 'nvim-lua/kickstart.nvim'`, so the check was skipped in your repo.
  - **DONE:** workflow now runs on `push`/`pull_request` (guard removed, `checkout@v4`); verified the repo passes `stylua --check .`.
- [x] **Stale scaffold/docs.** README described only upstream kickstart.
  - **DONE:** added a personal-fork note + link to `REFACTOR.md` at the top of the README; `init.lua` slimmed. (`lua/custom/plugins/init.lua` stays empty as the import entry point.)

---

## Suggested order of operations

1. **[DONE]** File manager decided (nvim-tree) and consolidated; losing configs removed.
2. **[DONE]** Quick correctness bugs: fixed `termguicolors` (enabled globally) and unignored/tracked `lazy-lock.json`.
3. **[DONE]** Consolidated duplicated plugin configs (gitsigns moved to a module with keymaps; redundant Terraform setup removed).
4. **[DONE]** Migrated LSP to native `vim.lsp.config` / `vim.lsp.enable` (mason-lspconfig v2 `automatic_enable`); dropped the `vim.deprecate` hack.
5. **[DONE]** Modularized `init.lua`: options/keymaps/autocmds moved into `lua/config/*`.
6. **[DONE]** Performance pass: lazy-loaded `vim-be-good` and the snacks `image` module.
7. **[DONE]** Fixed the CI guard/trigger and tidied the README; kept the 4 example plugin files as reference.

## Progress log

- 2026-12-06 — Consolidated the file manager on nvim-tree (`lua/custom/plugins/nvim-tree.lua`); removed `neo-tree` and the duplicate `kickstart/plugins/nvim-tree.lua`. Adapted to the new nvim-tree `on_attach` mapping API, disabled netrw, added directory auto-open, and moved tree keymaps to `<leader>n`.
- 2026-12-06 — Decided **not** to sync the fork with upstream; port upstream changes selectively if needed.
- 2026-12-06 — Quick correctness fixes: enabled `termguicolors` globally (`init.lua:114`) and removed the broken per-fugitive check; unignored and tracked `lazy-lock.json`.
- 2026-12-06 — Consolidated duplicates: moved gitsigns to `lua/custom/plugins/gitsigns.lua` with the recommended keymaps and deleted `kickstart/plugins/gitsigns.lua`; removed the redundant `terraformls.setup` override.
- 2026-12-06 — Modularized config: moved options/keymaps/autocmds to `lua/config/{options,keymaps,autocmds}.lua`; `init.lua` ~1077 → ~900 lines.
- 2026-12-06 — Performance: `vim-be-good` lazy via `:VimBeGood`; `snacks.nvim` lazy via `<leader>ip` (verified not loaded at startup).
- 2026-12-06 — CI/docs: stylua workflow now runs on push/PR (guard removed, `checkout@v4`); added a personal-fork note to the README. Repo passes `stylua --check`. Kept the 4 example plugin files as reference.
- 2026-12-06 — Migrated LSP to native `vim.lsp.config`/`vim.lsp.enable`: per-server configs deep-merge over nvim-lspconfig defaults, `'*'` carries cmp capabilities, mason-lspconfig v2 auto-enables only the listed servers. Removed the `lspconfig.setup` handler + `vim.deprecate` monkeypatch and fixed `client.supports_method` → `client:supports_method`. Verified lua_ls and gopls attach. Dropped gopls's unknown `gotmpl` filetype to clear the `:checkhealth lsp` warning.
- 2026-12-06 — Fixed Telescope preview error on Neovim 0.12: `telescope.nvim` `0.1.x` called the removed `nvim-treesitter.parsers.ft_to_lang`. Switched the spec to `branch = 'master'` (uses core `vim.treesitter.language.get_lang`/`vim.treesitter.start`) and updated `lazy-lock.json`. Smoke-tested the previewer highlighter.

## Verification after each step

- `nvim --headless "+Lazy! sync" +qa` (plugins resolve)
- `:checkhealth` (LSP / treesitter / mason)
- Confirm keymaps: `:Telescope keymaps` or `<leader>sk`
- Run `stylua --check .` locally before committing
