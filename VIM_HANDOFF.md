# Vim mode handoff

Snapshot taken 2026-12-26 while the tree was mid-release-1. `VIM_PLAN.md` is still the design
authority; this file records exactly what exists, what is missing, and the integration decisions
that are easy to get wrong.

## Current state

- Branch head: `05539a6 perf(find): speed up backward and regex search`.
- Release 0 (groundwork) is committed in that head. Its benches and `VIM_PLAN.md` are part of it.
- Release 1 was only started. The working tree has two **untracked** files:
  - `editor/vim.blood` (283 lines)
  - `editor/vim_motion.blood` (696 lines)
- `blood check` passes with those files present, but nothing references them yet. They are dead
  code until the integration files exist.
- No release-1 commit exists. No tests, benches, settings, paint, status, or docs changes exist
  for Vim mode.

Do not treat "compiles" as "works". The engine has useful pure code and several missing key/state
details listed below.

## What release 0 landed

In `05539a6`:

- `editor/find.blood`: `scan_back` with the SIMD scanner; regex class-start skipping.
- `bracket_match(t, at, reach)` split out of `bracket_pair`; paint still uses the short reach.
- `app/nav.blood`: Back/Forward restore the column.
- Benches for backward search and a regex miss, plus `VIM_PLAN.md`.

## What exists in the two untracked files

### `editor/vim.blood`

State and grammar only; no window, disk, or clipboard calls.

- `VimMode`: `Normal`, `Insert`, `Chars`, `Rows` (Block is release 2).
- `Await`: `Command`, `Second(u8)`, `Letter`, `Object(u8)`, `Register`, `InsertRegister`.
- `VimOp`: `Nothing`, `Delete`, `Change`, `Yank`, `Right`, `Left`, `Lower`, `Upper`, `Swap`,
  `Comment`.
- `VimCmd`: operator, first key (`pre`), second key, `arg`, count, `counted`, register.
- `VimReg`: `text` with `\n` line endings, plus `rows: bool`.
- `Vim` already carries fields for:
  - mode/pending command/counts and `j`/`k` goal column
  - last `f/F/t/T` target
  - unnamed/yanked registers, clipboard text, and `clip_cmd`
  - dot repeat (`dot`, `dot_text`, `dot_span`, `repeating`)
  - Insert session (`vid`, `base`, `ins_at`, `times`, `opened`, `indented`, `many`, `left_at`)
  - `gv` state, selection/text observation (`seen_*`, `found`)
  - search (`pat`, `pat_opts`, `pat_back`, `lit`, `from*`), histories (`said`, `asked`, `hist`)
  - `closing` for `:wq`, and ids
- Implemented helpers:
  - `is_visual`, `vim_reset`, `vim_pending`, `latin_key` (Greek layout mapping for commands)
  - `ready`, `take_op`, `vim_feed`
  - `pending_keys` (status text), `mode_label`
- `vim_feed` currently understands counts, `" 0 _ + *` registers, operators, doubled operators,
  `g`/`z`/`Z` prefixes, objects after `i`/`a`, `f/F/t/T/r` awaiting a letter.
- **Missing from this file for release 1:**
  - no command-line state (`line_on`, `line_kind`, `line`, command-line cursor/history editing)
  - no `undo_from` field for folding an Insert session
  - no named/arrow/Page keys or Ctrl-chord codes; `vim_feed` rejects `key >= 128` after mapping
  - no `s`/`S`/`D`/`C`/`Y`/`x`/`X`/`~`/`J`/`gJ`/`p`/`P`/`.`/`u` special-casing (some can be
    plain `ready` keys handled by the app, but `vim_feed` must stop treating their second keys as
    grammar where Vim does not)
  - no `Ctrl+W` waiting state, despite `PRE_WINDOW`/`PRE_CTRL` constants existing
  - `pending_keys` and comments around `PRE_WINDOW` are partly scaffold-level
  - `VimCmd` has no place for block mode (release 2)

### `editor/vim_motion.blood`

Pure motion/text-object implementation, written to match Vim 9.1 rules.

- Word classes and Vim word motions: `class_at`, `w/W`, `b/B`, `e/E`, `ge/gE`.
- Character rules: `on_char`, `at_eol`, `at_bol`, `last_char`, `first_text`, `cell_end`,
  `cell_at`, `row_from` (folds count as one visible row).
