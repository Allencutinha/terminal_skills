#!/usr/bin/env bash
# Run from sandbox/av_ws:  bash ../../01-shell-fluency/examples/01_error_counts.sh
set -euo pipefail
echo "total errors: $(grep -h ERROR logs/*.log | wc -l)"
echo "errors by node:"
grep -h ERROR logs/*.log | awk '{print $2}' | sort | uniq -c | sort -rn
echo "newest log: $(ls -t logs | head -1)"
