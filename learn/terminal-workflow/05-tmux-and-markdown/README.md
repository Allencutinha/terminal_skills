# Lesson 5 — tmux & markdown preview (with `ink`)

**Prerequisites:** [Lessons 1–4](../04-compare-and-git/).

## Why care
A robotaxi stack means many long-running processes: simulator, planner, rosbag play, a log tail, an editor. The IDE's integrated terminal tabs die when you close the window — and over SSH they die when Wi-Fi drops. **tmux** gives you tiled panes, tabs, and sessions that *keep running* when you disconnect.

## The idea in one sentence
tmux is a server that owns your terminals; your window is just a *client* you can detach from and re-attach to later, from anywhere.

## Minimal example
```bash
tmux new -s sim          # start a session called "sim"
# ...run something long, e.g.  ping 8.8.8.8
# press  Ctrl-b  then  d      → detached, program still running
tmux ls                   # sim: 1 windows (created …)
tmux attach -t sim        # back exactly where you were
```

## How it works
```
tmux server
 └─ session "sim"
     ├─ window 1 "code"   ── panes: [vim] [shell] [logs]
     └─ window 2 "carla"  ── panes: [server] [client]
```
Every command starts with the **prefix** `Ctrl-b`, then a key (press prefix, release, press key):

| Keys | Action | Keys | Action |
|------|--------|------|--------|
| `c` | new window | `%` / `"` | split side-by-side / stacked (`|` and `-` in our conf) |
| `n` / `p` / `1-9` | next / prev / goto window | arrows or `o` | move between panes |
| `,` | rename window | `z` | zoom pane (toggle fullscreen) |
| `d` | detach | `x` | close pane |
| `[` | copy/scroll mode (`q` quit, `/` search, `Space` select, `Enter` copy) | `s` | session switcher |
| `?` | list all keys | `:` | tmux command prompt |

Commands outside tmux: `tmux new -s NAME`, `tmux ls`, `tmux attach -t NAME`, `tmux kill-session -t NAME`.

## Build up

**1. A config you can live with.** Copy `examples/tmux.conf` to `~/.tmux.conf`: mouse on, big scrollback, vi keys in copy mode, `|`/`-` splits that open in the current directory, `prefix r` reloads. (Pane/window numbering `base-index 1` matches keyboard order.)

**2. Script your layout.** `examples/dev_layout.sh` builds the 3-pane workspace for `av_ws` and is safe to re-run (it re-attaches if the session exists):
```
┌──────────── editor (vim) ──────┐
├───────────────┬────────────────┤
│ build / run   │ tail -F logs   │
└───────────────┴────────────────┘
```
```bash
bash examples/dev_layout.sh ../sandbox/av_ws          # attach
bash examples/dev_layout.sh ../sandbox/av_ws --detach # create only
```
Verified output of `tmux list-panes`:
```
%0 80x16 vim
%1 40x7 bash
%2 39x7 tail
```
Key trick: it captures **pane ids** (`-P -F '#{pane_id}'`) instead of hard-coding pane numbers, so it works regardless of your `base-index`.
Drive other panes with `tmux send-keys -t <pane> 'cmd' C-m` — the same mechanism lets scripts start a whole CARLA + ROS stack in one shot.

**3. Copy/paste.** `prefix [` enters copy mode; with `mode-keys vi`: `Space` start, move, `Enter` copy; paste with `prefix ]`. With `mouse on`, hold **Shift** while selecting to use the terminal's native selection/clipboard (works in Windows Terminal; over SSH, native selection is often easiest).

**4. Long jobs over SSH — the killer feature.** `ssh gpu-box`, `tmux new -s train`, start the job, `Ctrl-b d`, close your laptop. Tomorrow: `ssh gpu-box`, `tmux attach -t train`. (More in Lesson 6.)

**5. Previewing markdown in the terminal — `ink` first.** `ink` (v0.16 here; a standalone reader, not the React library of the same name) is the main tool in this course. Check your terminal with `ink doctor`. On Windows Terminal + WSL2 it reports `ink will use = Sixel`, so images work, and the PNG/SVG decoder self-tests pass.
```bash
ink README.md                 # read; keys: see `ink keybindings`
ink outline README.md         # heading structure (jump around big docs)
ink stats README.md           # document statistics
ink diff old.md new.md        # what changed between two markdown files
ink doctor                    # terminal diagnostics (images, colour, clipboard)
ink --image-protocol halfblocks README.md   # fallback if images are blank/garbled
ink shell-setup               # prints bash/zsh/fish integration snippets
```
**Find out what your `ink` renders:** open `examples/ink-test/ink-test.md` (PNG, SVG, inline and block math, a Mermaid block, table, task list). ⚠️ I couldn't run `ink` here, so I don't know which sections render. Record your results:

