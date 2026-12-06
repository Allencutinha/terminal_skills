#!/usr/bin/env python3
"""Mini `ros2 bag info` for a rosbag2 sqlite3 file, plus dropout detection.
Usage: bag_info.py BAG.db3 [--gap-factor 3]
Works without ROS installed: a sqlite3 rosbag2 is just two tables (topics, messages).
"""
import argparse, sqlite3, sys

def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("bag")
    ap.add_argument("--gap-factor", type=float, default=3.0,
                    help="report a gap if dt > factor * median dt")
    a = ap.parse_args()
    db = sqlite3.connect(f"file:{a.bag}?mode=ro", uri=True)
    topics = db.execute("SELECT id, name, type FROM topics ORDER BY name").fetchall()
    t0, t1 = db.execute("SELECT MIN(timestamp), MAX(timestamp) FROM messages").fetchone()
    print(f"Duration: {(t1 - t0) / 1e9:.2f} s")
    print(f"{'Topic':28} {'Count':>6} {'Hz':>6}  Type")
    problems = 0
    for tid, name, typ in topics:
        ts = [r[0] for r in db.execute(
            "SELECT timestamp FROM messages WHERE topic_id=? ORDER BY timestamp", (tid,))]
        dts = sorted(b - a_ for a_, b in zip(ts, ts[1:]))
        median = dts[len(dts) // 2] if dts else 0
        hz = 1e9 / median if median else 0
        print(f"{name:28} {len(ts):6d} {hz:6.1f}  {typ}")
        for prev, cur in zip(ts, ts[1:]):
            if median and cur - prev > a.gap_factor * median:
                problems += 1
                print(f"  !! gap of {(cur - prev) / 1e9:.2f} s on {name} "
                      f"at t+{(prev - t0) / 1e9:.2f} s")
    return 1 if problems else 0

if __name__ == "__main__":
    sys.exit(main())
