# Vim mode: plan

Opt-in modal editing: `"editor.vim": true`, off by default, also a command palette entry ("Preferences: Toggle Vim
Mode"). The test for "done" is that a Vim user can edit all day without reaching for the mouse or losing work.

Three releases, each usable by itself:

1. **Daily driver:** modes, motions, operators, text objects, Visual, dot repeat, search, `:w :q`.
2. **Power:** registers, marks, macros, Visual Block, `Ctrl+A/X`, relative numbers.
3. **Ex:** ranges, `:s`, `:g`, `:set`.

## What the code says

Checked against the working tree on 2026-12-26. These facts shape the design.

| Fact | Where | Consequence |
|---|---|---|
| Printable keys arrive only as `Typed`; Space, Enter, Esc, Tab and Ctrl chords only as `Key` | `shell_win.c`, `view/draw` | Both feed one key stream. `f<Space>` and `r<Enter>` come through `Key`. |
| Every edit copies the whole text and shifts the line index: about 0.5 ms in a 5 MB file (`bench_type_middle_5mb`, two edits in 1.09 ms) | `apply` | One splice per command. Long macros must be sliced. |
| `s.request` holds one request, and `perform` runs it right after `update`, clipboard reads included | `main`, `app/files` | No async suspend/resume needed. But a macro must stop at each request, or the next one overwrites it. |
| At most 500 cursors, extra ones silently dropped; short lines clamp | `box_select` | Visual Block can't be built on native cursors. |
| The regex engine backtracks byte by byte, with no captures and no `{n,m}`. A literal first character is found with SIMD, a leading class through a table of first bytes | `editor/regex` | `:s` with `\1` needs engine work. Regex search while typing needs a limit: patterns that start with `(`, `.` or `^` still try every byte. |
| Backward search is as fast as forward (`scan_back`, done in groundwork): 0.07 ms for a 5 MB miss | `editor/find` | `N`, `?` and `#` use it as it is. |
| `live_find` counts up to 1000 matches per keystroke | `app/palette` | Vim search calls the scanner directly. |
| Bracket matching for paint gives up after 20,000 bytes | `bracket_pair` | `%` and `i{` call `bracket_match` with the text's length as the reach. |
| Up and Down count hidden lines, so they can land inside a fold | `step_cursor` | Vim `j`/`k` step with `next_visible_line`. |
| Tab indexes are renumbered when tabs move or close | `order_docs`, `drop_tab` | An Insert session needs a stable document id. |
| Any key withdraws the "press again to discard" warning | `key_press` | A second `:q` could never confirm. `:q!` is required. |
| Splits nest both ways, six panes at most | `app/panes`, `app/grid` | `:vsp` and `:sp` work, and `Ctrl+W h j k l s v =`. |
| Jump history restores line and column (done in groundwork) | `app/nav` | Reuse it for `Ctrl+O/I`. |

## Design

### Files

| File | Holds |
|---|---|
| `editor/vim.blood` | `Vim` state, key grammar. No window, disk or clipboard. |
| `editor/vim_motion.blood` | motions, text objects, bracket scanning |
| `editor/vim_edit.blood` | operators, registers, paste, Insert sessions, dot repeat |
| `app/vim.blood` | routing, Ctrl keys, command line, `vim_settle`, macro playback |
| `app/vim_ex.blood` | release 3 |

One `Vim` struct in `State`. `Doc` gains `vid: u64` (stable id, given on first use) and, in release 2, `marks: Vec<Mark>`.
Marks live on `Doc` because only `apply` sees every edit and can move them; an empty `Vec` allocates nothing and costs
one check per edit, as `folds` does now.

### Keys

- `Typed` and `Key` become one `u32` key code each and go through `vim_feed`. The grammar is count, register, operator,
  count, then motion or object, with an explicit `Await` enum for "needs one more key". Fixed fields, no allocation.
- `Typed` may hold several characters. If one of them enters Insert, the rest is typed as text.
- In Insert, everything Vim doesn't claim takes today's path: Tab completion, pairs, auto-indent, multiple cursors.
- **Greek layout:** Ctrl chords don't depend on the layout, but `Typed` does, so `j` arrives as `ξ`. While a command is
  expected, Greek letters map to the Latin letter on the same key. Arguments of `f t r`, search and Insert text are
  never mapped.

### Which Ctrl keys Vim takes

Only unshifted ones, only with Vim on, only in the text. Everything else (`Ctrl+S P Tab N H G T J Q Z / \ 1-6`, all
`Ctrl+Shift` and Alt chords) stays as it is. Terminals keep all their keys.

| Mode | Vim takes | What it replaces, and the way there now |
|---|---|---|
| Normal, Visual | `Ctrl+D U F B E Y` scroll | D add next, F find (`/`), B sidebar, Y redo: palette |
| | `Ctrl+R` redo, `Ctrl+O I` jumps | R symbols, O open file: palette |
| | `Ctrl+V` block, `Ctrl+A X` numbers (release 2) | paste: `p`, `"+p`, `Ctrl+Shift+V`; select all: palette |
| | `Ctrl+W` window prefix | close tab: `:q`, `Ctrl+W c` |
| | `Ctrl+C` copies in Visual, else cancels | today it copies the line |
| Insert | `Ctrl+[` and `Ctrl+C` leave, `Ctrl+W U` delete back, `Ctrl+R {reg}` | `Ctrl+V` still pastes |

`Ctrl+W` in Insert matters most: a Vim user means "delete a word", and today it closes the tab. Until release 2,
`Ctrl+V`, `Ctrl+A` and `Ctrl+X` keep their present meaning.

Previews, tables, hex and images have no caret, but take `j k gg G`, `Ctrl+D U F B`, `gt gT`, `Ctrl+W` and `:`, so the
same key never closes a tab in one view and moves between panes in another.

### Caret and selection

- `anchor` and `caret` stay the only selection. In Normal they are equal and on a character (column 0 of an empty line).
- **In Visual both are the characters Vim shows as the ends**, not a half-open range. One function, `visual_range`,
  turns them into byte ranges; operators and paint both use it.
- **Before any non-Vim command, menu or prompt runs, Visual hands over:** the half-open range is written back and Visual
  ends. So Copy, Comment, Replace in Selection and the status bar never see a selection one character short.
- `vim_settle` runs once at the end of `update` when Vim is on. It clamps the caret, ends a session whose document
  changed, and adopts outside selections: mouse drag, double click and `Ctrl+L` become Visual; find and F3 leave the
  caret at the start of the match.
- Multiple cursors belong to Insert: adding one with the mouse or `Ctrl+Alt+Up/Down` enters Insert, `Esc` drops them.
- `$` keeps `j`/`k` at line ends with its own flag, since the largest `u64` already means "no goal column".

### Insert session: undo, dot, counts and block insert in one mechanism

A session starts at `i a o c s…`, and records the document's `vid` and `text_id`. Typing uses today's undo steps, so
`Ctrl+Z` mid-insert works as now. When the session ends, its steps are folded into one `Change`:

- **undo:** one step, no new field on `Change`, and `undo`/`redo` stay as they are. `u` then puts the caret where Vim does.
- **dot:** the inserted text is that change's `new`; no key replay.
- **counts:** `3ifoo<Esc>` inserts it twice more.
- **block insert (release 2):** the text goes to the other lines in one splice at `Esc`, as Vim does. No cursor limit.

Folding walks back from the newest step and stops at one that doesn't touch its neighbour, or if the starting id is gone
(reload, forgotten steps). The result is then two undo steps, never a wrong one. Arrow keys, clicks, saving, and
switching tab or pane end the session; after a save in Insert a new one starts, because tidying on save may edit
elsewhere. Folding past a save leaves the tab marked unsaved after `u`, never wrongly clean.

### Text rules

- Registers hold `\n` and a linewise flag; paste writes the document's own line ending.
- Linewise delete on the last line takes the newline before it. Linewise paste after a last line without one adds it.
- Motions use `next_char`/`prev_char`, so CRLF and UTF-8 are never split. Vim word classes are new code:
  `word_left`/`word_right` know no punctuation class.
- Vim's exceptions are deliberate: `cw` acts like `ce`; `dw` on a line's last word stays on the line; an exclusive motion
  ending at column 0 becomes inclusive or linewise; `cc` keeps the indent.

### Never losing work

- `:q` closes the tab, or refuses with `E37: not saved (add ! to discard)`. It never arms the red warning.
- `:q!` discards. Typing the `!` is the second confirmation Hema asks for elsewhere.
- `:wq`, `:x` and `ZZ` save, then `perform` closes the tab **only if it is clean**. A failed save, a conflict or an
  untitled file leaves it open. `:qa` goes through `request_quit`.

### Paint

- Normal: a filled cell in the accent colour, with that one character drawn again in the background colour. Insert: the
  bar. Waiting for a key: a half-height cell.
- `V` fills whole rows, Block fills its columns, on visible rows only.
- The status bar shows the mode, pending keys and `recording @a` on the left. `:` and `/` are typed there, as new `Mode`
  values left out of the palette box. A red unsaved-work warning still takes the whole bar.
- No blinking: it needs a draw timer.

## Releases

### 0. Groundwork (done 2026-12-26; Vim off, useful without it)

- `blood bench --save before.bench`; benches for backward search and a regex miss.
- `perf(find)`: `scan_back` searches backward in windows with the SIMD scanner and takes the last hit of the nearest.
- `perf(find)`: a regex that starts with a class skips bytes that can't match: 158 ms to 2.9 ms for a 5 MB miss.
- `fix(nav)`: Back and Forward restore the column.
- `bracket_match`, with the reach as a parameter, behind `bracket_pair`.

### 1. Daily driver

Build in this order; mention it in the docs only when all of it is in.

1. **Modes and motions:** `h j k l`, arrows, `0 ^ $ g_`, `w W b B e E ge gE`, `gg G`, `f F t T ; ,`, `%`, `{ }`, `H M L`,
   `gj gk`, `zz zt zb`, `za zo zc zR zM`, scrolling, counts, jumps. `i I a A o O`, `gi`. Setting, palette entry, caret,
   status.
2. **Operators:** `d c y > <`, `gu gU g~`, `gc` (Hema's comment toggle), doubled forms, `D C Y x X s S r ~ J gJ p P`,
   `u`, `Ctrl+R`, `.`. Objects: `iw aw iW aW`, quotes, brackets, `ip ap`. Registers `"`, `0`, `_`, `+`, `*`.
3. **Visual:** `v V o gv`, all operators, objects, and `p` over a selection.
4. **Command line and search:** `/ ? n N * #`, matches stay lit until `:noh`; `:w :q :q! :wq :x :qa :wa :e {path} :{line}
   :vsp :noh`, `ZZ ZQ`, `gt gT`, `gd`, `Ctrl+W h l w v c`. History with Up and Down.

### 2. Power

- Registers `a-z`, `A-Z`, `1-9`, `-`. `"editor.vimClipboard": true` makes the unnamed register the system clipboard.
- Marks `m{a-z}`, `'`, `` ` ``, `'.`, `'<`, `'>`, moved by edits.
- Macros `q @ @@` with counts, stored as register text.
- Visual Block: `d c y r p I A`, `$A`, with short lines skipped by `I` and padded by `A`, as in Vim.
- `Ctrl+A/X`, `( )`, `is as`, `it at`, `gf`, `gx`, `Ctrl+O` in Insert.
- `"ui.relativeNumbers"`, for everyone and not only Vim.

### 3. Ex

- Ranges: `%`, `.`, `$`, numbers, `+n`, `'<,'>`, marks. Then `:d :y :m :t :> :<`, `:s` with `g i I e`, `&`,
  `:g`/`:v` with `d`, `s` and `m`. Each command is one splice and one undo step.
- Needs captures and `{n,m}` in `editor/regex` first. Replace in the find box gets `$1` from the same work.
- Vim's pattern syntax (`\( \| \+ \< \> \v`) is translated once per command; what isn't supported gives an error.
- `:set` for `ic scs hls ws nu rnu wrap sw ts et`, changing existing state and not saved.

### Not planned

Vimscript, Lua, user key mappings, plugins, undo tree, `:sp`, Replace mode (`R`), Normal mode in terminals.
Key mappings (`jk` for `Esc`) are the likeliest first request afterwards.

## Performance rules

- **Vim off:** one boolean test each in `Typed`, `key_press`, `update`'s end and caret paint. Existing benches stay within
  noise of `before.bench`.
- **A key costs what it crosses.** No allocation for a motion, no regex per key, one `reveal` per message.
- **One command, one splice**, whatever its count or range.
- **Search while typing:** literal patterns, which includes any pattern with no special characters, scan the whole file
  (0.06 ms for a 5 MB miss). Regex looks 1 MB ahead per keystroke; `Enter` searches everything.
- **Macros run in `perform`**, 8 ms at a time, and stop at every request so save and clipboard finish in order. The main
  loop continues them, the window stays live and `Esc` stops them. 10,000 edits in a 5 MB file take about 5 s: slow
  is acceptable, frozen is not.

New benches: motion burst, `dw` and `.` in 5 MB, a 2,000-character Insert session with its fold, `>` over 50,000 lines,
backward search miss, frame with block caret, and later a 1,000-step macro and block insert over 10,000 lines.

## Tests

- **Real Vim as the reference.** Git for Windows ships Vim 9.1, and it runs headless. A script feeds it
  `(text, keys)` and records text, caret and unnamed register into a checked-in table that `editor/vim_tests.blood`
  replays. CI needs no Vim. Start the script's keys with `gg0`: `-es` begins on the last line. Deliberate differences
  are listed in the table with the reason.
- **Random keys**, fixed seeds, over ASCII, Greek, emoji, tabs, CRLF, empty lines and no final newline. After each
  key: the caret is on a character boundary and in range, and the line index equals a rebuilt one. At the end,
  undoing everything gives back the original text.
- **`app/vim_tests.blood`**, through `update` with both `Typed` and `Key`: every row of the Ctrl table; the hand-over
  from Visual to Copy, Comment and Replace; tab closed, moved or reloaded during Insert; the same file in two panes;
  terminals and viewers; `:q` with unsaved work; `:wq` when the save fails; turning Vim off mid-command.
- **Paint:** block caret on text, a tab, an empty line and a wrapped row; `V` rows; status text.
- **Vim off:** the existing test suite passes unchanged.

Finish gate per release: `blood check`, `blood lint`, `blood test`, `blood bench --compare before.bench`, `.\build.ps1`,
then `README.md`, `docs/index.html` and `docs/REQUIREMENTS.md`.