| Section | Renders? |
|---------|----------|
| PNG / SVG | |
| Math | |
| Mermaid | |
| Table / task list / code | |

If math or Mermaid show as raw text, pre-render them to images (e.g. `npx -p @mermaid-js/mermaid-cli mmdc -i x.mmd -o x.svg`, then `![](x.svg)`; SVG is supported per `doctor`), or use a browser preview for those docs.

Images inside tmux: Sixel may not pass through unless your tmux was built with sixel support. Test `ink examples/ink-test/ink-test.md` inside a tmux pane; if images break there, use `--image-protocol halfblocks` or view in a plain window.

**Fallbacks** for servers where `ink` isn't installed (text-only rendering):

| Tool | Install | Use | Notes |
|------|---------|-----|-------|
| **glow** | `snap install glow` / releases `.deb` ⚠️ | `glow -p README.md` | Good text rendering, no images |
| **rich** (python) | `apt install python3-rich` | `python3 -m rich.markdown docs/NOTES.md` | ✅ verified; tables, code, quotes |
| **bat** | `apt install bat` (cmd `batcat`) | `bat docs/NOTES.md` | Highlights source, doesn't render |

Verified output of `python3 -m rich.markdown docs/NOTES.md` (abridged):
```
┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓
┃        Perception notes        ┃
┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛

            Lidar filter

The filter does two things:

 1 Drops ground returns (z < ground_z)
 2 Drops points beyond max_range

  param       default   unit
 ━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  max_range   80.0      m
  ground_z    -1.6      m
```
Make it one keystroke away: `alias md='ink'` (on servers without it: `alias md='python3 -m rich.markdown'`).
Live preview while editing: `ls docs/*.md | entr -c ink docs/NOTES.md` (`apt install entr`) in a tmux pane next to vim.

## Common mistakes
1. **Pressing `Ctrl-b d` then `exit`-ing the shell** — `exit` *kills* the pane; detach with `Ctrl-b d` to keep things alive.
2. **Nested tmux (tmux in tmux over ssh)** — the outer one eats the prefix. Press prefix twice (`Ctrl-b Ctrl-b d`) to reach the inner one, or change the prefix on the remote.
3. **Scrolling with the mouse wheel does nothing** — enable `set -g mouse on` or use `prefix [`.
4. **Colours wrong / vim looks ugly** — `default-terminal "tmux-256color"` and a terminal that supports it.
5. **Layout script hard-codes pane numbers** — breaks when `base-index` differs; use pane ids.

## Check yourself
1. What happens to your processes if the SSH connection drops while inside tmux?  2. How do you zoom one pane fullscreen?  3. How do you scroll back through output?  4. Which command shows how `ink` negotiated image support in your terminal?  5. How do you start a process in another pane from a script?

<details><summary>Answers</summary>

1. They keep running; reattach with `tmux attach`.
2. `prefix z`.
3. `prefix [` then PgUp / arrows / `/` search; `q` to leave.
4. `ink doctor` (see its graphics protocol section).
5. `tmux send-keys -t <pane> 'cmd' C-m`.
</details>

## Exercises
1. **(easy)** Install `examples/tmux.conf`, start a session, split into 3 panes, detach and re-attach.
2. **(medium)** Modify `dev_layout.sh` to add a second window `sim` with two panes (server, client), staying idempotent. Solution: `exercises/solutions/01.sh`.
3. **(medium)** Open `examples/ink-test/ink-test.md` in `ink`, fill in the results table, then run `ink outline` and `ink stats` on `docs/NOTES.md`.
4. **(hard)** Write `md-watch.sh <file>` that opens a tmux split to the right which re-renders the file whenever it changes (use `entr` or a `while inotifywait` loop).

## Recap
- tmux = persistent sessions + panes; learn prefix, `d`, `c`, `%`/`"`, `[`, `z`.
- Script layouts with pane ids and `send-keys`.
- Markdown: `ink` (Sixel images in Windows Terminal), with `rich.markdown`/`glow` as server fallbacks.

**Next:** [Lesson 6 — Remote servers](../06-remote-servers/).
