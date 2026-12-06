# Lesson 2 — Search & inspect

**Prerequisites:** [Lesson 1](../01-shell-fluency/). Work in `sandbox/av_ws`.

## Why care
Autoware alone is thousands of files; ROS 2 workspaces mix C++, Python, YAML, launch files and msgs. "Go to definition" is great, but 80% of real questions are *"where is this string used?"* or *"which param file sets this?"* — and `ripgrep` answers in milliseconds, over SSH, with no index.

## The idea in one sentence
Search with `rg` (text), `fd`/`find` (file names), then slice results with pipes; use `jq` for JSON and `less` to read big outputs.

## Minimal example
```bash
rg filter_points src
```
```
src/perception/lidar_filter.hpp:7:std::vector<Point> filter_points(const std::vector<Point>& cloud, float max_range);
src/perception/lidar_filter.cpp:4:std::vector<Point> filter_points(const std::vector<Point>& cloud, float max_range) {
```
Format: `file:line:matching text`. (Run in a terminal and you also get colour and grouping.)

## How it works
`rg` (ripgrep) recursively searches the current directory, skipping `.git` and anything in `.gitignore`, in parallel. It takes a **regex** by default.

## Build up

**1. Restrict by file type / glob.**
```bash
rg --type py "def " -n src       # python only
rg -n "max_range" config -g '*.yaml'   # glob filter
```
```
src/perception/detector.py:7:def detect(image: np.ndarray, model) -> list[dict]:
src/perception/detector.py:14:def detect_batch(images, model):
config/params.yaml:6:  max_range: 90.0
config/params_v2.yaml:6:  max_range: 100.0
```
`rg --type-list` shows types (`cpp`, `py`, `yaml`, `cmake`, `xml`…). In real workspaces: `rg -t cpp -t py`.

**2. Files only / counts.**
```bash
rg -l "std::" src          # files that match
rg -c ERROR logs | sort    # matches per file
```
```
src/planning/planner_node.cpp
src/perception/lidar_filter.hpp
src/perception/lidar_filter.cpp
logs/run_001.log:2
logs/run_002.log:5
…
```
Order of `rg -l` varies between runs (parallel); add `| sort` if it matters.

**3. Literal strings and context.**
```bash
rg -F "[ERROR]" logs/run_004.log      # -F = fixed string, no regex ([ is special!)
rg -C2 "braking late" logs/run_004.log   # 2 lines of context around the hit
```

**4. Extract and reshape with `-o` / `-r`.** Pull just the millisecond values of slow callbacks:
```bash
rg "slow callback (\d+)ms" -or '$1' logs | sort -t: -k2 -n | tail -2
```
```
logs/run_004.log:52
logs/run_005.log:52
```

**5. Find files by name.**
```bash
find . -name '*.cpp' -not -path './.git/*'
fd -e cpp                      # ⚠️ not executed; same idea, faster, respects .gitignore
```
Combine with xargs: `fd -e cpp | xargs rg -n "TODO"` (here `rg` alone is simpler — use xargs when the second tool can't recurse itself, e.g. `fd -e launch.py | xargs wc -l`).

**6. JSON with jq.** ROS tools, CARLA scripts and many dataset tools emit JSON.
```bash
echo '{"topic":"/lidar/points","hz":10,"drops":[3,7]}' | jq '.drops | length'
```
```
2
```
Handy: `jq -r '.[] | .name'` (raw strings), `jq 'select(.hz < 10)'`, `jq -s` (slurp lines into an array).

**7. Read big output with `less`.** `rg -n ERROR logs | less`. Inside: `/text` search, `n` next, `G` end, `g` start, `F` follow (like `tail -f`; `Ctrl-C` to stop), `q` quit. `less +F file.log` starts in follow mode. For live logs: `tail -f logs/x.log | rg --line-buffered ERROR`.

**8. Fuzzy-find (⚠️ not executed).** `rg -n . | fzf` gives interactive search over every line; `fd -e py | fzf --preview 'bat --color=always {}'` previews files.

## Common mistakes
1. **Searching for `[ERROR]` as regex** — `[...]` is a character class. Use `-F` or escape: `rg '\[ERROR\]'`.
2. **"rg finds nothing but I know it's there"** — it skips ignored/hidden files. Try `rg -uu pattern` (`-u` ignores .gitignore, `-uu` also searches hidden, `-uuu` also binary).
3. **Piping into `less` and losing colour** — use `rg --color=always … | less -R`.
4. **`find … | xargs rm` with spaces in names** — use `find … -print0 | xargs -0 …` (or `fd -0`).
5. **`rg pattern` hangs in a script/pipeline** — with no path argument and stdin not a terminal, `rg` reads *stdin* and waits forever. In scripts and `xargs`/CI, always pass a path (`rg pattern .`).
6. **`tail -f | grep` shows nothing** — grep buffers; add `--line-buffered`.

## Check yourself
1. Which flag makes `rg` treat the pattern literally?
2. How do you list only the file names with matches?
3. What does `rg -uu` change?
4. How do you search only C++ and Python files?
5. Why use `-print0`/`-0` with xargs?

<details><summary>Answers</summary>

1. `-F`
2. `-l`
3. Also searches hidden files and files ignored by .gitignore.
4. `rg -t cpp -t py PATTERN`
5. So file names containing spaces/newlines are passed intact.
</details>

## Exercises
1. **(easy)** List every `TODO` with file and line number.
2. **(medium)** Print the distinct node names that appear in any log line at WARN level (sorted, unique).
3. **(medium)** Every YAML file that defines `max_range`, showing just the value (e.g. `config/params.yaml: 90.0`).
4. **(hard)** Write a one-liner that prints, for each run log, the timestamp of its first ERROR (`run_001.log 1717001000.xxx`).

Solutions: `exercises/solutions/NN.sh`, run from `sandbox/av_ws`.

## Recap
- `rg` for content, `fd`/`find` for names, `jq` for JSON, `less` to read.
- Know `-t`, `-g`, `-l`, `-c`, `-F`, `-C`, `-o -r`, `-u`. Note `-h` is *help* in rg (use `--no-filename`), unlike grep.
- Everything works identically on remote servers — this is how you debug over SSH.

**Next:** [Lesson 3 — Editing](../03-editing/).
