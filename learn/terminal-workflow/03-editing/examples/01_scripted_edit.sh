#!/usr/bin/env bash
# Vim's ex mode scripts edits non-interactively: the same commands you type after ':'
# Renames the variable `tmp` -> `sum` (whole word only, so tmp_mean is untouched).
set -euo pipefail
cd "$(dirname "$0")"
cp practice.cpp /tmp/practice_edit.cpp
vim -es -c '%s/\<tmp\>/sum/g' -c 'wq' /tmp/practice_edit.cpp
diff -u practice.cpp /tmp/practice_edit.cpp || true
