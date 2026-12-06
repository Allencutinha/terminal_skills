#!/usr/bin/env bash
# Exit 0 = good commit, 1 = bad. Used by `git bisect run`. Run from sandbox/av_ws root.
set -e
cat > /tmp/test_main.cpp <<'EOT'
#include <cstdio>
#define main app_main
#include "src/planning/planner_node.cpp"
#undef main
int main() {                       // an obstacle 5 m ahead must make us stop
  return plan_speed(13.9, 5.0) == 0.0 ? 0 : 1;
}
EOT
g++ -I src/planning -I . -o /tmp/test_planner /tmp/test_main.cpp && /tmp/test_planner
