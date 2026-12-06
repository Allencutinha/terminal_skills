# Terminal-Based Workflow for AV Engineers

**Goal:** go from "VS Code + mouse" to a fast, keyboard-driven terminal workflow — first on WSL2 (Windows 11), then on native Linux and remote servers — for C++/Python work on L4 autonomous driving stacks (ROS 2, Autoware, CARLA, AlpaSim, Alpamayo, rosbags).

**Assumptions (change me if wrong):**
- You're a strong programmer; the terminal is the new part.
- Shell is **bash** (Ubuntu on WSL2 default). Everything works in zsh with tiny changes.
- You said you like "Ink" for markdown: Ink is the React-for-CLI library behind Claude Code's rendering. A standalone tool with the same feel is **glow**; alternatives are `bat`, `mdcat` and Python's `rich`. Lesson 5 covers them.
- AlpaSim / Alpamayo: I don't invent their commands. Lesson 7 teaches the *workflow* that applies to them (containers, remote GPU boxes, bags/logs) and tells you where to plug in their own README commands.

## Lessons

| # | Lesson | You will be able to… |
|---|--------|----------------------|
| 1 | [Shell fluency](01-shell-fluency/) | Move, recall and compose commands without touching the mouse |
| 2 | [Search & inspect](02-search-and-inspect/) | Find any symbol, config or error in a huge workspace in seconds |
| 3 | [Editing](03-editing/) | Edit in vim/neovim, get clangd/pyright IDE features, and know when VS Code Remote is still the right tool |
| 4 | [Compare & Git](04-compare-and-git/) | Diff files/folders/configs, blame, bisect a regression automatically |
| 5 | [tmux & markdown](05-tmux-and-markdown/) | Run a persistent multi-pane workspace and preview markdown nicely |
| 6 | [Remote servers](06-remote-servers/) | Use ssh config, jump hosts, port forwards, rsync and survive disconnects |
| 7 | [ROS 2 / AV workflow](07-ros2-av-workflow/) | Drive ROS 2, colcon, containers and rosbags entirely from the shell |
| ★ | [Capstone](capstone/) | Triage a "failed drive" end to end from one script |

Each lesson ~30 min. Do them in order; later ones assume earlier ones.

## Setup (once)

```bash
# WSL2 Ubuntu (also fine on native Ubuntu)
sudo apt update
sudo apt install -y tmux vim ripgrep fd-find fzf bat jq git rsync sqlite3 \
                    build-essential cmake python3-venv python3-rich universal-ctags
# Ubuntu names fd/bat oddly; make the normal names work:
mkdir -p ~/.local/bin
ln -sf "$(command -v fdfind)" ~/.local/bin/fd
ln -sf "$(command -v batcat)" ~/.local/bin/bat
# glow (markdown renderer): https://github.com/charmbracelet/glow  (snap install glow, or the .deb from releases)
```
Make sure `~/.local/bin` is on your `PATH`.

**WSL2 tip:** keep your code in the Linux filesystem (`~/work`), *not* `/mnt/c/...` — it is many times faster for git and builds. Use **Windows Terminal** as the terminal app.

## Build the practice workspace

Every example works on a fake AV workspace (C++ + Python + logs + a rosbag2-style bag + git history):

```bash
cd sandbox && ./make_sandbox.sh      # creates sandbox/av_ws
cd av_ws
```
Re-run `make_sandbox.sh` any time to reset it. Lesson examples assume your working directory is `sandbox/av_ws` unless stated.

## Verified here
All shell/Python examples were run on Ubuntu 24.04 (WSL2), bash 5, Python 3.12, tmux 3.4, git, ripgrep. Things **not** run (no ROS/GPU/remote hosts available): real `ros2`, `colcon`, CARLA, Autoware, actual ssh to remote machines, glow/fzf/bat/neovim (not installed in the build environment; commands shown are standard). Where that applies it's marked ⚠️ *not executed*.
