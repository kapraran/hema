# Aima

A stupidly fast, native text editor for Windows, written in [Blood](https://github.com/anomalyco/blood).

**[Website](https://kapraran.github.io/aima/)**

![Aima editing a Blood source file](docs/aima.png)

> Early version, on a pre-alpha language. Keep backups of anything you care about.

## Features

- Goto anything, goto symbol and a command palette
- Multiple cursors, find and replace, find in files
- Folder tree, tabs and minimap
- Highlighting for JS, Go, Markdown and many more (no LSP)
- 16 colour schemes
- Open files follow changes on disk; unsaved edits are never replaced

## Speed

Medians from `blood bench` on one desktop PC, with a 60,000-line JavaScript file. Disk and GPU time are not included.

| | |
|---|---|
| Index the file | 2.3 ms |
| Lay out a frame while scrolling | 0.35 ms |
| Search all of it for text that isn't there | 0.06 ms |

## Build

You need Windows, [Blood](https://github.com/anomalyco/blood) 0.0.22, LLVM, and the Visual Studio Build Tools with a
Windows SDK. `blood` and LLVM's `bin` folder must be on your `PATH`.

```powershell
git clone https://github.com/kapraran/aima
cd aima
.\build.ps1
.\aima.exe [file]
```

## Shortcuts

| Keys | Action |
|---|---|
| `Ctrl+P` | Goto anything |
| `Ctrl+R` | Goto symbol |
| `Ctrl+G` | Goto line |
| `Ctrl+Shift+P` | Command palette |
| `Ctrl+D` | Select word, then add the next occurrence |
| `Ctrl+F` / `Ctrl+H` | Find / replace all |
| `Ctrl+Shift+F` | Find in files |
| `Ctrl+O` / `Ctrl+Shift+O` | Open file / folder |
| `Ctrl+B` | Toggle the side bar |
| `Ctrl+/` | Toggle comment |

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
