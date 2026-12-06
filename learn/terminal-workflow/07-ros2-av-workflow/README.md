# Lesson 7 — ROS 2 & AV workflow from the shell

**Prerequisites:** [Lessons 1–6](../06-remote-servers/). **Needs ROS 2 for the `ros2`/`colcon` commands (⚠️ not executed here)**; the bag-inspection part (`bag_info.py`) runs anywhere and *was* verified.

## Why care
ROS 2 is a CLI-first system: `ros2 topic`, `ros2 bag`, `ros2 param`, `colcon`. Autoware, CARLA bridges and simulation stacks are launched, debugged and recorded from the shell, often inside Docker on a remote GPU box. Everything you learned in lessons 1–6 combines here.

## The idea in one sentence
A ROS 2 stack is a set of processes (nodes) talking over named topics; the terminal lets you launch them, *look at* the live graph, record it, and replay it.

## Minimal example (verified, no ROS needed)
A rosbag2 `sqlite3` file is just a database; `examples/bag_info.py` is a mini `ros2 bag info` plus dropout detector:
```bash
python3 examples/bag_info.py ../sandbox/av_ws/bags/drive_001.db3
```
```
Duration: 4.98 s
Topic                         Count     Hz  Type
/camera/front/image_raw         150   30.0  sensor_msgs/msg/Image
/lidar/points                    50   10.0  sensor_msgs/msg/PointCloud2
/localization/pose              250   50.0  geometry_msgs/msg/PoseStamped
/planning/trajectory             40   10.0  autoware_planning_msgs/msg/Trajectory
  !! gap of 1.10 s on /planning/trajectory at t+1.90 s
```
Exit code is 1 when a gap is found → usable in scripts/CI (`examples/02_bag_gap_check.sh`). The planner stopped publishing for ~1 s: *that* is the kind of thing you check before trusting a drive log.

## How it works
- Each topic has an id/name/type in `topics`; each message is a row in `messages` with a nanosecond timestamp and a serialized (CDR) payload.
- We compute per-topic median period → rate, and flag intervals > 3× median.
- Newer ROS 2 distros default to **MCAP** storage (`.mcap`) instead of sqlite3; `ros2 bag info` works for both, and Python's `mcap` package (`pip install mcap`) reads MCAP. The idea (timestamps per topic → gaps/rates) is identical.

## Build up (⚠️ commands not executed here; they are standard ROS 2 CLI)

**1. Build.** From the workspace root (`~/ws`):
```bash
source /opt/ros/humble/setup.bash          # once per shell (see examples/ros_shell.sh)
colcon build --symlink-install --packages-up-to my_pkg \
  --cmake-args -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
source install/setup.bash
```
`--symlink-install` = Python/launch/yaml edits take effect without rebuilding. Build only what you need (`--packages-up-to`, `--packages-select`) — Autoware full builds take long; use `ccache` and `MAKEFLAGS=-j$(nproc)`. Output goes to `build/ install/ log/`: read `log/latest_build/<pkg>/stdout_stderr.log` with `less`/`rg` for compile errors.

**2. Look at the live system.**
```bash
ros2 node list ; ros2 topic list -t              # -t shows types
ros2 topic echo /localization/pose --once        # one message
ros2 topic hz /lidar/points                      # actual rate
ros2 topic bw /camera/front/image_raw            # bandwidth
ros2 topic info /planning/trajectory -v          # publishers/subscribers + QoS (QoS mismatch = "no data"!)
ros2 param get /planner speed_limit ; ros2 param dump /planner > planner_live.yaml
ros2 doctor --report                             # environment sanity
```
Compare configs with Lesson 4's trick: `diff <(ros2 param dump /planner) config/params.yaml`.
Graph and tf: `rqt_graph`, `ros2 run tf2_tools view_frames` (writes a PDF).

**3. Record and replay.**
```bash
ros2 bag record -o drive_002 /lidar/points /localization/pose /planning/trajectory   # choose topics; -a = everything (big!)
ros2 bag info drive_002                                                              # duration, counts, sizes
ros2 bag play drive_002 --clock --rate 0.5 --loop                                    # replay; nodes need use_sim_time:=true
ros2 bag play drive_002 --topics /lidar/points --start-offset 30                     # subset, skip first 30 s
ros2 bag convert -i drive_002 -o convert.yaml                                        # change storage (sqlite3↔mcap), split
```
Then run `bag_info.py` (or an MCAP equivalent) on it for gaps; use `--storage-preset-profile zstd_fast` and `--max-bag-size` for large recordings; put bags on a *data* disk and `rsync` them (Lesson 6).
Visualise: **Foxglove Studio** (desktop/web) opens bags/MCAP and live `foxglove_bridge` on port 8765 — forward it with `ssh -L 8765:localhost:8765 sim` from Lesson 6; RViz needs a display (WSLg locally, or X-forward/Foxglove remotely).

