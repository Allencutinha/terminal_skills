#!/usr/bin/env bash
# Builds a fake AV workspace to practise on. Usage: ./make_sandbox.sh [target_dir]
# Default target: ./av_ws (next to this script). Safe to re-run: it rebuilds from scratch.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ws="${1:-$here/av_ws}"
rm -rf "$ws"; mkdir -p "$ws"/{src/perception,src/planning,src/localization,config,logs,bags,docs}
cd "$ws"

cat > src/perception/lidar_filter.hpp <<'EOT'
#pragma once
#include <vector>

struct Point { float x, y, z, intensity; };

// Removes ground returns and points beyond max_range.
std::vector<Point> filter_points(const std::vector<Point>& cloud, float max_range);
EOT

cat > src/perception/lidar_filter.cpp <<'EOT'
#include "lidar_filter.hpp"
#include <cmath>

std::vector<Point> filter_points(const std::vector<Point>& cloud, float max_range) {
  std::vector<Point> out;
  for (const auto& p : cloud) {
    float r = std::sqrt(p.x * p.x + p.y * p.y);
    if (p.z < -1.6f) continue;   // ground
    if (r > max_range) continue; // too far
    out.push_back(p);
  }
  return out;
}
EOT

cat > src/perception/detector.py <<'EOT'
"""Camera detector wrapper."""
import numpy as np

CONFIDENCE_THRESHOLD = 0.5


def detect(image: np.ndarray, model) -> list[dict]:
    """Run the model and keep detections above CONFIDENCE_THRESHOLD."""
    raw = model(image)
    return [d for d in raw if d["score"] >= CONFIDENCE_THRESHOLD]


# TODO: batch inference
def detect_batch(images, model):
    return [detect(i, model) for i in images]
EOT

cat > src/planning/planner_node.cpp <<'EOT'
#include <cstdio>
#include "planner_node.hpp"

// TODO: handle lane-change cancel
double plan_speed(double limit, double obstacle_dist) {
  if (obstacle_dist < 10.0) return 0.0;
  return limit * 0.9;
}

int main() {
  std::printf("speed=%.1f\n", plan_speed(13.9, 40.0));
  return 0;
}
EOT
echo '#pragma once
double plan_speed(double limit, double obstacle_dist);' > src/planning/planner_node.hpp

cat > src/localization/ekf.cpp <<'EOT'
#include <cmath>

// Wraps angle to [-pi, pi]
double wrap_angle(double a) {
  while (a > M_PI) a -= 2 * M_PI;
  while (a < -M_PI) a += 2 * M_PI;
  return a;
}
EOT

cat > config/params.yaml <<'EOT'
planner:
  speed_limit: 13.9
  min_obstacle_dist: 10.0
  lane_change: true
lidar_filter:
  max_range: 80.0
  ground_z: -1.6
EOT
cat > config/params_v2.yaml <<'EOT'
planner:
  speed_limit: 11.1
  min_obstacle_dist: 12.0
  lane_change: true
lidar_filter:
  max_range: 100.0
  ground_z: -1.6
  voxel_size: 0.1
EOT

cat > docs/NOTES.md <<'EOT'
# Perception notes

## Lidar filter

The filter does **two** things:

1. Drops ground returns (`z < ground_z`)
2. Drops points beyond `max_range`

| param       | default | unit |
|-------------|---------|------|
| `max_range` | 80.0    | m    |
| `ground_z`  | -1.6    | m    |

```cpp
auto pts = filter_points(cloud, 80.0f);
```

> Tune `max_range` per sensor, not per vehicle.
EOT

# git history with a deliberate regression, for blame/bisect practice
git init -q -b main
git config user.name "Dev One"; git config user.email dev@example.com
git add -A && git commit -q -m "Initial workspace"
sed -i 's/max_range: 80.0/max_range: 90.0/' config/params.yaml
git commit -qam "Raise lidar max_range to 90"
sed -i 's/obstacle_dist < 10.0/obstacle_dist < 1.0/' src/planning/planner_node.cpp
git commit -qam "Tidy planner thresholds"
sed -i 's/CONFIDENCE_THRESHOLD = 0.5/CONFIDENCE_THRESHOLD = 0.6/' src/perception/detector.py
git commit -qam "Raise detector confidence"

python3 - <<'EOT'
import random, sqlite3, struct
random.seed(7)
# ---- logs: 5 runs
nodes = ["planner", "lidar_filter", "ekf", "detector"]
for run in range(1, 6):
    t = 1717000000.0 + run * 1000
    with open(f"logs/run_{run:03d}.log", "w") as f:
        for i in range(40):
            t += random.uniform(0.05, 0.3)
            n = random.choice(nodes)
            lvl = random.choices(["INFO", "WARN", "ERROR"], [80, 15, 5])[0]
            if run == 4 and i == 30:
                n, lvl = "planner", "ERROR"; msg = "obstacle_dist below threshold, braking late"
            elif lvl == "INFO": msg = random.choice(["tick ok", "published 10 msgs", "param reload"])
            elif lvl == "WARN": msg = random.choice(["slow callback 52ms", "stale pose 0.3s"])
            else: msg = random.choice(["lost lidar packet", "NaN in covariance"])
            f.write(f"[{t:.3f}] [{n}] [{lvl}] {msg}\n")
# ---- a rosbag2-style sqlite3 bag (same table layout as ros2 bag's sqlite3 storage)
db = sqlite3.connect("bags/drive_001.db3")
db.executescript("""
CREATE TABLE topics(id INTEGER PRIMARY KEY, name TEXT, type TEXT, serialization_format TEXT, offered_qos_profiles TEXT);
CREATE TABLE messages(id INTEGER PRIMARY KEY, topic_id INTEGER, timestamp INTEGER, data BLOB);
""")
topics = [(1, "/lidar/points", "sensor_msgs/msg/PointCloud2", 10),
          (2, "/camera/front/image_raw", "sensor_msgs/msg/Image", 30),
          (3, "/localization/pose", "geometry_msgs/msg/PoseStamped", 50),
          (4, "/planning/trajectory", "autoware_planning_msgs/msg/Trajectory", 10)]
for tid, name, typ, _ in topics:
    db.execute("INSERT INTO topics VALUES(?,?,?,?,?)", (tid, name, typ, "cdr", ""))
mid = 1
for tid, _, _, hz in topics:
    for k in range(hz * 5):                      # 5 seconds of data
        ts = int(1.717e18) + int(k * 1e9 / hz)
        if tid == 4 and 20 <= k < 30: continue   # deliberate 1 s dropout
        db.execute("INSERT INTO messages VALUES(?,?,?,?)", (mid, tid, ts, struct.pack("<I", k))); mid += 1
db.commit()
EOT
echo "sandbox ready: $ws"
