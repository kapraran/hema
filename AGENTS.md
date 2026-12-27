# Hema — project context (agent handoff)

This is a Blood package (`package.blood` + `.blood` files).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).

## What we are building (user goals, 2026-12-25)

A simple, ultrafast Sublime Text alternative written in **Blood** (https://github.com/anomalyco/blood):

- Open Markdown and programming-language files (at minimum **JS, Go, Markdown**; others via first-party `pkg/syntax`).
- Minimal syntax highlighting, built-in `blood lsp` + configurable `lsp.servers` (hover, definition, completion, diagnostics, inline diagnostic messages, minimap error marks, split error/warning counts).
- **Millisecond-level loading** and no struggle on big files (virtualized rendering, lazy lexing, no per-line widgets).
- A quiet, modern look: near-black neutrals, with crimson kept for what needs the eye (see Look). **No dripping or blood-drop decorations**: the user asked for
  them to be removed.
- Theme of the project: **PERF PERF PERF**. Every change should preserve O(visible) draw cost and fast open/scroll.
- User is impatient: ship working, visible progress fast; avoid long detours.

Package name `hema`, entry `hema.main` (named after Greek *αίμα*, blood).

## Environment (Windows 10/11 x64, PowerShell 5.1, no pwsh)

Every shell call needs this PATH prefix:

```powershell
$env:PATH = "$env:LOCALAPPDATA\Programs\Blood\bin;C:\Users\nikos\dev\blood\tools\llvm\LLVM\bin;$env:PATH"
```

- **Blood 0.0.23** installed at `%LOCALAPPDATA%\Programs\Blood\bin\blood.exe` (not in the user PATH).
- **LLVM 23.1.7** extracted (no admin install) to `C:\Users\nikos\dev\blood\tools\llvm\LLVM\bin`.
- Visual Studio Build Tools 18 + Windows SDK 10.0.26100; `blood build` finds them itself.
- **Blood source checkout** (reference only): `C:\Users\nikos\dev\blood\blood`. Useful reads: `pkg/ui/view.blood`,
  `pkg/ui/app/runner.blood`, `pkg/ui/app/sinks.blood`, `pkg/syntax/syntax.blood`, `skills/blood/SKILL.md`.

Commands (from the project dir):

```powershell
blood check
blood test
blood lint
blood bench                                   # frame, open, edit, find and lexer costs
blood bench --save before.bench               # then later: blood bench --compare before.bench
.\build.ps1                                   # release hema.exe (GUI) + hema.com (console CLI; PATHEXT prefers .com in terminals)
.\build.ps1 -Installer                        # also dist\hema-<version>-setup.exe (NSIS); -Sign uses HEMA_CERT_FILE/HEMA_CERT_PASS
.\hema [file]
.\hema <outline|map|read|find|edit> ...
```

`build.ps1` fails with "native link failed ... errno 13" while `hema.exe` is running: close the window first, or
pass `-Out other.exe`.

## Layout

Every file is `namespace hema`; folders are only for people. `*_tests.blood` sit next to what they test.

| Where | What |
|---|---|
| `main.blood` | `main`, the window loop, the window title |
| `app/` | `state` (State, Msg, sizes), `update` (the only place messages change state), `keys`, `tabs` (and discard confirmation), `panes`, `grid` (how panes are nested and sized), `drag` (dragging tabs), `palette`, `scroll`, `layout` (geometry, word wrap), `settings` (`.hema.json`, applying `.editorconfig` to tabs), `files` (`load_start`; `perform`: disk, clipboard, window), `session`, `disk` (tabs follow their files), `folder` (open folder, tree), `sidefield` (the sidebar's text fields), `changes` (Git in the sidebar), `hunt` (find in files), `browse` (Open/Save As picker), `pictures` (loads those of a Markdown preview, and the thread that decodes them), `choose` (status bar pickers), `menu`, `term` (terminal tabs), `console` (the shell behind one, and its thread), `watch` (Win32: folder watch, right button, Explorer), `snap` (no fade-in, title bar colours, window icon), `frame` (the window without a title bar: dragging, window buttons, dropped files) |
| `editor/` | `doc` (text, line index, lex checkpoints), `edit`, `cursors`, `editorconfig` (rules, globs, found indentation, tidying on save), `find`, `symbols`, `complete`, `pictures` (the pictures and HTML tags in Markdown) |
| `cli/` | `cli` (headless dispatcher), `hash` (2-char base32 FNV-1a hashlines, workspace walker), `outline` (`outline`, token-budgeted `map`), `read` (batch symbol/range hashline reader), `find` (lexer-aware SIMD search), `edit` (hash-anchored atomic single/batch patches) |
| `lang/` | `highlight` (Lang, lex_line, Go and Markdown), `scanners` (other languages) |
| `view/` | `draw` (layout and input), `paint` (primitives), `code` (editor and welcome), `tabs` (the top bar), `term` (a terminal's screen), `menu`, `sidebar`, `minimap`, `status`, `prompt`, `rich` (table and hex views), `markdown` (the wrapped preview), `wordmark` (the "hema" lettering, a tinted picture), `theme` (schemes and derived tones) |
| `installer/` | `hema.nsi` (per-user NSIS installer), `path.ps1` (safe long-PATH add/remove helper) |
| `.github/` | CI and release workflows; `actions/setup` installs Blood 0.0.23, LLVM and NSIS |
| `docs/` | the public website: `index.html` (features, benchmarks), `guide.html` (shortcuts, settings, CLI, build), `style.css` for both |
| `assets/` | `hema.ico`, and `make-icon.ps1` which draws it (a Greek alpha) and copies it to `docs/`; `build.ps1` puts it in the exe |
| `bench/` | `bench_tests` |

## Look

- Chrome tones (`hovered`, `raised`, `panel`, `picked`, `seam`, `edge`, `soft`, `dimmed`, `faint`, and the fills `marked`
  for matches and `paired` for brackets, in `view/theme`) are mixed from
  each scheme's own background and text. Don't add chrome colours per scheme, or fixed reds: the accent is for the caret,
  unsaved work, matches and (mixed down) the outline of the active tab; solid red (`ALARM_RED`) is for warnings only.
  Two exceptions: the α icon that opens the menu, and the window's close button under the pointer.
- One 38 px top bar is the title bar too. Over the sidebar: the icon, the folder's name (recent folders) and the button
  that hides the sidebar. Over each pane at the top: that pane's tabs, so a split to the right adds no second row. At
  the end: the window buttons. The menu titles take the tabs' place while a menu is open. A pane below another has its
  own tab strip at its top.
- Panes nest both ways, six at most. `Grid` in `app/grid` is a flat tree in fixed arrays: copying it allocates nothing.
  A share of 0 means never sized, so those panes stay equal. Dragging a line (`State.seam`) resizes the two sides of it;
  terminals are refitted and the session saved on release. A double click makes that row or column equal again.
- Tabs are as wide as their names (`tab_natural`, `TAB_LEAST` to `TAB_W`). When they don't fit the longest give way
  first, down to `TAB_MIN`; past that the strip scrolls (wheel, or the "+N" button). `bar` in `app/layout` works out
  a pane's `Strip` from the current tab, `first` and `seen`, for clicks and paint alike; `settle_tabs` stores it after
  each message. Widths come from letter widths, since `update` has no renderer to ask.
- The sidebar is `side_wide` (`ui.sidebarWidth`), dragged by its edge and clamped by `side_fit`. Terminals are refitted
  and the setting is written once, on release.
- What the sidebar shows is picked by the icons at the start of the status bar (`paint_views` in `view/status`), where
  later views go too. The top bar over it has one button for the view: `+` for files, `…` for Git.
- The sidebar's fields (`app/sidefield`: commit message, search, name of a file) are typed in where they stand, never in
  the palette. `typing_in` says which one has the keyboard.
- A question about a row stands on that row (`git_ask_at`) and goes away with it. Only questions without a row take the
  status bar.
- The renderer draws all text of a node above all its fills. A fill over a row does not hide its text: leave the row out.
- The minimap marks matches with a plain scan of the lines it shows. Regex matches aren't marked: that would be too slow.
- Interface text is the sans face and goes through `label`, `label_mid` or `label_end`, which centre it. `PaintText.pin_y`
  centres in the whole node, not in the text's box.
- Two installed faces are registered in `add_fonts`: `FACE_ICON` (Segoe MDL2 Assets) and `FACE_MONO_BOLD`.
- Markdown markers are not dimmed: one extra text run each made a dense Markdown frame 20% slower.

## How it stays fast

- **One node paints each region** (`v.paint_rect` / `v.paint_text`); no widgets per line. Only visible rows are walked.
- `paint_run` carries the column along a row and stops at the right edge. Never call `column()` from the line start
  once per token: that made a minified file take 146 ms a frame.
- Lex state is checkpointed every `STRIDE` lines; a frame lexes from the nearest checkpoint.
- The Markdown preview never measures the whole file. Its `top` counts source lines, with the fraction being how much of
  the first one is scrolled past; `scrolled` lays out the lines passed, `settle_preview` the last screenful. Breaks come
  from letter widths in `view/markdown`, since `update` has no renderer to ask.
- With word wrap, `top` still counts lines, not rows. `wrapped_end` measures up from the last line, one screenful at
  most, to find how far the text scrolls; the wheel, minimap and scroll bar all stop there (`doc_max_top`).
- The preview's pictures: `load_pics` ends each `perform`. `find_pics` runs once per text; only files near the screen are read.
  Their sizes are read before the frame, so text never jumps, and `pic_thread` decodes them. Only local files are
  opened (`pic_path`): a web address or `\\host` path would tell somebody the file was read. Pictures are child nodes,
  so they are added after everything painted on the pane.
- Fold arrows ask `can_fold` for each row on screen, which compares two indents. `fold_range_at` can walk 4000 lines:
  clicks only.
- Byte scans use `std.bytes.find`, `find_byte`, `find_byte2` (SIMD). Find jumps between copies of the query's rarest byte
  (`pivot`), not its first.
- Everything that opens (menus, palette, goto, find, tabs) shows in the next frame, with no transition. The `bench_open_*`
  benches time each from the key to its frame.
- No animations and no draw timers: an idle window draws nothing. Hover sends a message only when the zone changes.
  Dragging a tab too: `drop_at` runs on each move, but a frame is drawn only when the landing place changes, so no
  picture of the tab follows the pointer. `order_docs` keeps `docs` in the panes' order; it renumbers every tab index.
  The loop wakes every 250 ms to `lstat` open files and poll the folder watch; a message (and so a draw) is sent
  only when something differs.
- A terminal is a tab whose `Doc.term` is set; it has no text or path, so saving, session and recovery pass over it.
  Its shell is started, read and parsed (`vt`) on its own thread; the window only takes the lock to copy changed rows,
  and the reader lets go every `TERM_SLICE` bytes. Hidden terminals wake nobody. Without a terminal the loop does one
  comparison. A fork may borrow only what outlives its scope, hence the `starts` mailbox in `main`.
- The reader reads through a named pipe opened with `std.sys.Fs`: `read_some_max` gives its pool thread back while it
  waits. A plain `ReadFile` would hold one, and enough terminals would use up the pool.
- Longest known cost: `syntax.lex_line` is about 80 ns a byte, so a screen of 3600-byte lines takes about 6 ms.
  Caching spans for visible lines would be the next step if that matters.

## Launch: instant and without a flash (the user asked for this)

- `main` runs `load_start` before the window exists, so the first frame already holds the file. Don't move loading back
  into `.Init`: an empty welcome screen flashes up first.
- The window opens hidden, paints, then `revealed` shows it. `r.wake_now()` is required: a hidden window gets no
  events, and the first turn would otherwise sleep 2 s. `app/snap` turns off Windows' fade-in.
- Measured 2026-12-25 (RTX 5060): first paint ~340 ms, was ~460 ms. ~280 ms of it is Blood's GPU setup, mostly the
  driver creating the D3D12 device and queue (85-90% in a standalone harness); fonts, shaders and buffers are ~35 ms.
  Going much lower needs a change in how Hema runs (e.g. staying resident), not faster app code.
- Memory is ~54 MB, ~27 MB with software rendering (`BLOOD_UI_FORCE_WARP=1`), which is far too slow when maximized.
  The GPU renderer stays.

## Behaviour to keep

- Unsaved work is never dropped on one press. `State.armed` names what was warned about (a tab, or quitting); typing,
  any chord other than close/quit, and clicking elsewhere withdraw it. The window's X goes through `sh.on_close`.
- Saves are atomic (`write_file_atomic`, temp + durable rename), never a truncating write. Dirty tabs are snapshotted
  to `%LOCALAPPDATA%/hema/recovery.dat` after a 1.5 s typing pause (`app/recovery.blood`, driven from `main`'s loop so
  no redraw happens) and restored as dirty tabs on the next launch. A clean exit keeps only the untitled tabs in the
  snapshot: they are work in progress and part of the session (the user's wish), so quitting doesn't ask about them
  (`lost_on_quit`) unless `ui.restoreSession` is off or writing them failed. Closing an untitled tab still asks.
- Sidebar Delete asks nothing: it goes through the Recycle Bin (`SHFileOperationW`) and the status bar offers Undo.
  Replace in Files has its count on the button (`replace_can`), and passes over files left out of the results.
- One GUI window per user session: `app/instance.blood` holds a `Local\hema-gui-<hash>` mutex and passes second-launch
  paths through `%LOCALAPPDATA%/hema/requests/*.req`, polled on the same 200 ms tick. The first launch opens every
  command-line target (`State.start_open`). CLI commands dispatch before the mutex. A launch without targets still writes an
  empty request, so the running window comes to the front.
- `HEMA_VERSION` in `cli/cli.blood` must match `version` in `package.blood`; `build.ps1` checks both and reads the
  version from `package.blood` when building the installer. Tag releases `v<version>` to trigger `.github/workflows/release.yml`.
- The user's settings are `%USERPROFILE%\.hema.json`: JSON with comments and trailing commas (`plain_json` blanks them,
  keeping offsets). Keys are flat and dotted: `ui.` is the window around the text, `editor.` the text itself. No VS Code
  names like `workbench` (the user's rule). Choosing a theme rewrites only that value; the rest of the file is the
  user's. The old `.hema-theme` is still read when there is no settings file. Saving settings applies only what changed, so a zoom survives.
- Indentation: `.editorconfig`, then what the file does, then the settings (`fit_indent`). Both config files are read
  only when a file is opened, saved or changed on disk, never while drawing.
- Undo takes a word at a time (`Doc.run`). Each text has an id, and a tab is unsaved when its id is not the saved one:
  use `mark_saved`, don't set `dirty`.
- Inner drawing loops read the tab width and the text's bytes into locals first: looking them up per character cost 3%.
- The session is global (`app/session.blood`), as in Sublime Text: `%LOCALAPPDATA%/hema/sessions` holds `last-folder` and one
  `.tabs` file per folder. A launch without a folder argument reopens the last one; the folder Hema is started in is
  never used. With none to reopen, `State.no_folder` is set: `root` is the user's profile, but it is not listed, indexed
  or watched. It is saved when the tabs change (`session_signature`) and on exit. The old per-folder `.hema-session` is
  read only when a folder has no `.tabs` file yet. Split panes and their sizes are its last lines; `restore_panes` builds them once the
  untitled tabs are back. `session_signature` runs on every tick: keep it free of allocations.
- Language, indentation and line ending picked from the status bar (`app/choose`) belong to the tab and win over the file
  name, `.editorconfig` and settings. They are kept in the session, and in the snapshot for unsaved tabs (`picks_text`).
- The window's normal rectangle, maximized and fullscreen (F11, Blood's own) are in `sessions/window` (`app/place.blood`).
  At launch the hidden window is cloaked, put back, painted for two turns and then uncloaked, so it never jumps.
- To try the app without touching the user's settings or session, start it with another `USERPROFILE` and `LOCALAPPDATA`.
- The title bar is taken over in `app/frame` by a window hook (`hema_frame_proc`), not by changing the window's style:
  without `WS_CAPTION` snapping, maximizing and Blood's fullscreen break. `WM_NCCALCSIZE` gives its height to the
  editor and `WM_NCHITTEST` reports the free parts of the bar and the window buttons, so Windows itself drags, snaps
  and shows snap layouts. The hook has no state: `free_window` hands it the free parts, and it leaves what happened in
  window properties for `frame_mouse` and `take_dropped`. It runs for every message, so keep it to the few it handles.
- The empty bar after the tabs drags the window, and a double click there is a new file (the user's wish). Beside the
  folder's name a double click maximizes.
- Files dropped on the window open in the pane under them; a folder dropped alone is opened as the folder.
- "Blood" is scheme 0 and the default.
- A clean tab always shows the file as it is on disk. Unsaved edits are never replaced: the tab is flagged, and
  saving over someone else's change takes a second Ctrl+S.
- Hema is Blood only (the user's rule): no C or other language. Windows is reached through `extern service`.
- Blood's `ui.desktop` dialogs don't link with this SDK, so the pickers are Hema's own prompt box.
- Blood's Windows shell passes only the left mouse button to apps; `watch.right_press` reads the right one.

## Blood gotchas learned here

- `let mut` is removed: write `let x = ...`; locals are mutable until borrowed. `str`/`Vec` grow with `s.push(x)`.
- Parameters are read borrows: copy a `u64` into a local before changing it, or declare `mut x` and pass `mut x`.
- Folders inside the package keep the parent namespace with no manifest.
- `v.on_input` on containers: call after the container closes. A `Down` reply `.Send/.Take` captures the pointer and
  focuses the node. The editor's focus path is `ui.key("frame").child("root").child("body").child("code")`. A node under
  an open menu gets no keys, so `focus_keys` gives them to the menu's `veil`.
- Only `test "name" { }` blocks run. A `pub fn test_x()` compiles and never runs.
- Git: everything runs on `git_thread` and answers through `apply_git_done`. Status is asked for on save, on a change in
  the folder and after Hema's own commands, one question at a time. Change marks only shift while typing; `refresh_marks`
  works them out again from the loop.
- `ui.app.Runner` (not `ui.app.run`) is used so `.Init` can be sent once the window is open.
- `blood bench --compare` reports `CHECKSUM_MISMATCH` for benches returning their iteration count; that is only the
  iteration count changing, not a failure.
- Prefer file tools to write `.blood` files (PowerShell here-strings mangle `$` in Blood strings).

## Commits

Always use [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/): `type(optional scope): summary`,
for example `feat: add split view` or `fix(find): keep the caret in place`.

## Website & README

The README stays short: what Hema is, the main features, how to build. The detail lives on the site, once each:

- [docs/index.html](docs/index.html): features and benchmark numbers.
- [docs/guide.html](docs/guide.html): shortcuts, settings, Git, every CLI command, install and build.

Update them when user-facing features, CLI commands, settings or benchmark numbers change. Never name a specific release in
the README or on the site: link to `releases/latest`. Match the site's minimal, lowercase, no-fluff style.

## Finish gate

`blood check` + `blood lint` + `blood test` + `blood bench` + `.\build.ps1` (and update the site when user-facing features or benchmarks change).
