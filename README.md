[![BloodPkg](https://bloodpkg.org/badge/kapraran/hema.svg)](https://bloodpkg.org/pkg/kapraran/hema/)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/logo-dark.png">
  <img src="docs/logo-light.png" alt="Hema: a white Greek alpha on crimson, and the name" height="72">
</picture>

A stupidly fast, native text editor and headless agent CLI for Windows, written in [Blood](https://github.com/anomalyco/blood).
Zero Electron, built-in `blood lsp` + configurable `lsp.servers`, ~54 MB RAM. Named after Greek *αίμα* (*aíma*, blood).

**[Download](https://github.com/kapraran/hema/releases/latest)** | **[Website](https://kapraran.github.io/hema/)** | **[Guide](https://kapraran.github.io/hema/guide.html)**

![Hema with Git in the sidebar, Blood source beside a Markdown preview, and a terminal along the bottom](docs/hema.png)

> Early version, on a pre-alpha language. Keep backups of anything you care about.

## What's in it

- **Fast on big files**: a 5 MB file opens in about 2 ms and scrolls at about 0.2 ms a frame ([all the numbers](https://kapraran.github.io/hema/#speed)).
- **Editing**: multiple cursors, folding, split panes, regex find and replace in files, optional Vim mode.
- **LSP & live feedback**: built-in `blood lsp` and configurable `lsp.servers` (hover, definition, completion, diagnostics), plus squiggly underlines, inline end-of-line diagnostics, minimap error marks, split error/warning counts, and local fallback. Highlights 30+ languages.
- **Git**: changes, stashes and commits in the sidebar, revert a change beside the text, see who changed a line and its history.
- **Terminal and viewers**: your shell in a tab, Markdown preview, diffs, tables, images and hex.
- **Agent CLI**: map, search, read and safely edit a repo from the terminal.

```powershell
hema map --budget 800
hema find "scan_from" --code --limit 20
hema read editor/doc.blood@new_doc
hema edit editor/doc.blood --replace 42:k0..45:8r --text "    return 0"
```

Shortcuts, settings and every command are in the [guide](https://kapraran.github.io/hema/guide.html).

## Build

Needs Windows x64, [Blood](https://github.com/anomalyco/blood) 0.0.23, LLVM, and the Visual Studio Build Tools with a Windows SDK.

```powershell
git clone https://github.com/kapraran/hema
cd hema
.\build.ps1
.\hema
```

[AGENTS.md](AGENTS.md) covers the code layout, performance rules and checks.

## Licence

[MIT](LICENSE). Website fonts in `docs/fonts` are under the SIL Open Font License.