- Motions in `vim_motion(d, v, c, at)`:
  - doubled operator (`PRE_TWICE`) gives linewise ranges
  - `g` prefix: `gg`, `g_`, `ge/gE`
  - `h l` and Backspace/Space, `j k + - _`, Enter, `0 ^ | $`, `G`
  - `w W e E b B`, `{ }`, `f F t T ; ,`, `%`
- Text objects in `vim_object(d, c, at, anchor, rows)`:
  - `iw aw iW aW`
  - quotes `" ' \``
  - blocks `() b`, `{} B`, `[]`, `<>`
  - paragraphs `ip ap`
- `Move { from, to, how }`, where `Reach` is `Before` (exclusive), `Through` (inclusive), or
  `Rows` (linewise).
- `$` uses `WANT_END` to keep `j/k` at line ends across short lines.
- Not in this file (do in `app/vim` or extend it):
  - arrow keys, Home/End/PageUp/PageDown
  - `H M L` (need window height)
  - `gj gk` (wrapped rows)
  - search-driven motions (`n N * #`)
  - `vim_motion` returns `Option<Move>` only; it never mutates a `Doc`

## Integration points that must be wired

### Input routing

- Text arrives as `Msg.Typed(str)`; `app/update.blood:94` currently sends it straight to
  `type_query`, terminal input, or `type_text_paired`.
- Non-text keys arrive as `Msg.Key(ui.KeyIn, ui.Mods)` through `app/keys.blood:key_press` at
  line 211. `view/draw.blood:263-264` converts `.Key`/`.Text` events to those messages.
- `Typed` can contain several characters. Walk Unicode scalars (use `next_char`/`std.text.scalar_at`,
  not bytes) and if one character enters Insert, insert the rest of that typed chunk as text.
- In Insert, only claim what Vim needs (`Esc`, Ctrl combos, `Ctrl+R`, `Ctrl+W/U`, `Ctrl+[`, `Ctrl+C`);
  let Enter, Tab completion, pairs, auto-indent, Backspace, Delete, Space, and existing multi-cursor
  typing use today's path.
- Global/chord precedence is in `VIM_PLAN.md` ("Which Ctrl keys Vim takes"). Everything else must
  stay on `command()`/`shortcut()`.
- Terminals must be checked before Vim routing and keep all keys.
- Viewers/previews/tables/hex/images have no caret; they still need `j k gg G`, Ctrl scroll keys,
  `gt gT`, `Ctrl+W`, and `:`. Plan for a separate non-editing path instead of pretending they have
  a caret.
- Greek layout: `latin_key` is already in `vim.blood`; apply it only while a command is expected,
  never to Insert text, search text, or `f/t/r` arguments.

### State and settings

- `app/state.blood`: add `vim: Vim = Vim {}` to `State`; `Mode` currently has 15 variants and is
  consumed in many palette checks. The plan says `:` and `/` are new modes left out of the palette
  box, but the lower-risk path is to keep `s.mode == .Edit` and hold command-line state inside
  `Vim` (e.g. `line_on`, `line_kind`, `line`). If new `Mode` variants are added, audit
  `view/draw.blood:46` (`palette = s.mode != .Edit`), `view/prompt.blood`, `view/status.blood`,
  `app/palette.blood` and `app/layout.blood`.
- `app/settings.blood`: add `pub vim: bool = false`, read `editor.vim` in `read_settings`, print it
  in `settings_text`, and add `DIRTY_VIM` handling so the palette toggle can persist. Current
  `ACTION_COUNT = 72` in `app/palette.blood`; add `"Preferences: Toggle Vim Mode"` after the
  existing actions and handle it in `run_command`.
- `Doc` has no stable `vid` yet. Add `vid: u64 = 0` in `editor/doc.blood` and assign lazily from
  `Vim.ids`; tab indices are renumbered by `order_docs`/`drop_tab`, so never use an index in an
  Insert session.
- `apply` (`editor/doc.blood:368`) rewrites the whole text and resets caret/anchor to the edit end.
  Any Vim command must set caret/anchor after editing. `edit` creates undo entries; `type_id`/dirty
  logic is in `doc.blood:472-495`.

### Editing semantics

