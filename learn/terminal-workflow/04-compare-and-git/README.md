# Lesson 4 — Compare files, folders & Git history

**Prerequisites:** [Lessons 1–3](../03-editing/). Work in `sandbox/av_ws` (it's a git repo with 4 commits).

## Why care
Param files drift between vehicles, a bag-processing script "worked yesterday", two checkouts of Autoware differ in 40 files. IDE diff viewers are nice, but the terminal tools work over SSH, script well, and git's history tools (`blame`, `log -S`, `bisect`) are *more* powerful than any GUI.

## The idea in one sentence
`diff` answers "what changed between these two things?" (files, folders, command outputs), and `git` answers "who changed it, when, and which commit broke it?".

## Minimal example
```bash
diff -u config/params.yaml config/params_v2.yaml
```
```diff
--- config/params.yaml
+++ config/params_v2.yaml
@@ -1,7 +1,8 @@
 planner:
-  speed_limit: 13.9
-  min_obstacle_dist: 10.0
+  speed_limit: 11.1
+  min_obstacle_dist: 12.0
   lane_change: true
 lidar_filter:
-  max_range: 90.0
+  max_range: 100.0
   ground_z: -1.6
+  voxel_size: 0.1
```
(You'll also see timestamps on the `---`/`+++` lines.) `-` = only in the first file, `+` = only in the second, space = context. This is the same "unified diff" format as `git diff` and pull requests.

## How it works
`diff` finds the shortest edit script between two line sequences. Everything else is a different *view* of it:

```
diff -u        patch-style, for reading/sending
diff -y / sdiff side-by-side
vimdiff        side-by-side, editable, with merge commands
git diff       diff between commits / index / working tree
```

## Build up

**1. Side-by-side & interactive: vimdiff.** `vimdiff config/params.yaml config/params_v2.yaml`
Keys: `]c` / `[c` next/previous change · `dp` **put** this hunk into the other file · `do` **obtain** the hunk from the other · `zo`/`zc` open/close folded identical regions · `:wqa` save all & quit · `:qa!` abandon. Use `git difftool -t vimdiff` and `git mergetool` for conflicts.

**2. Compare folders.** Two checkouts or two config dirs:
```bash
diff -rq dirA dirB            # which files differ / exist only on one side
```
```
Only in B/config: extra.yaml
Files A/config/params.yaml and B/config/params.yaml differ
```
Dry-run sync is also a great folder comparer (nothing is changed with `-n`):
```bash
rsync -rcn --itemize-changes --delete A/ B/
```
```
*deleting   config/extra.yaml
>fc.T...... config/params.yaml
```
(`-c` compares checksums, `--delete` also reports files only in B; `>f` = file would be updated.)
GUI compare is still possible: `meld A B` runs under WSLg on Windows 11.

**3. Compare *outputs*, not files — process substitution.**
```bash
diff <(grep -o 'WARN.*' logs/run_001.log | sort) <(grep -o 'WARN.*' logs/run_002.log | sort)
```
`<(cmd)` presents cmd's output as a temporary file. Use it to compare `ros2 param dump` of two nodes, `ros2 topic list` before/after launch, `pip freeze` on two machines, `env` in two containers…

**4. Git: see changes precisely.**
```bash
git diff                      # unstaged changes
git diff --staged             # staged
git diff HEAD~2 HEAD --stat   # summary between commits
git diff --word-diff -U0 HEAD~1 HEAD -- src/perception
```
```
@@ -4 +4 @@ import numpy as np
CONFIDENCE_THRESHOLD = [-0.5-]{+0.6+}
```
`delta` (⚠️ not executed; `apt`/releases) makes `git diff` side-by-side with syntax highlighting: set `core.pager = delta` in `~/.gitconfig`.

**5. Who/when/why.**
```bash
git blame -L5,8 src/planning/planner_node.cpp     # who last touched each line
git log -L4,7:src/planning/planner_node.cpp       # full history of those lines
git log -S"max_range: 90" --oneline -- config     # "pickaxe": commits that add/remove this string
```
```
<hash> Raise lidar max_range to 90
```
`git log --oneline --graph --all` for the shape of history; `git show <hash>` for one commit.

**6. Automatic regression hunting: `git bisect run`.** The planner no longer stops for an obstacle 5 m ahead. Rather than reading commits, let git binary-search with a test that exits 0 (good) / non-zero (bad):
```bash
bash 04-compare-and-git/examples/02_bisect.sh      # from repo root of the course
```
```
<hash> is the first bad commit
    Tidy planner thresholds
```
Internally: `git bisect start HEAD <first-commit>` then `git bisect run ./test.sh`. With 1000 commits that's ~10 test runs. Works with any build+test command (e.g. a `colcon test` on one package, or a replay that checks a metric).

**7. Context-switching tools.**
```bash
git stash -u                          # shelve work (incl. untracked); git stash pop to restore
git worktree add ../av_ws_hotfix main # second checkout of the same repo — no re-clone, no stash juggling
git restore -p path                   # interactively discard hunks
git add -p                            # stage hunks interactively: small, clean commits
```
Worktrees are especially valuable with big ROS workspaces: one build dir per branch.

## Common mistakes
1. **Reading `diff` backwards** — `diff old new`: `-` is old, `+` is new.
2. **`diff -r` drowning you in `.git`/build dirs** — add `-x .git -x build -x install -x log` (colcon's output dirs).
3. **`rsync dir src/` vs `dir/`** — trailing slash on the source means "contents of"; without it you create `dst/dir/`. Always dry-run with `-n` first.
4. **`git bisect` left active** — finish with `git bisect reset`.
5. **`git checkout .` / `git reset --hard` discards uncommitted work irreversibly** — `git stash` first if unsure.
6. **Trusting `git blame` as "who's guilty"** — it shows the *last* change (possibly a reformat). Use `-w -C -C` to ignore whitespace and see moved code.

## Check yourself
1. Which side is `-` in `diff a b`?  2. What does `dp` do in vimdiff?  3. How do you compare the *output* of two commands?  4. What does `git log -S"foo"` find?  5. What contract must a `git bisect run` script follow?

<details><summary>Answers</summary>

1. `a` (the first file).
2. Puts (pushes) the current hunk into the other buffer.
3. `diff <(cmd1) <(cmd2)`.
4. Commits where the number of occurrences of "foo" changed (added or removed).
5. Exit 0 = good, 1–127 (except 125) = bad, 125 = skip.
</details>

## Exercises
1. **(easy)** Which lines of `params.yaml` and `params_v2.yaml` differ *only* in `lidar_filter`? (Hint: `diff` + `grep` or just read the diff.) 
2. **(medium)** Make two copies of `config/`, change a value in one, add a file to the other, and report the differences with both `diff -rq` and `rsync -rcn`. Solution: `exercises/solutions/01.sh`.
3. **(medium)** Using only git, find the commit that changed `CONFIDENCE_THRESHOLD` to `0.6` and print its author and date. Solution: `exercises/solutions/02.sh`.
4. **(hard)** Add a second regression: change `limit * 0.9` to `limit * 9` in a new commit, then write a `test_speed.sh` (copy `examples/test_planner.sh`) that checks `plan_speed(13.9, 40.0) < 13.9` and bisect for it.

## Recap
- `diff -u`, `diff -rq`, `rsync -rcn` for files/folders; `diff <(…) <(…)` for outputs; `vimdiff` to merge.
- `git blame`, `git log -S/-L`, `git bisect run` find *why* and *when*.
- `stash`, `worktree`, `add -p` keep your work tidy.

**Next:** [Lesson 5 — tmux & markdown](../05-tmux-and-markdown/).
