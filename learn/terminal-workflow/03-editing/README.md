# Lesson 3 — Editing from the terminal

**Prerequisites:** [Lessons 1–2](../01-shell-fluency/). Files: `examples/vimrc`, `examples/practice.cpp`.

## Why care
Over SSH on a GPU box there is no VS Code window. Vim (or neovim) is on every server, starts instantly, and once learned edits text faster than a mouse. You don't have to abandon VS Code: the realistic end state is **vim for quick edits, servers and git commits; an IDE-like neovim (or VS Code Remote-SSH) for long coding sessions** — and the same muscle memory works in both (VS Code has a Vim extension).

## The idea in one sentence
Vim is **modal**: in *Normal* mode keys are commands (verbs + motions: `d` `w` = delete word), in *Insert* mode keys type text; `Esc` always returns to Normal.

## Minimal example
```bash
vim examples/practice.cpp
```
Then type, in order: `/tmp` Enter (search) → `cw` (change word) → `sum` → `Esc` → `n` (next match) → `.` (repeat the last change) → `:wq` Enter.
Result: `tmp` renamed at two places by *describing* the edit, not by clicking. 

## How it works
```
        i, a, o                 :  
Normal ────────► Insert        Normal ───► Command-line (:w :q :%s/…)
   ▲              │               
   └──── Esc ─────┘            v ─► Visual (select, then act)
```
Commands are **operator + motion** (+ optional count):

| Operators | Motions / objects | Examples |
|-----------|-------------------|----------|
| `d` delete, `c` change, `y` yank (copy), `>` indent | `w` word, `$` end of line, `0` start, `}` next paragraph, `gg`/`G` file start/end | `dw`, `c$`, `y}` , `3dd` |
| | text objects: `iw` word, `i(` inside parens, `i"` inside quotes, `ip` paragraph, `a{` around braces | `ci(` change inside parens, `di"`, `yap` |

Survival kit: `h j k l` move · `w b` by word · `0 $` line ends · `gg G` file ends · `Ctrl-d/u` half page · `x` delete char · `u` undo · `Ctrl-r` redo · `.` repeat · `p` paste · `dd` delete line · `yy` copy line · `/pat` `n` `N` search · `*` search word under cursor · `:%s/old/new/gc` replace (c = confirm) · `:w` `:q` `:q!` `:wq` · `v` `V` `Ctrl-v` visual / line / block select.

Learn it interactively: run **`vimtutor`** (30 min, installed with vim) — do this before anything else.

## Build up

**1. Scripted edits (same commands, no UI).** `examples/01_scripted_edit.sh`:
```bash
vim -es -c '%s/\<tmp\>/sum/g' -c 'wq' file.cpp
```
```diff
-  double tmp = 0.0;
-  for (double x : v) tmp += x;
-  return tmp / v.size();
+  double sum = 0.0;
+  for (double x : v) sum += x;
+  return sum / v.size();
```
`\<tmp\>` = whole word, so `tmp_mean` is untouched. Great for bulk edits over many files: `rg -l tmp src | xargs -I{} vim -es -c '%s/\<tmp\>/sum/g' -c wq {}`.

**2. Navigate a codebase: buffers, splits, quickfix.** With `examples/vimrc` installed:
- `:grep filter_points src` — ripgrep fills the **quickfix list**; `:copen` shows it, `:cnext`/`:cprev` jump (mapped to `<space>n`/`<space>p`).
- `Ctrl-w v` / `Ctrl-w s` split vertical/horizontal, `Ctrl-w h/j/k/l` move between, `:e path` open, `:ls` + `:b name` switch buffers, `Ctrl-^` toggle last file.
- `gf` open file under cursor (great for `#include` and launch files); `Ctrl-o` / `Ctrl-i` jump back/forward.
- Tags: `ctags -R src` once, then `Ctrl-]` jumps to definition, `Ctrl-t` back. No LSP needed.