- `Move.how`: `Before` -> `[from, to)`, `Through` -> include the character at `to`
  (`next_char`), `Rows` -> whole lines from `line_of(from)` through `line_of(to)`.
- Visual in `Chars`/`Rows` keeps both fields on the characters Vim shows as ends, not a half-open
  range. Add one `visual_range` conversion; operators and paint must use the same function.
- Before any non-Vim command, menu, prompt, Copy, Cut, Comment, Replace-in-selection, or click
  leaves Vim, convert Visual to a half-open Hema selection and end Visual. Existing operations
  such as `taken()` in `editor/cursors.blood:296` assume half-open ranges.
- Lines are bytes in `Doc.text`; never split CRLF or UTF-8. Use `next_char`, `prev_char`,
  `line_end`, `lines[]`, and `std.text.scalar_at`.
- `vim_motion` has deliberate `cw` -> `ce`-like handling for `Change`; preserve it.
- Folds: `vim_motion`'s `row_from` counts folded lines as one row. `j/k` must not land in hidden
  lines. Fold APIs are in `editor/fold.blood`: `toggle_fold`, `fold_line`, `unfold_line`,
  `fold_all`, `unfold_all`; scroll helpers are in `app/scroll.blood`.
- `scroll_to` in `app/scroll.blood` clamps by `doc_max_top`; `reveal` only reveals caret, so
  `zt/zz/zb` must set `s.docs[i].top` themselves without calling `reveal` afterward.
- Horizontal and vertical screen helpers: `page(s)`, `line_h(s)`, `code_h(s)`, `text_cols(s)` in
  `app/layout.blood`; wrapped layout helpers are there too for `gj/gk`.

### Insert session undo/dot

This is the most delicate part and the engine has fields but no implementation.

- Start the session **before** the command's setup edit for `o O s S c`, after positioning for
  `i I a A gi`. Record `vid`, `base = text_id(d)`, and `undo_from = d.undo.len()`. Set
  `d.run = .Apart` and `d.was = .Apart` so the first typed change cannot join a pre-session step.
- Let typing use the existing `type_text_paired` path so mid-insert `Ctrl+Z` still behaves as
  today. (End/restart the session around outside commands if needed; `base`/`undo_from` become
  invalid after undo/reload/forget-steps.)
- On `Esc`:
  1. Strip auto-indent if the line is still whitespace-only and `indented` is true.
  2. Handle Insert counts (`3ifoo<Esc>`, `o/O` line counts) and block insert (release 2).
  3. Fold all changes from `undo_from` into one `Change` (see below).
  4. Move caret left one character if not at line start.
  5. Record dot (original command + single typed copy, or structured span for Visual).
- Folding: process steps backwards from the newest change. Merge previous change `A` into merged
  `B` using the final `d.text` and `B.old` to reconstruct the intermediate text:
  - `T0 --A--> T1 --B--> T2(final)`
  - union range in T1 is `[u0, u1) = [min(A.at, B.at), max(A.at+A.new.len, B.at+B.old.len))`
  - new text is `T2[u0 .. u1 + (B.new.len - B.old.len)]`
  - old text is `T1[u0..A.at] + A.old + T1[A.at+A.new.len..u1]`, where `T1` bytes before/inside
    `B` come from `B.old` and bytes after `B` come from `T2` shifted by `B.new.len - B.old.len`.
  - Keep `id` of the final step. Replace `d.undo[undo_from..]` with the single merged change.
  - Stop and leave separate steps if `undo_from` is out of range, the previous id no longer equals
    `base`, or the document's `vid` changed (tab closed/reloaded). Never produce a wrong single
    undo step; two correct steps are acceptable.
- Save during Insert: `perform` runs after `update`, so `write_doc`'s tidying can change text
  outside `update`. Either detect the changed `text_id` in `vim_settle` on the next message and
  break/restart the session, or explicitly break in `perform` after `.Save`. A save must not leave
  old session steps folded with new ones.
- Dot repeat: store the original command (insert kind or `op + motion/object`), one copy of typed
  text, and for Visual changes the `VimSpan` (`down`, `chars`, `to_end`, rows). Keep `repeating`
  true during replay so dot is not overwritten. `.` with a count replaces the original count.
- Multiple cursors: mouse add-cursor and `Ctrl+Alt+Up/Down` should enter Insert with `many = true`.
  Existing multi-cursor typing handles the rest; `Esc` drops extras. Do not try to fold multi-region
  sessions into one step.

