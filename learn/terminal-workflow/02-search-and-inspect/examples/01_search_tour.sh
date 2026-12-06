#!/usr/bin/env bash
# Run from sandbox/av_ws
set -euo pipefail
echo "== symbol";   rg -n filter_points src
echo "== py defs";  rg --type py "def " -n src
echo "== params";   rg -n "max_range" config -g '*.yaml'
echo "== slowest callbacks"; rg "slow callback (\d+)ms" -or '$1' logs | sort -t: -k2 -n | tail -2
echo "== jq";       echo '{"topic":"/lidar/points","hz":10,"drops":[3,7]}' | jq '.drops | length'
