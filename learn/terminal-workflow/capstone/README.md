# Capstone — Triage a failed drive

**Combines:** Lesson 1 (pipes), 2 (search), 4 (git bisect, diff), 5 (tmux), 6 (rsync), 7 (bags).

## Scenario
Your robotaxi's last test drive (`sandbox/av_ws`) braked late for an obstacle. You have 5 run logs, a bag, a git history and two param files. Find out **what happened, since when, and what changed.**

## Run the reference triage
```bash
cd capstone && bash triage.sh       # uses only grep, awk, git, python3 and rsync
```
It prints seven sections; expected highlights:
```
=== 1. Errors per run (worst first) ===
5 run_004.log   …
=== 3. Planner errors with context (worst run) ===
31:[1717004005.649] [planner] [ERROR] obstacle_dist below threshold, braking late
=== 4. Bag health ===
  !! gap of 1.10 s on /planning/trajectory at t+1.90 s
=== 5. Which commit broke obstacle braking? ===
first bad commit: <hash> Tidy planner thresholds
```
(Hashes and file timestamps differ on your machine.)

## Your tasks
1. **Read** `triage.sh` top to bottom; for each section name the lesson that taught it.
2. **Extend it** (pick at least three):
   - add `--json` output using `jq -n` (L2);
   - make section 3 show *every* planner ERROR across all runs, not just the worst run (L1/L2);
   - add a section that diffs `ros2 param dump` against `config/params.yaml` — mock it with a file (L4);
   - add `--tmux` that opens the report in `less -R` in a new tmux window next to vim (L5);
   - add a final section that rsyncs the bag to a "server" directory, but only if no gaps were found (L6/L7).
3. **Fix the bug:** edit `src/planning/planner_node.cpp` in vim so the threshold is `10.0` again, commit it, and rerun `triage.sh`: section 5 should now report *no* bad commit (bisect refuses because HEAD is good — handle that gracefully in your script!). (L3/L4)
4. **Move it to a server:** `rsync` the course to a remote box (or a second directory), run it inside `tmux new -As triage`, detach, and re-attach. (L5/L6)

## Done when
You can run the whole flow without the mouse and explain every pipe in it.

## Where next
- Make your own dotfiles repo (`~/.bashrc`, `~/.vimrc`, `~/.tmux.conf`, `~/.ssh/config` without keys) and `git clone` it to every machine.
- Learn: `fzf` + `rg` + `bat` integration, neovim with kickstart.nvim, `lazygit`, `direnv`, `just`/`make` for project commands, `ncdu` for disk usage.
- Add real stack workflows: Autoware planning simulator, CARLA scenario runner, AlpaSim/Alpamayo according to their docs; I can add lessons for those once you've picked the versions/containers you use.
