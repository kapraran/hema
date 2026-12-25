# Requirements

## 2026-12-26 — Vim mode (Release 1: daily driver)

Opt-in modal editing enabled via `"editor.vim": true` or **Preferences: Toggle Vim Mode** in the command palette. Release 1 covers Normal/Insert/Visual/Visual Line modes, motions, text objects, operators, registers (`"`, `0`, `_`, `+`, `*`), Insert-session undo folding and dot repeat, `/ ? n N * #` search with persistent highlight (`:noh`), and `:w :q :q! :wq :x :qa :wa :e :{line} :vsp :noh`, `ZZ`, `ZQ`, `gt`, `gT`, `gd`, and `Ctrl+W h/l/w/v/c`. See [VIM_PLAN.md](../VIM_PLAN.md).

## 2026-12-26 — Same file in more than one tab

Allow one file to be open in several tabs at once, including one tab editing the Markdown source and another in Markdown preview. Edits in one tab appear in its other tabs immediately, and saving clears all of them. See [README.md](../README.md).

## 2026-12-25 — User configuration for recent features

Expose the hardcoded choices behind the latest features in `.hema.json` (see the Settings section of [README.md](../README.md)):

- terminal shell and scrollback (`terminal.shell`, `terminal.scrollback`)
- separate window placement restore (`ui.restoreWindow`)
- sidebar width and Markdown preview width (`ui.sidebarWidth`, `ui.markdownWidth`)
- image upscale toggle (`ui.imageUpscale`)
- find defaults (`search.caseSensitive`, `search.wholeWord`, `search.regex`)
- file, indexing and git limits (`files.maxSizeMb`, `files.maxIndexedFiles`, `git.maxFileSizeKb`)
