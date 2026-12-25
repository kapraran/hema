# Aima

A stupidly fast, native text editor for Windows, written in [Blood](https://github.com/anomalyco/blood).

**[Website](https://kapraran.github.io/aima/)**

![Aima editing a Blood source file](docs/aima.png)

> Early version, on a pre-alpha language. Keep backups of anything you care about.

## Features

- Goto anything, goto symbol and a command palette
- Multiple cursors, find and replace, find in files
- Folder tree, tabs and minimap
- Reads `.editorconfig`, and otherwise keeps to the indentation a file already uses
- Settings in a JSON file that allows comments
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

### Headless Agent CLI (`aima`)

| Benchmark | Median | Notes |
|---|---|---|
| Emit 200 hash-anchored lines (`read`) | **17 µs** | 2-char FNV-1a line hashes |
| SIMD search across 5 MB, no match (`find`) | **57 µs** | zero lexing on non-matching files |
| Outline 60,000 lines with symbol ranges (`outline`) | **1.78 ms** | brace / indent / Markdown spans |
| Lexer-filtered `--code` hit on line 59,999 (`find --code`) | **5.12 ms** | skips comments & strings, adds enclosing symbol |

## Agent CLI

`build.ps1` emits `aima.exe` (GUI, no console flash) alongside `aima.com` (the same native binary in console subsystem — Windows `PATHEXT` prefers `.com` in terminals, so you just type `aima` for everything):

```powershell
aima map --budget 800
aima outline editor/doc.blood
aima read editor/doc.blood@new_doc README.md#Speed
aima find "scan_from" --code --limit 20
aima edit file.blood --replace 42:k0..45:8r --text "    return 0"
```

- `outline` & `map` — symbol signatures with `[Lstart-Lend]` ranges; `map --budget N` caps output to an approximate token budget
- `read` — batch symbol/range slices (`file:lo-hi`, `file@sym`, `file#heading`) with `L:HH|` hashlines, `--no-comments`, and minified-line clamping
- `find` — lexer-aware SIMD search (`--code`, `--defs`, `--no-comments`, `--no-strings`) grouped by file and enclosing symbol
- `edit` — hash-anchored single edits or `--batch` atomic multi-file patches from stdin; validates every hash before touching disk and applies `.editorconfig` rules on save

## Build

You need Windows, [Blood](https://github.com/anomalyco/blood) 0.0.22, LLVM, and the Visual Studio Build Tools with a
Windows SDK. `blood` and LLVM's `bin` folder must be on your `PATH`.

```powershell
git clone https://github.com/kapraran/aima
cd aima
.\build.ps1
.\aima [file]   # GUI editor
.\aima help     # headless CLI
```

## Shortcuts

| Keys | Action |
|---|---|
| `Ctrl+P` | Goto anything |
| `Ctrl+R` | Goto symbol |
| `Ctrl+G` | Goto line |
| `Ctrl+Shift+P` | Command palette |
| `Ctrl+D` | Select word, then add the next occurrence |
| `Ctrl+click`, `Ctrl+Alt+Up` / `Down` | Add a cursor |
| `Ctrl+F` / `Ctrl+H` | Find / replace |
| `F3` / `Shift+F3` | Next / previous match |
| `Enter` / `Ctrl+Enter` | While replacing: this match / all of them |
| `Ctrl+Shift+F` | Find in files |
| `Ctrl+O` / `Ctrl+Shift+O` | Open file / folder |
| `Ctrl+B` | Toggle the side bar |
| `Ctrl+/` | Toggle comment |

## Settings

Run "Preferences: Settings" from the command palette. It opens `%USERPROFILE%\.aima.json`, and saving it applies it.
Comments and trailing commas are fine.

```jsonc
{
  "ui.theme": "Blood",
  "editor.fontSize": 13,
  "editor.tabSize": 4,
  "editor.insertSpaces": false,
  "editor.wordWrap": false,
  "ui.sidebar": true,
  "ui.minimap": true
}
```

Indentation comes from `.editorconfig` first, then from what the file already does, then from these settings. From
`.editorconfig`, Aima uses `indent_style`, `indent_size`, `tab_width`, `end_of_line`, `trim_trailing_whitespace` and
`insert_final_newline`.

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
