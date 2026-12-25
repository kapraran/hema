# Hema

A stupidly fast, native text editor for Windows, written in [Blood](https://github.com/anomalyco/blood).
Named after Greek *αίμα* (*aíma*, blood).

**[Website](https://kapraran.github.io/hema/)**

![Hema editing Blood source files in split panes](docs/hema.png)

> Early version, on a pre-alpha language. Keep backups of anything you care about.

## Features

- Split panes (up to 3 side-by-side columns)
- Goto anything (`.gitignore`-aware, ranked fuzzy scoring), goto symbol, jump to definition (`F12`), navigation history (`Alt+Left` / `Alt+Right`), and a command palette
- Code folding (brace, indent, and Markdown heading spans) with gutter fold toggles
- Multiple cursors (`Ctrl+D`, `Alt+F3` select all, `Alt+drag` box selection), join lines, and indent guides
- Find and replace with exact case (`Alt+C`), whole word (`Alt+W`), regex (`Alt+R`), in-selection (`Alt+L`), by key or by click, find in files, and replace in files (`Ctrl+Shift+H`)
- Git branch in the status bar, live diff gutter markers (added / modified / deleted), and hunk navigation (`Alt+F5`)
- Folder tree with preview tabs, reopen closed tab (`Ctrl+Shift+T`), tabs that scroll when there are many, and a minimap that marks the caret and matches (a scroll bar takes its place when it is off)
- Reads `.editorconfig`, and otherwise keeps to the indentation a file already uses
- Settings in a JSONC file (`%USERPROFILE%\.hema.json`) — live changes like zoom, theme, sidebar, minimap, and word wrap persist automatically
- Binary, oversized (>64 MB), or unreadable files open a clean placeholder tab with buttons to open in the default app, choose an app, or reveal in Explorer
- Highlighting for JS, Go, Markdown and many more (no LSP)
- 16 colour schemes
- Open files follow changes on disk; unsaved edits are never replaced

## Speed

Medians from `blood bench` (`-O3`) on one desktop PC, tested on a **5 MB (60,000-line) JavaScript file** and a **5,000-file workspace**. Disk and GPU time are not included. A 144 Hz frame budget is **6.9 ms**.

### Editor

| Benchmark | Median | Notes |
|---|---|---|
| SIMD search across 5 MB (miss) | **57 µs** | ~87 GB/s effective scan |
| Full frame (Markdown + tabs + 60-row sidebar) | **57 µs** | |
| Scroll frame on 5 MB file | **0.17 ms** | 40× under 144 Hz budget |
| Open command palette / find / goto / menu / tab | **0.18 ms** | key press to full frame |
| Fuzzy-filter 5,000 files in Goto Anything + draw | **0.26 ms** | |
| Frame on minified JS (3,600-byte lines) | **0.41 ms** | |
| Scan & open Goto Symbol on 60,000 lines | **0.63 ms** | |
| Type + backspace in the middle of 5 MB file | **1.20 ms** | |
| Open & line-index 5 MB (60,000 lines) | **2.33 ms** | |

### Headless Agent CLI (`hema`)

| Benchmark | Median | Notes |
|---|---|---|
| Emit 200 hash-anchored lines (`read`) | **17 µs** | 2-char FNV-1a line hashes |
| SIMD search across 5 MB, no match (`find`) | **57 µs** | zero lexing on non-matching files |
| Outline 60,000 lines with symbol ranges (`outline`) | **1.78 ms** | brace / indent / Markdown spans |
| Lexer-filtered `--code` hit on line 59,999 (`find --code`) | **0.61 ms** | zero-copy SIMD, skips comments & strings, adds enclosing symbol |

## Agent CLI

`build.ps1` emits `hema.exe` (GUI, no console flash) alongside `hema.com` (the same native binary in console subsystem — Windows `PATHEXT` prefers `.com` in terminals, so you just type `hema` for everything):

```powershell
hema map --budget 800
hema outline editor/doc.blood
hema read editor/doc.blood@new_doc README.md#Speed
hema find "scan_from" --code --limit 20
hema edit file.blood --replace 42:k0..45:8r --text "    return 0"
```

- `outline` & `map` — symbol signatures with `[Lstart-Lend]` ranges; `map --budget N` caps output to an approximate token budget
- `read` — batch symbol/range slices (`file:lo-hi`, `file@sym`, `file#heading`) with `L:HH|` hashlines, `--no-comments`, and minified-line clamping
- `find` — lexer-aware SIMD search (`--code`, `--defs`, `--no-comments`, `--no-strings`) grouped by file and enclosing symbol
- `edit` — hash-anchored single edits or `--batch` atomic multi-file patches from stdin; validates every hash before touching disk and applies `.editorconfig` rules on save

## Build

You need Windows, [Blood](https://github.com/anomalyco/blood) 0.0.22, LLVM, and the Visual Studio Build Tools with a
Windows SDK. `blood` and LLVM's `bin` folder must be on your `PATH`.

```powershell
git clone https://github.com/kapraran/hema
cd hema
.\build.ps1
.\hema [file]   # GUI editor
.\hema help     # headless CLI
```

## Shortcuts

| Keys | Action |
|---|---|
| `Ctrl+P` | Goto anything |
| `Ctrl+R` | Goto symbol |
| `Ctrl+G` | Goto line |
| `F12` | Go to definition (zero-LSP) |
| `Alt+Left` / `Alt+Right` | Navigate back / forward |
| `Ctrl+Shift+P` | Command palette |
| `Ctrl+\` / `Ctrl+Shift+\` | Split right (up to 3 panes) / close split pane |
| `Ctrl+1` / `2` / `3` | Focus split pane 1 / 2 / 3 |
| `Ctrl+Shift+[` / `]` | Fold / unfold block (or click gutter) |
| `Ctrl+D` / `Alt+F3` | Add next occurrence / select all occurrences |
| `Ctrl+click`, `Ctrl+Alt+Up` / `Down`, `Alt+drag` | Add cursor / column box selection |
| `Ctrl+J` | Join lines |
| `Ctrl+Shift+T` | Reopen closed tab |
| `Ctrl+F` / `Ctrl+H` | Find / replace (`Alt+C` case, `Alt+W` word, `Alt+R` regex, `Alt+L` in selection) |
| `F3` / `Shift+F3` | Next / previous match |
| `Enter` / `Ctrl+Enter` | While replacing: this match / all of them |
| `Ctrl+Shift+F` / `Ctrl+Shift+H` | Find in files / replace in files |
| `Alt+F5` / `Shift+Alt+F5` | Next / previous Git change |
| `Ctrl+O` / `Ctrl+Shift+O` | Open file / folder |
| `Ctrl+B` | Toggle the side bar |
| `Ctrl+/` | Toggle comment |

## Settings

Run "Preferences: Settings" from the command palette. It opens `%USERPROFILE%\.hema.json`, and saving it applies it.
Comments and trailing commas are fine. Interactive changes (zoom, theme, sidebar, minimap, word wrap, view toggles) patch only the changed key in `.hema.json` and leave everything else untouched.

```jsonc
{
  "ui.theme": "Blood",
  "ui.sidebar": true,
  "ui.minimap": true,
  "ui.lineNumbers": true,
  "ui.indentGuides": true,
  "ui.highlightLine": true,
  "ui.gitGutter": true,
  "ui.previewTabs": true,
  "ui.restoreSession": true,

  "editor.fontSize": 13,
  "editor.lineHeight": 1.54,
  "editor.indent": "auto",       // "auto" | "spaces" | "tabs"
  "editor.indentSize": 4,
  "editor.wordWrap": false,
  "editor.autoPairs": true,
  "editor.matchBrackets": true,
  "editor.trimWhitespace": false,
  "editor.finalNewline": false,
  "editor.scrollSpeed": 3
}
```

Indentation comes from `.editorconfig` first, then `editor.indent` (`"auto"` inspects the file and falls back to spaces of `editor.indentSize`; `"spaces"` or `"tabs"` forces it). From `.editorconfig`, Hema uses `indent_style`, `indent_size`, `tab_width`, `end_of_line`, `trim_trailing_whitespace` and `insert_final_newline`.

## Development

```powershell
blood check
blood lint
blood test
blood bench
```

[AGENTS.md](AGENTS.md) covers the layout, the performance rules and what to watch for in Blood. Commits follow
[Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/).

## Licence

[MIT](LICENSE). The website's fonts in `docs/fonts` are under the SIL Open Font License.
