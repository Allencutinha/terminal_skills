T=$(mktemp -d); mkdir "$T/A" "$T/B"
cp -r config "$T/A/"; cp -r config "$T/B/"
echo x > "$T/B/config/extra.yaml"; sed -i 's/13.9/14.5/' "$T/B/config/params.yaml"
(cd "$T" && diff -rq A B; rsync -rcn --itemize-changes --delete A/ B/)