**4. Launch stacks.** Examples to adapt (check each project's own README for exact args/versions):
```bash
ros2 launch autoware_launch planning_simulator.launch.xml \
  map_path:=$HOME/autoware_map/sample-map-planning vehicle_model:=sample_vehicle sensor_model:=sample_sensor_kit
```
CARLA runs as a separate server (default RPC port **2000**): `./CarlaUE4.sh -RenderOffScreen -quality-level=Low` on the GPU box, then your Python client connects to `localhost:2000` (forwarded). AlpaSim and Alpamayo have their own setup instructions — follow their READMEs, and apply the *pattern* below (containers + tmux + tunnels + rsync). **I haven't included their commands since I can't verify them here.**

**5. Containers.** Most AV stacks ship Docker/Compose environments:
```bash
docker ps ; docker logs -f --tail 100 <name>       # watch a container's output
docker exec -it <name> bash                         # shell inside (do this in a tmux pane)
docker compose up -d && docker compose logs -f sim  # start in background, follow one service
docker run --rm -it --gpus all -v "$PWD":/ws -w /ws <image> bash   # GPU, mount source
docker system df                                    # images/volumes eat disks
```
Inside a container, source ROS (`source /opt/ros/*/setup.bash`) and your workspace again; share the host network (`--network host`) for ROS discovery, or set the same `ROS_DOMAIN_ID`.

**6. A typical day, as tmux windows on the GPU box:**
```
window 1 code     vim | build | git
window 2 sim      CARLA/Autoware launch
window 3 bag      ros2 bag record / play
window 4 monitor  nvidia-smi -l 1 | htop | ros2 topic hz …
```
Script it exactly like `05-tmux-and-markdown/examples/dev_layout.sh`.

**7. Logs.** ROS 2 logs: `~/.ros/log/`. Use Lesson 2 tools: `rg -n "ERROR|FATAL" ~/.ros/log/latest/`; `ros2 launch … 2>&1 | tee run.log`; `RCUTILS_COLORIZED_OUTPUT=1`; `export RCUTILS_CONSOLE_OUTPUT_FORMAT='[{severity}] [{name}]: {message}'`.

## Common mistakes
1. **Forgetting `source install/setup.bash`** in a new shell/pane/container → "package not found". Alias it (`sw`).
2. **`--symlink-install` + stale `build/`** after switching branches/distros → `rm -rf build install log` for that package (only after checking you're in the workspace root!).
3. **Replaying a bag without `--clock` / `use_sim_time`** → nodes ignore message time; TF "extrapolation into the future" errors.
4. **QoS mismatch** (e.g. sensor topic is `best_effort`, subscriber `reliable`) → silently no messages. Check `ros2 topic info -v`; replay with `--qos-profile-overrides-path`.
5. **Recording `-a` of camera + lidar** → hundreds of GB; select topics, compress.
6. **Different machines on same network see each other's nodes** → set unique `ROS_DOMAIN_ID` (or `ROS_LOCALHOST_ONLY=1`).

## Check yourself
1. How do you see the actual publish rate of a topic?  2. What command shows QoS settings?  3. Why use `--clock` with `ros2 bag play`?  4. What does `colcon build --symlink-install` buy you?  5. How would you view a remote Foxglove bridge on your laptop?

<details><summary>Answers</summary>

1. `ros2 topic hz <topic>`.
2. `ros2 topic info <topic> -v`.
3. So nodes with `use_sim_time:=true` use bag time, keeping TF/timers consistent.
4. Edits to Python, launch and config files apply without rebuilding.
5. `ssh -L 8765:localhost:8765 <host>` then connect to `ws://localhost:8765`.
</details>

## Exercises
1. **(easy)** Run `bag_info.py` on the sandbox bag; which topic is unhealthy and when? 
2. **(medium)** `exercises/solutions/01.py`-style: print each topic's first and last timestamp relative to bag start (try yourself first; solution included, verified).
3. **(medium)** Extend `bag_info.py` with `--json` output and pipe it to `jq` to list topics with Hz below 15.
4. **(hard)** With ROS 2 installed: write a tmux script that opens windows for build, a launch file, `ros2 bag record`, and `ros2 topic hz`, and kills the session cleanly on `prefix X`.

## Recap
- Build with colcon (`--symlink-install`, select packages); inspect with `ros2 topic/node/param`; record/replay with `ros2 bag`.
- A bag is data: check rates and gaps programmatically; exit codes make it CI-friendly.
- Containers + tmux + SSH tunnels + rsync are the glue for sims on remote GPUs.

**Next:** the [Capstone](../capstone/).
