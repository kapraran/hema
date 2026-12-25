See `AGENTS.md` in this directory for the full project brief, environment setup (Blood + LLVM on Windows), architecture, performance constraints, API gotchas, and current progress.

Short version: build **Aima**, an ultrafast Sublime-Text-style editor in Blood at `C:\Users\nikos\dev\blood\aima`.
Goals: ms-level loading, no struggle on big files (virtualized single-node paint with `paint_text`, lazy lexing checkpoints), minimal highlighting for JS/Go/Markdown (no LSP), crimson blood effects. PERF PERF PERF.

PATH prefix for every shell call:
`$env:PATH = "$env:LOCALAPPDATA\Programs\Blood\bin;C:\Users\nikos\dev\blood\tools\llvm\LLVM\bin;$env:PATH"`
Reference checkout: `C:\Users\nikos\dev\blood\blood`.
