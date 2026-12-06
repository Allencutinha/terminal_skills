rg --no-filename '\[WARN\]' logs | awk '{print $2}' | sort -u