### Clipboard and requests

- `perform` in `app/files.blood:430` handles `.Copy`, `.Cut`, `.Paste` and reads/writes the Windows
  clipboard through `host_clipboard_write/read`. It runs right after `update`.
- `Vim` already has `clip` and `clip_cmd` fields. Suggested minimal extension:
  - add `Request` variants `.ClipWrite` and `.ClipRead` (names are free);
  - `.ClipWrite` writes `s.vim.clip` through `host_clipboard_write`;
  - `.ClipRead` reads the clipboard and resumes the waiting paste (`clip_cmd`) with the returned
    text, then clears `clip_cmd`.
- Registers `+` and `*` are in release 1. `"` is unnamed, `0` is last yank, `_` discards.
  Local yanks/deletes/pastes are synchronous in `update`; only `+/*` need `perform`.
- `:w`/`:wq`/`:x` must go through the existing `.Save`/`write_doc` flow (atomic save, conflict
  second-press check via `s.overwrite`, untitled Save As). After `.Save` in `perform`, close the
  target only if it is still clean (`closing` field in `Vim`).

### Command line, search, Ex

- `/ ? n N * #`, `:w :q :q! :wq :x :qa :wa :e {path} :{line} :vsp :noh`, `ZZ ZQ`, `gt gT`,
  `gd`, `Ctrl+W h l w v c` are release 1. History Up/Down.
- `paint_code` currently highlights matches only while the palette find/replace box is open:
  `sought_now(s)` at `view/code.blood:84`, then scanning at lines 259-282 using `find_opts(s)`
  from `app/palette.blood:352`. Vim needs its own search pattern/options supplied to that paint
  block while typing `/` and while `lit` is true after Enter; `:noh` clears `lit`.
- Do not call `live_find` (it counts up to 1000 matches per keystroke). Use `scan_from`,
  `scan_match`, `scan_back`, `search_opts` directly. Plan: literal search whole file; regex looks
  ahead about 1 MB per keystroke, Enter searches all.
- `search_opts` mutates selection to the match (half-open). Vim should leave caret at match start
  in Normal; set `anchor = caret = sel_from` after search. For `?`/`N` use `back = true`; `#`/`*`
  seed the word under caret and search backward/forward.
- Existing F3/F12/Alt+Left/Right should keep working. The plan wants `gd` to request `.GotoDef`, and
  `Ctrl+O/I` to reuse `nav_back`/`nav_forward` (`app/nav.blood`).
- `:q` must refuse with a note like `E37: not saved (add ! to discard)` instead of using Hema's
  pressing-twice arm (any next key clears `s.armed`). `:q!` is the explicit discard. `:qa` goes
  through `request_quit`; `:wa` should save all cleanly.
- `:e {path}` → set `s.open_next` and `.OpenPick`. `:vsp`, `:sp` → `split_pane()`. `gt/gT` → tab cycling
  (respect active pane when `s.panes` is non-empty). `Ctrl+W h/j/k/l` → the pane that way, `w` → cycle,
  `v`, `s` → split right, down, `=` → equal sizes, `c` → close pane or `:q`-style close when only one pane.
- `Ctrl+V` block, `Ctrl+A/X`, marks, macros, registers `a-z` are release 2 and must keep their old
  Hema meaning in release 1 (per the note in `VIM_PLAN.md` lines 72-73).

### Paint and status

- `view/code.blood`:
  - `paint_selection` (line 63) assumes a half-open byte range; Visual needs `visual_range` or
    separate flags for `Rows` (full-width row fills) and release-2 block columns. Paint only rows
    already in `rows`.
  - `paint_caret` (line 112) draws the 2 px bar. Normal needs a filled accent cell with the
    glyph redrawn in background ink; waiting for a key gets a half-height cell. Avoid extra work
    when Vim is off.
  - `paint_code_pane` computes `plain = sel_from == sel_to`; caret line highlight checks `plain`.
    Visual mode and `s.docs[n].extra` interact with this. `extra` cursors should be cleared in
    Normal.
  - Match highlighting and `sought_now` (lines 84, 188, 259) need Vim lit search as above.