**3. Real IDE features: LSP (⚠️ not executed).** Language servers give go-to-definition, rename, diagnostics, completion — the same thing VS Code uses.
- C++: **clangd**. It needs `compile_commands.json`:
  ```bash
  cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON      # plain CMake (verified: creates build/compile_commands.json)
  colcon build --cmake-args -DCMAKE_EXPORT_COMPILE_COMMANDS=ON # ROS 2 workspace; then symlink: ln -s build/compile_commands.json .
  ```
  (Colcon creates one per package: `build/<pkg>/compile_commands.json`. Symlink the one you work on, or merge with a tool such as `compdb`.)
- Python: **pyright** (`npm i -g pyright`) or **pylsp**; `ruff` for lint/format.
- Neovim ≥ 0.11 has built-in LSP; a starter config like **kickstart.nvim** sets up clangd/pyright, fuzzy finding (telescope), git signs and treesitter for you. Install: `sudo snap install nvim --classic` (or download the AppImage/tarball from the neovim releases page — apt's version is old).
- Useful default LSP keys in nvim: `gd` definition, `K` hover, `grn` rename, `gra` code action, `grr` references (0.11 defaults).

**4. The bridge: VS Code from WSL / over SSH.** You don't have to quit cold turkey.
- In WSL: `code .` opens VS Code (Windows) attached to the WSL folder (WSL extension). 
- Remote servers: VS Code **Remote-SSH** runs the editor backend on the server using your `~/.ssh/config` hosts (Lesson 6). Great for debugging with breakpoints; use the terminal for everything else.
- Install the **Vim** extension in VS Code to start training motions while keeping IDE features.

**5. Make it your `$EDITOR`.** `export EDITOR=vim` in `~/.bashrc` → `git commit`, `crontab -e`, `Ctrl-x Ctrl-e` (edit current shell command in vim) all use it.

## Common mistakes
1. **Stuck in vim** — `Esc` then `:q!` (quit without saving) or `:wq`.
2. **Typing text in Normal mode** — `d`, `w`, `x`… are commands. If weird things happen: `Esc`, `u` (undo).
3. **`Ctrl-z` in vim** suspends it (`fg` to return); it doesn't undo.
4. **Pasting into vim over SSH mangles indentation** — in Insert mode, use `:set paste` first (or `"+p` / `p` from Normal mode).
5. **clangd shows nothing/wrong includes** — missing or stale `compile_commands.json`; regenerate after changing the build.
6. **`:%s/tmp/sum/g` renames `tmp_mean` too** — use `\<tmp\>` for whole words.

## Check yourself
1. What does `ci"` do?  2. How do you repeat your last change?  3. Which key leaves Insert mode?  4. What file does clangd need, and how do you get it from CMake?  5. How do you list all `TODO`s and jump between them in vim?

<details><summary>Answers</summary>

1. Deletes inside the nearest double quotes and enters Insert mode.
2. `.`
3. `Esc` (or `Ctrl-[`).
4. `compile_commands.json`; `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`.
5. `:grep TODO src` (with rg as grepprg) then `:copen`, `:cnext`/`:cprev`.
</details>

## Exercises
1. **(easy)** Run `vimtutor` to the end.
2. **(easy)** In a copy of `examples/practice.cpp`, rename `tmp_mean` to `mean` using only `:%s`. Solution in `exercises/solutions/01.sh` (scripted version; you do it interactively).
3. **(medium)** Install `examples/vimrc`, open `sandbox/av_ws`, run `:grep TODO src`, jump through both hits with `<space>n`.
4. **(hard)** Script: rename `CONFIDENCE_THRESHOLD` → `MIN_SCORE` in every `.py` file under `sandbox/av_ws/src` using `rg -l | xargs vim -es`. Solution `exercises/solutions/02.sh`; check with `git diff` in `av_ws` and then `git checkout .`.

## Recap
- Operator + motion, `.` to repeat, `u` to undo; `vimtutor` first.
- `:grep` + quickfix = fast code navigation anywhere; LSP (clangd/pyright) gives IDE power.
- VS Code Remote remains a valid bridge, not a failure.

**Next:** [Lesson 4 — Compare & Git](../04-compare-and-git/).
