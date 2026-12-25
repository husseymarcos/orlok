#!/bin/sh
# Drives a browser with a built program: ./smoke.sh ./orlok
set -eu
orlok=$1
page=$(mktemp -d)
trap '"$orlok" close --name smoke >/dev/null 2>&1 || :; rm -rf "$page"' EXIT
echo '<title>Smoke</title><label>Name <input></label><button onclick="document.title=document.querySelector(`input`).value">Save</button>' > "$page/a.html"
"$orlok" open "$page/a.html" --name smoke
"$orlok" type Name Ana --name smoke
"$orlok" click Save --name smoke
[ "$("$orlok" title --name smoke)" = Ana ]
"$orlok" shot "$page/a.png" --name smoke
[ -s "$page/a.png" ]
"$orlok" close --name smoke
echo "smoke test passed"
