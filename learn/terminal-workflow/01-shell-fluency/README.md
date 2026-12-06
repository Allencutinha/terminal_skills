# Lesson 1 — Shell fluency

**Prerequisites:** setup in the [syllabus](../README.md), `sandbox/av_ws` built.

## Why care
In an IDE you click through menus. In a shell, one line can answer "how many ERRORs did each node log across 5 runs?" — and you can rerun it, script it, and run it on a remote server unchanged. The cost: you must learn to *compose* small tools and to edit/recall commands fast.

## The idea in one sentence
Every command reads text from **stdin**, writes text to **stdout**, and a **pipe** (`|`) connects one's output to the next one's input — so you build answers by chaining tiny tools.

## Minimal example
```bash
cd sandbox/av_ws
grep ERROR logs/*.log | wc -l
```
```
12
```
`grep` printed every line containing `ERROR` from all logs; `wc -l` counted lines.

## How it works
```
logs/*.log ──► grep ERROR ──► wc -l ──► terminal
   (files)      (filter)     (count)
```
- `logs/*.log` is a **glob**: the *shell* expands it into `logs/run_001.log logs/run_002.log …` before grep runs.
- `|` connects stdout→stdin. `>` redirects stdout to a file, `>>` appends, `2>` redirects stderr, `2>&1` merges it into stdout.
- `$?` holds the last exit code (0 = success). `&&` runs the next command only on success, `||` only on failure, `;` always.

## Build up

**1. Count by group (the sort | uniq -c idiom).** Which node logs the most errors?
```bash
grep -h ERROR logs/*.log | awk '{print $2}' | sort | uniq -c | sort -rn
```
```
      6 [ekf]
      4 [detector]
      1 [planner]
      1 [lidar_filter]
```
`awk '{print $2}'` prints the 2nd whitespace-separated field; `uniq -c` only counts *adjacent* duplicates, hence `sort` first; `sort -rn` = numeric, descending.

**2. Redirect and chain.**
```bash
grep -h ERROR logs/*.log > /tmp/errors.txt && wc -l < /tmp/errors.txt
```
```
12
```

**3. Command substitution `$( )`.** Use one command's output as an argument:
```bash
echo "newest log: $(ls -t logs | head -1)"
```
(`ls -t` sorts newest first; in a fresh sandbox all files share a timestamp, so the name may differ.)

**4. Quoting.** `"double"` allows `$var`/`$(…)` expansion; `'single'` is literal. Quote anything with spaces or `*` you don't want the shell to expand.

**5. Keyboard speed — readline shortcuts (the real productivity win).**

| Keys | Does |
|------|------|
| `Ctrl-R` | Reverse-search history (type part of an old command; `Ctrl-R` again for older) |
| `Ctrl-A` / `Ctrl-E` | Jump to start / end of line |
| `Alt-B` / `Alt-F` | Back / forward one word |
| `Ctrl-W` / `Alt-D` | Delete word before / after cursor |
| `Ctrl-U` / `Ctrl-K` | Delete to start / end of line |
| `Ctrl-L` | Clear screen |
| `Ctrl-C` | Interrupt the running program |
| `Ctrl-D` | End of input / exit shell |
| `Ctrl-Z`, then `fg` / `bg` | Suspend, then resume in foreground / background |
| `!!` | Last command (`sudo !!` = rerun with sudo) |
| `Alt-.` | Insert last argument of previous command |
| `Tab Tab` | Complete / list completions |

Put these in `~/.bashrc` (see `examples/bashrc_snippets.sh`):
```bash
alias ll='ls -alFh'
alias gs='git status -sb'
export HISTSIZE=100000 HISTFILESIZE=100000 HISTCONTROL=ignoreboth:erasedups
shopt -s histappend            # don't overwrite history between shells
```
**fzf** (⚠️ not executed) supercharges `Ctrl-R` (fuzzy history), `Ctrl-T` (fuzzy file picker), `Alt-C` (fuzzy cd). After `sudo apt install fzf`, add `eval "$(fzf --bash)"` (fzf ≥ 0.48) or `source /usr/share/doc/fzf/examples/key-bindings.bash` (older) to `~/.bashrc`.

## Common mistakes
1. **Unquoted variables with spaces**
   ```bash
   f="my bag.db3"; rm $f      # tries to delete "my" and "bag.db3"
   rm "$f"                    # correct
   ```
2. **`uniq` without `sort`** — gives wrong counts (see Build up 1).
3. **`cmd > file` when you meant to append** — `>` truncates the file. Use `>>`.
4. **Expecting `2>&1` order not to matter** — `cmd > out.txt 2>&1` (both to file) works; `cmd 2>&1 > out.txt` does not.
5. **`rm -rf $DIR/*` with `$DIR` empty** → `rm -rf /*`. Use `"${DIR:?}"/*`, and start scripts with `set -euo pipefail`.

## Check yourself
1. Who expands `*.log`, the shell or `grep`?
2. Why `sort` before `uniq -c`?
3. What does `cmd1 && cmd2 || cmd3` do when `cmd1` fails?
4. What's the difference between `>` and `|`?
5. You typed a 200-char command wrong at the beginning. Which keys fix it fastest?

<details><summary>Answers</summary>

1. The shell, before grep starts (grep just sees the file list).
2. `uniq` only collapses adjacent duplicates.
3. `cmd2` is skipped; `cmd3` runs.
4. `>` sends stdout to a file; `|` sends stdout to another program's stdin.
5. `Ctrl-A` (start), `Alt-F` to the word, fix; or `Ctrl-R`/`fc` to edit the command in `$EDITOR`.
</details>

## Exercises
Starter files live in `exercises/`; solutions in `exercises/solutions/`.

1. **(easy)** Count WARN lines per log file. Expected: one line per file with a count.
2. **(medium)** Print the 3 most frequent log *messages* (the text after the level) across all logs, with counts.
3. **(hard)** Write `exercises/errors_per_run.sh` that prints `run_004: 5`-style lines (one per log, sorted by error count descending), using only `grep`/`awk`/`sort`/`basename`. Use `set -euo pipefail`.

Run solutions with `bash exercises/solutions/NN.sh` from `sandbox/av_ws`.

## Recap
- Small tools + pipes + redirection = answers in one line.
- The shell expands globs and `$()`; quote deliberately.
- Learn ~10 readline keys and `Ctrl-R`; it's the biggest speed-up per minute spent.

**Next:** [Lesson 2 — Search & inspect](../02-search-and-inspect/).
