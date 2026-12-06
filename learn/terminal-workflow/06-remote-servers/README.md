# Lesson 6 — Working on remote servers

**Prerequisites:** [Lessons 1–5](../05-tmux-and-markdown/).

## Why care
Training, simulation (CARLA, AlpaSim) and big rosbags live on GPU servers behind a bastion/VPN. You'll connect dozens of times a day. Typing `ssh -J user@bastion.lab.… -L 2000:localhost:2000 user@gpu1.lab.…` every time is miserable; a good `~/.ssh/config`, keys, tmux and rsync make remote work feel local.

## The idea in one sentence
Describe each machine once in `~/.ssh/config`; after that, `ssh gpu1`, `scp`, `rsync` and port-forwards all just work by name.

## Minimal example
Keys first (once; ⚠️ needs a real server, not executed):
```bash
ssh-keygen -t ed25519 -C "allen@work-laptop"      # press Enter for default path; set a passphrase
ssh-copy-id gpu1                                   # installs ~/.ssh/id_ed25519.pub on the server
ssh gpu1                                           # no password prompt
```
Then the config in `examples/ssh_config`. You can check how ssh *interprets* it without any network:
```bash
bash examples/01_check_config.sh
```
```
== gpu2
user allen
hostname gpu2.lab.example-av.net
proxyjump bastion
== sim
user allen
hostname gpu1.lab.example-av.net
proxyjump bastion
localforward 2000 [localhost]:2000
localforward 8765 [localhost]:8765
localforward 6006 [localhost]:6006
```
`ssh -G host` prints the final resolved settings — your best debugging tool for config mistakes.

## How it works
```
laptop ──ssh──► bastion ──────► gpu1
        (ProxyJump)             │ CARLA :2000, Foxglove :8765
   localhost:2000 ◄──LocalForward──┘
```
- `Host gpu1 gpu2` + `HostName %h.lab…`: `%h` is the alias you typed, so one block serves many machines.
- `ProxyJump bastion` tunnels through another host defined in the same file; your key never leaves your laptop.
- `LocalForward 2000 localhost:2000` makes *your* port 2000 reach port 2000 *on the server*: run the CARLA server remotely, point your local Python client at `localhost:2000`.
- `ControlMaster/Persist` multiplexes: the first ssh authenticates, later ones (scp, rsync, VS Code) reuse the connection instantly.
- Install it: `cp examples/ssh_config ~/.ssh/config && chmod 600 ~/.ssh/config`.

## Build up

**1. Persistent work — always inside tmux on the server.**
```bash
ssh gpu1
tmux new -As work        # -A: attach if "work" exists, else create. Run this every time.
```
One-liner from your laptop: `ssh -t gpu1 'tmux new -As work'`.

**2. Port forwarding on the fly** (no config needed):
```bash
ssh -L 8765:localhost:8765 gpu1      # local 8765 → server's 8765 (e.g. Foxglove/rosbridge)
ssh -N -L 6006:localhost:6006 gpu1   # -N = just the tunnel; open http://localhost:6006 for TensorBoard
ssh -R 9000:localhost:9000 gpu1      # reverse: server reaches *your* port 9000
```
Use these for any web UI on a server — never open it to the whole network. In WSL2, forwarded ports are reachable from Windows browsers at `localhost`.

**3. Copy files — prefer rsync.**
```bash
rsync -avh --progress --partial drive_001/ gpu1:/data/bags/drive_001/    # resumable, only changes
rsync -avzn …                                                              # -n dry-run first
scp file gpu1:/tmp/                                                        # fine for one file
```
Verified locally with a directory standing in for the server (`examples/02_rsync_dryrun.sh`):
```
dry run:
sending incremental file list
./
drive_001.db3
…(DRY RUN)
real:
drive_001.db3
second run transfers nothing:
Number of regular files transferred: 0
```
Trailing slash matters: `src/` = contents, `src` = the directory itself. Add `-z` for compression only on slow links (bags are already compressed → skip it).