- `view/status.blood`: `paint_status` puts normal file info at line 112+. Add mode/pending/recording
  on the left, but a red unsaved-work warning must still take the whole bar. The plan also puts
  `:` `/` input in the status bar. `status_marks` returns four `width` values when not editable so
  the right-side indent/ending/language click zones disappear; keep that behavior.
- No blinking caret: it needs a draw timer and breaks the idle-window rule.

## Suggested build order for release 1

1. **Foundation:** settings `editor.vim`, palette toggle, `State.vim`, `Doc.vid`, `app/vim.blood`
   with `Typed`/`Key`/Ctrl routing and `vim_settle`; call `vim_settle` at the end of `update`.
2. **Normal motions + Insert:** map UI keys to engine codes, extend `vim_feed`/motions for named
   keys, arrows, H/M/L, gj/gk; implement insert entry/exit, caret clamp, block caret and status.
3. **Operators + registers + dot:** `vim_edit.blood`, range conversion, yank/delete/change,
   doubled forms, objects, undo folding, dot repeat, clipboard requests.
4. **Visual:** `v V o gv`, visual range, operators, paste over selection, handover to non-Vim
   commands, full-row paint.
5. **Command line/search/Ex:** status-line command line, `/ ? n N * #`, lit matches, commands listed
   above, `ZZ ZQ`, `gt/gT`, `gd`, Ctrl+W.
6. **Tests/benches/docs:** see below; only update user docs once the release works.

## Gotchas found while surveying

- `view/draw.blood:29` treats any `view_mode != .Source` as readonly/no click caret. Vim in viewers
  needs its own scroll/command path, not the normal motion path.
- `s.armed` is cleared by any non-close key; do not implement Vim `:q` protection by reusing it.
- `app/keys.blood:213` runs `editor_chord` for terminals before the rest of `key_press`; keep this
  before Vim so terminal Ctrl+C/W etc. stay terminal keys.
- `app/keys.blood:217-225` handles F3/F12/git/Alt navigation before plain editor keys. Keep those
  global unless a Vim command explicitly takes them (`gd` is separate).
- `app/update.blood:363-383` calls `settle_tabs`, `spread_edited`, `settle_preview`,
  `ensure_ckpts/ensure_spans` at the end of every update. `vim_settle` belongs here, and must be
  cheap (one mode check) when Vim is off.
- `spread_edited` (`app/disk.blood:110`) propagates edits to other tabs of the same file. A Vim
  Insert session in one copy can see the other copy's text change; stable `vid` identifies the
  session's document, and external changes should end the session rather than folding across tabs.
- `swap_text` in `app/disk.blood:152` uses `edit`/`apply` and can clear/replace undo-related state;
  treat reload/disk sync as an external session break.
- `view/code.blood` uses `paint_run` with byte spans and a shared `col`; any block-caret
  implementation must not call `column()` from the line start per token (the design notes in
  `AGENTS.md`). Reuse the existing `column` once per row / caret.
- `find_opts(s)` uses `s.find_case/word/regex`, which are also changed by the find box toggles.
  Vim search has `SearchOpts` in `vim.pat_opts`; keep the two separate to avoid changing what
  Ctrl+F does.
- `line_h`, `page`, `code_h` live in `app/layout.blood`; Vim motion code in `editor/` must not
  call them directly (keep window-dependent commands in `app/vim.blood`).
- `vim.blood` currently has `const PRE_WINDOW: u8 = 23` with a stale comment referring to `/`/`?`;
  it is intended as the `Ctrl+W` prefix. Fix the comment/use when implementing Ctrl keys.
- Existing tests construct `State`/`Doc` directly and call `update` with `.Typed`/`.Key`. Add
  `app/vim_tests.blood` tests the same way; verify both input paths, because real printable keys
  arrive as `Typed` while Escape/Space/Enter/Tab/Ctrl arrive as `Key`.
- `blood bench --compare before.bench` reports `CHECKSUM_MISMATCH` for benches returning their
  iteration count; judge it by timing, not that checksum message.
- Finish gate for the release: `blood check`, `blood lint`, `blood test`,
  `blood bench --compare before.bench`, `.\build.ps1`, then update `README.md`, `docs/index.html`
  and `docs/REQUIREMENTS.md`. Prefer file tools for `.blood` edits because PowerShell here-strings
  mangle `$` in Blood strings.
