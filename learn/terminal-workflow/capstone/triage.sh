#!/usr/bin/env bash
# Capstone: one-shot triage of a "failed drive" workspace.
# Combines: pipes/redirection (L1), rg/jq (L2), git bisect (L4), tmux (L5), rsync (L6), bag checks (L7).
# Usage: triage.sh [workspace]   (default: ../sandbox/av_ws)
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
ws="$(cd "${1:-$here/../sandbox/av_ws}" && pwd)"
course="$here/.."
cd "$ws"
hr() { printf '\n=== %s ===\n' "$1"; }

hr "1. Errors per run (worst first)"
for f in logs/*.log; do echo "$(grep -c ERROR "$f") $(basename "$f")"; done | sort -rn | head -3

hr "2. Errors by node"
grep -h ERROR logs/*.log | awk '{print $2}' | sort | uniq -c | sort -rn

hr "3. Planner errors with context (worst run)"
worst=$(for f in logs/*.log; do echo "$(grep -c ERROR "$f") $f"; done | sort -rn | head -1 | cut -d' ' -f2)
grep -n -B1 -A1 "\[planner\] \[ERROR\]" "$worst" || echo "none"

hr "4. Bag health"
python3 "$course/07-ros2-av-workflow/examples/bag_info.py" bags/drive_001.db3 || echo "(bag has problems, see !! lines)"

hr "5. Which commit broke obstacle braking?"
first=$(git rev-list --max-parents=0 HEAD)
git bisect start HEAD "$first" >/dev/null
git bisect run bash "$course/04-compare-and-git/examples/test_planner.sh" >/dev/null 2>&1
echo "first bad commit: $(git show -s --format='%h %s' refs/bisect/bad)"
git bisect reset >/dev/null 2>&1

hr "6. Config drift vs params_v2"
diff config/params.yaml config/params_v2.yaml | grep '^[<>]' | head -6

hr "7. Would-be upload of this bag (dry run)"
rsync -avn bags/ "$(mktemp -d)/bags/" | grep -E '\.db3|MCAP|\.mcap' || true