**4. Run local scripts on the remote, check results.**
```bash
ssh gpu1 'nvidia-smi --query-gpu=name,memory.used,memory.total --format=csv'
ssh gpu1 'ls -t /data/bags | head -5'
ssh gpu1 'bash -s' < ../01-shell-fluency/examples/01_error_counts.sh   # run a local script remotely (needs the files there)
```
Quote the remote command in single quotes so *your* shell doesn't expand it first.

**5. Edit remote files.**
- `ssh gpu1` then `vim` — fastest, most robust.
- VS Code **Remote-SSH** uses the same config (`Host sim`) — good for debugging sessions.
- Mount for browsing/diffing: `sshfs gpu1:/data/bags ~/mnt/bags` (`apt install sshfs`; ⚠️ not executed; slow for bulk I/O).
- Compare local vs remote file: `ssh gpu1 cat /etc/foo.yaml | diff - local.yaml` or `vimdiff scp://gpu1//etc/foo.yaml local.yaml`.

**6. Flaky Wi-Fi?** `ServerAliveInterval` keeps links open; **mosh** (`apt install mosh`) survives roaming and sleep; tmux survives everything else.

**7. Inspect the server quickly.** `htop` (CPU/mem; `apt install htop`), `nvidia-smi -l 1` (GPU), `df -h` (disk — bags are huge), `du -sh /data/bags/* | sort -h | tail`, `ss -tlnp` (listening ports), `journalctl -u <service> -f` (service logs), `docker ps` (Lesson 7).

## Common mistakes
1. **Running a long job in a bare ssh session** → disconnect kills it. Use tmux (or `nohup … &`, less good).
2. **Permissions: "UNPROTECTED PRIVATE KEY FILE"** → `chmod 600 ~/.ssh/id_* ~/.ssh/config`, `chmod 700 ~/.ssh`.
3. **Double expansion**: `ssh gpu1 echo $HOME` prints *your* home. Use single quotes: `ssh gpu1 'echo $HOME'`.
4. **rsync source slash**: `rsync -a bags gpu1:/data/` vs `rsync -a bags/ gpu1:/data/`. Dry-run (`-n`) first. `--delete` is destructive — dry-run mandatory.
5. **Putting bags in `/home` over NFS / copying bags with scp** — slow and not resumable; use rsync on the data disk.
6. **Using password login/agent forwarding (`-A`) carelessly** — prefer keys + `ProxyJump`, which doesn't expose your agent on the bastion.

## Check yourself
1. What does `ssh -G sim` show?  2. How do you reach CARLA running on `gpu1` from a local Python script?  3. Which command re-attaches or creates a tmux session?  4. Why `rsync` over `scp` for a 50 GB bag?  5. What does a trailing `/` on the rsync source do?

<details><summary>Answers</summary>

1. The fully resolved config for host `sim`.
2. `ssh -L 2000:localhost:2000 gpu1` (or `LocalForward` in config), then connect to `localhost:2000`.
3. `tmux new -As NAME`.
4. Resumable, only transfers differences, dry-run.
5. Copies the *contents* of the directory rather than the directory itself.
</details>

## Exercises
1. **(easy)** Generate an ed25519 key and view its public key (`cat ~/.ssh/id_ed25519.pub`). Don't share the private key.
2. **(medium)** Add a host `trainbox` with `ProxyJump` to `examples/ssh_config`, and confirm with `ssh -F examples/ssh_config -G trainbox`. Solution: `exercises/solutions/01.sh`.
3. **(medium)** Use `rsync -avn` to preview syncing `sandbox/av_ws/logs/` into a fresh temp dir, then do it, then change one log line and show that only that file is re-sent. Solution: `exercises/solutions/02.sh`.
4. **(hard)** Write `tunnel.sh <host> <port>...` that opens `ssh -N -L` for each port in the background, prints their PIDs, and cleans them up on `Ctrl-C` (`trap`).

## Recap
- `~/.ssh/config` + keys + `ProxyJump` = one-word access to every machine.
- tmux on the server for anything long; `-L` forwards for GUIs/simulators; `rsync -avn` for data.
- `ssh -G` to debug config; single-quote remote commands.

**Next:** [Lesson 7 — ROS 2 / AV workflow](../07-ros2-av-workflow/).
