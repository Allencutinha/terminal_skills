cat logs/*.log | sed 's/^\[[^]]*\] \[[^]]*\] \[[A-Z]*\] //' | sort | uniq -c | sort -rn | head -3
