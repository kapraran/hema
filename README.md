<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/logo-dark.png">
  <img src="docs/logo-light.png" alt="Hema: a white Greek alpha on crimson, and the name" height="72">
</picture>

A stupidly fast, native text editor and headless agent CLI for Windows, written in [Blood](https://github.com/anomalyco/blood).
Zero Electron, zero LSPs, ~54 MB RAM. Named after Greek *αίμα* (*aíma*, blood).

**[Website](https://kapraran.github.io/hema/)**

![Hema with Blood source and a folded function on the left, and a Markdown preview on the right](docs/hema.png)

> Early version, on a pre-alpha language. Keep backups of anything you care about.

## Features

- **Split panes**: up to 3 side-by-side panes. Tabs sit in the shared top bar, which is the title bar. Preview tabs, drag to reorder or split, and reopen closed tabs.
- **One window**: CLI, Explorer and dropped files go to the running window; a dropped folder becomes the open folder.
- **Session**: reopens your last folder, tabs (untitled included), panes and window. Each folder keeps its own tabs.
- **Navigation**: Goto Anything, Goto Symbol, Open Recent, breadcrumbs, zero-LSP Jump to Definition, nav history and command palette.
- **Sidebar**: resizable folder tree, live watch, recent folders, new file/folder, rename, delete to Recycle Bin, copy path.
- **Editing**: multiple cursors, box selection, code folding, indent guides, join lines, auto-pairs, bracket matching, optional Vim mode (`editor.vim`). The same file can open in several tabs, kept in sync, so Markdown source and preview update each other live. Language, indentation and line ending from the status bar.
- **Search**: regex, whole word, case and in-selection; find and replace in files, with counts before writing.
- **Code help, no LSP**: suggestions while you type, a description when the pointer rests on a name, and problems (brackets, JSON, merge conflicts) listed from the status bar.
- **Git**: a Changes tab in the sidebar to stage, commit, push, pull and stash; change marks that open the old lines beside the text, with revert; who changed the line, at its end; line and file history. The branch in the status bar opens everything else. Git runs on its own thread, so typing never waits for it.
- **Languages**: 30+, no LSP. Blood, Rust, Go, JS/TS/JSX/TSX, Python, C/C++, Java, C#, Swift, Kotlin, Zig, Dart, PHP, Ruby, Lua, Shell, PowerShell, Batch, SQL, GraphQL, Protobuf, HTML/XML/SVG/Vue/Svelte/Astro, CSS/SCSS/Less, JSON/JSONC, YAML/TOML/INI, Markdown, Diff, Dockerfile, Makefile, CMake, Terraform/HCL.
- **Terminal**: `` Ctrl+` `` opens your shell in the open folder as a tab, on its own thread. `terminal.shell` picks pwsh, Windows PowerShell, cmd or a command line.
- **Viewers**: Markdown preview with images from the project (no web fetch, width via `ui.markdownWidth`), side-by-side tab diff (with inline highlights and hunk jumping), CSV/TSV table, images with zoom and optional upscale, hex view.
- **Files**: atomic saves, crash recovery, live reload on disk changes, placeholders for binary or oversized files (`files.maxSizeMb`).
- **Config**: 30 colour schemes, minimap, `.editorconfig`, JSONC settings in `%USERPROFILE%\.hema.json`.

## Agent CLI (`hema`)

`build.ps1` produces `hema.exe` (GUI, no console flash) and `hema.com` (the same native binary in console subsystem). Because Windows `PATHEXT` prefers `.com` in terminals, typing `hema` works for both GUI and CLI. CLI commands run without starting the GPU or a window.

Typical agent loop — **orient → locate → slice → patch**:

```powershell
hema map --budget 800                                    # repo symbol map within ~800 tokens
hema find "scan_from" --code --limit 20                  # SIMD search, skips comments & strings
hema read editor/doc.blood@new_doc README.md#Benchmarks  # exact symbol/section with L:HH| hashlines
hema edit editor/doc.blood --replace 42:k0..45:8r --text "    return 0"
```

### Commands

| Command | Purpose | Key flags |
|---|---|---|
| `hema open <file[:line[:col]]>...` | Open the GUI on one or more files, the first jumped to its line/column | |
| `hema --version` | Print the version | |
| `hema files [dir]` | Deterministic `.gitignore`-aware file list | `--ext a,b`, `--limit N`, `--no-ignore` |
| `hema stats [dir]` | Repo file, line, and byte totals by extension | `--ext a,b`, `--no-ignore` |
| `hema map [dir]` | Token-budgeted repository symbol overview | `--budget N`, `--ext a,b`, `--files`, `--no-ignore` |
| `hema outline <file>...` | Symbol signatures with `[Lstart-Lend]` ranges | |
| `hema read <spec>...` | Batch reader (`file`, `file:lo-hi`, `file@sym`, `file#heading`) outputting `L:HH\|` hashlines | `--raw`, `--no-comments`, `-C N`, `--max-line N` (default 400) |
| `hema find <query> [path...]` | Lexer-aware SIMD/regex search grouped by file & enclosing symbol | `--code`, `--defs`, `--no-comments`, `--no-strings`, `--exact`, `-r`/`--regex`, `-w`/`--word`, `-l`/`--files`, `-c`/`--count`, `--ext a,b`, `-C N`, `--no-ignore`, `--limit N` |
| `hema refs <symbol> [path...]` | Whole-word code references labelled `[def]` / `[ref]` | `--ext a,b`, `--limit N`, `--no-ignore` |
| `hema edit <file> <op>` | Hash-anchored single edit (`--replace`, `--after`, `--before`, `--delete L:HH[..L:HH]`, `--sym NAME`) | `--text STR`, `--stdin`, `--dry-run`, `--diff` |
| `hema edit --batch` | Atomic multi-file edit script from stdin | `--dry-run`, `--diff` |

### Why agents use it

- **Low token cost**: `map --budget` caps repo orientation; `read` slices exact symbols/headings, strips comments (`--no-comments`), and clamps minified lines (`--max-line`).
- **Noise-free search**: `find --code` skips comments and strings using the editor's lexer (zero lexing on non-matching files) and reports the enclosing symbol.
- **No stale or partial edits**: every line in `hema read` carries a 2-char base32 FNV-1a hash (`42:k0|`). `hema edit` validates every anchor across all files in memory before touching disk, preserves EOL style, and applies `.editorconfig` rules on save.

Batch script format for `hema edit --batch` (via stdin):

```text
=== path/to/file.blood
@replace 42:k0..45:8r
    return 0
@end
@after 10:a1
    let ready = true
@end
@delete 20:b2..22:c3
```

Directives: `@replace L:HH[..L:HH]`, `@after L:HH`, `@before L:HH`, `@sym NAME` (terminated by `@end`), and `@delete L:HH[..L:HH]`.

## Benchmarks

Medians from `blood bench` (`-O3`) on one desktop PC, tested on a **5 MB (60,000-line) JavaScript file** and a **synthetic list of 5,000 file paths**. Process start, disk and GPU time are not included. A 144 Hz frame budget is **6.9 ms**.

### Editor

| Benchmark | Median | Notes |
|---|---|---|
| SIMD search across 5 MB (miss) | **57 µs** | ~87 GB/s effective scan |
| Scroll frame in the Markdown preview | **49 µs** | 22,000 lines, long paragraphs wrapped |
| Full frame of a terminal of coloured text | **76 µs** | |
| Full frame (Markdown + tabs + 60-row sidebar) | **63 µs** | |
| Scroll frame on 5 MB file | **0.17 ms** | 40× under 144 Hz budget |
| Open command palette / find / goto / menu / tab | **0.18 ms** | key press to full frame |
| Fuzzy-filter 5,000 paths in Goto Anything + draw | **0.26 ms** | |
| Frame on minified JS (3,600-byte lines) | **0.41 ms** | |
| Scan & open Goto Symbol on 60,000 lines | **0.63 ms** | |
| Type + backspace in the middle of 5 MB file | **1.20 ms** | |
| Open & line-index 5 MB (60,000 lines) | **2.33 ms** | |

### Headless CLI (`hema`)

| Benchmark | Median | Notes |
|---|---|---|
| Emit 200 hash-anchored lines (`read`) | **17 µs** | 2-char FNV-1a line hashes |
| SIMD search across 5 MB, no match (`find`) | **57 µs** | zero lexing on non-matching files |
| Lexer-filtered `--code` hit on line 59,999 (`find --code`) | **0.61 ms** | zero-copy SIMD, skips comments & strings, adds enclosing symbol |
| Outline 60,000 lines with symbol ranges (`outline`) | **1.78 ms** | brace / indent / Markdown spans |

## Install

There is no release yet, so [build it](#build) for now. Installers will be on [Releases](https://github.com/kapraran/hema/releases) as `hema-<version>-setup.exe`.

Setup runs per user into `%LOCALAPPDATA%\Programs\Hema` with no administrator rights, adds `hema` to the user `PATH`, registers "Open with Hema" file and folder context menus, adds Hema to Windows' "Open with" list, creates a Start Menu shortcut, and includes an uninstaller. Settings and recovery data are left alone on uninstall.

## Build

Requires Windows x64, [Blood](https://github.com/anomalyco/blood) 0.0.23, LLVM, and Visual Studio Build Tools with a Windows SDK (`blood` and LLVM's `bin` directory on `PATH`). Building the installer also needs NSIS 3 (`makensis` on `PATH`).

```powershell
git clone https://github.com/kapraran/hema
cd hema
.\build.ps1             # hema.exe (GUI) + hema.com (CLI)
.\build.ps1 -Installer  # also dist\hema-<version>-setup.exe
.\hema [file...]        # GUI editor
.\hema help             # headless CLI
```

`-Sign` signs `hema.exe`, `hema.com` and the installer with `HEMA_CERT_FILE` (PFX) and `HEMA_CERT_PASS`; the release workflow signs when `WINDOWS_CERT_PFX` and `WINDOWS_CERT_PASS` secrets are set. CI runs check, tests, bench, build and packaging on every push and PR.

## Shortcuts

| Keys | Action |
|---|---|
| `Ctrl+P` / `Ctrl+R` / `Ctrl+G` | Goto anything / goto symbol / goto line |
| `Ctrl+Shift+R` | Open recent files and folders |
| `Ctrl+Shift+M` | Toggle Markdown preview |
| `F12`, `Ctrl+click` | Go to definition (zero-LSP) |
| `Alt+Left` / `Alt+Right` | Navigate back / forward |
| `Ctrl+Shift+P` | Command palette |
| `` Ctrl+` `` | New terminal tab |
| `Ctrl+\` / `Ctrl+Shift+\` | Split right (up to 3 panes) / close split pane |
| `Ctrl+1` / `2` / `3` | Focus split pane 1 / 2 / 3 |
| `Ctrl+Shift+[` / `]` | Fold / unfold block (or click gutter) |
| `Ctrl+D` / `Alt+F3` | Add next occurrence / select all occurrences |
| `Ctrl+Shift+click`, `Ctrl+Alt+Up` / `Down`, `Alt+drag` | Add cursor / column box selection |
| `Ctrl+J` / `Ctrl+/` | Join lines / toggle comment |
| `Ctrl+L` / `Ctrl+Shift+D` | Select line / duplicate |
| `Ctrl+Shift+Up` / `Down` | Move lines up / down |
| `Ctrl+N`, double-click empty tab bar or welcome screen | New untitled tab |
| `Ctrl+Shift+T` | Reopen closed tab |
| `Ctrl+F` / `Ctrl+H` | Find / replace (`Alt+C` case, `Alt+W` word, `Alt+R` regex, `Alt+L` in selection) |
| `F3` / `Shift+F3` | Next / previous match |
| `Enter` / `Ctrl+Enter` | While replacing: this match / all matches |
| `Ctrl+Shift+F` / `Ctrl+Shift+H` | Find in files / replace in files |
| `Ctrl+Space` | Suggest (`Tab` takes it, `Enter` starts a new line until you pick with the arrows) |
| `Alt+H` | Describe the name at the caret |
| `F8` / `Shift+F8` | Next / previous problem |
| `Ctrl+Shift+G` / `Ctrl+Alt+G` | Changes in the sidebar / all Git commands |
| `Alt+F5` / `Shift+Alt+F5` | Next / previous change |
| `Alt+G` / `Alt+Shift+H` | Who changed this line / line history |
| `Alt+B` | Show or hide who changed the line |
| `Ctrl+=` / `Ctrl+-` / `Ctrl+0` | Zoom in / out / reset (text & images) |
| `Ctrl+O` / `Ctrl+Shift+O` | Open file / folder |
| `Ctrl+B` / `F11` | Toggle sidebar / fullscreen |

## Settings

Run **Preferences: Settings** from the command palette to edit `%USERPROFILE%\.hema.json` (JSONC — comments and trailing commas supported). Saving applies only changed keys; interactive toggles (zoom, theme, sidebar, minimap, word wrap) patch only that key in place.

```jsonc
{
  "ui.theme": "Blood",
  "ui.sidebar": true,
  "ui.sidebarWidth": 230,        // 160 to 480
  "ui.minimap": true,
  "ui.lineNumbers": true,
  "ui.indentGuides": true,
  "ui.highlightLine": true,
  "ui.gitGutter": true,
  "ui.previewTabs": true,
  "ui.restoreSession": true,
  "ui.restoreWindow": true,
  "ui.markdownWidth": 860,        // 0 fills the pane
  "ui.imageUpscale": false,

  "editor.fontSize": 13,
  "editor.lineHeight": 1.54,
  "editor.indent": "auto",       // "auto" | "spaces" | "tabs"
  "editor.indentSize": 4,
  "editor.wordWrap": false,
  "editor.autoPairs": true,
  "editor.matchBrackets": true,
  "editor.trimWhitespace": false,
  "editor.finalNewline": false,
  "editor.scrollSpeed": 3,
  "editor.diagnostics": true,     // problems
  "editor.highlightWord": true,
  "editor.gitBlame": true,        // who changed the line

  "files.maxSizeMb": 64,
  "files.maxIndexedFiles": 4000,
  "git.maxFileSizeKb": 512,
  "git.historyLimit": 100,
  "git.timeoutMs": 3000,

  "search.caseSensitive": false,
  "search.wholeWord": false,
  "search.regex": false,

  "terminal.shell": "auto",       // "auto" | "pwsh" | "powershell" | "cmd" | any command line
  "terminal.scrollback": 10000
}
```

What you pick in the status bar wins for that tab. Otherwise indentation follows `.editorconfig` first (`indent_style`, `indent_size`, `tab_width`, `end_of_line`, `trim_trailing_whitespace`, `insert_final_newline`), then `editor.indent` (`"auto"` detects from the file, falling back to `editor.indentSize` spaces). `search.*` seeds Find's toggles at launch; changing them later in the find box does not rewrite the file. `terminal.shell` and `terminal.scrollback` apply to new terminal tabs.

## Development

```powershell
blood check
blood lint
blood test
blood bench
```

See [AGENTS.md](AGENTS.md) for codebase layout, performance invariants, and Blood notes. Commits follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/).

## Licence

[MIT](LICENSE). Website fonts in `docs/fonts` are under the SIL Open Font License.
