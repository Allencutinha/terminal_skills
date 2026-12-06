for f in logs/*.log; do echo "$(basename $f) $(grep -m1 ERROR $f | cut -d']' -f1 | tr -d '[')"; done
