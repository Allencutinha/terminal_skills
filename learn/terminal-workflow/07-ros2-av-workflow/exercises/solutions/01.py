#!/usr/bin/env python3
"""Exercise 1: print each topic's first and last timestamp as seconds since bag start."""
import sqlite3, sys
db = sqlite3.connect(sys.argv[1])
t0 = db.execute("SELECT MIN(timestamp) FROM messages").fetchone()[0]
for name, lo, hi in db.execute("""SELECT t.name, MIN(m.timestamp), MAX(m.timestamp)
        FROM messages m JOIN topics t ON t.id = m.topic_id GROUP BY t.name ORDER BY t.name"""):
    print(f"{name:28} {(lo-t0)/1e9:5.2f} -> {(hi-t0)/1e9:5.2f}")
