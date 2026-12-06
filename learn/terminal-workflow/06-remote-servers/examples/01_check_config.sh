#!/usr/bin/env bash
# Shows how ssh *resolves* a host from the config — no network needed.
set -euo pipefail
cd "$(dirname "$0")"
for h in gpu2 sim; do
  echo "== $h"
  ssh -F ssh_config -G "$h" 2>/dev/null | grep -E '^(hostname|user|proxyjump|localforward) '
done
