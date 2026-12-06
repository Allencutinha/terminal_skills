cd "$(dirname "$0")/../../../sandbox/av_ws"
D=$(mktemp -d)/logs/
rsync -a logs/ "$D"
cp -a logs /tmp/logs_copy_$$ && echo "[0.0] [x] [INFO] edit" >> /tmp/logs_copy_$$/run_001.log
rsync -avn /tmp/logs_copy_$$/ "$D" | grep '\.log'
