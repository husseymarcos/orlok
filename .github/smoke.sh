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
# A device has to outlive the connection that set it: across commands, a batch and a followed tab.
screen='[screen.width,devicePixelRatio,navigator.maxTouchPoints,document.title].join()'
echo '<title>One</title><a href=a.html target=_blank>Next</a>' > "$page/b.html"
is() { got=$("$orlok" eval "$screen" --name smoke); [ "$got" = "$1" ] || { echo "expected $1, got $got"; exit 1; }; }
"$orlok" open "$page/b.html" --device "iPhone 15" --name smoke
is 393,3,5,One
echo 'resize 400x700' | "$orlok" batch --name smoke
is 400,3,5,One
"$orlok" click Next --follow --name smoke
is 400,3,5,Smoke
"$orlok" emulate reset --name smoke
is 1280,1,0,Smoke
"$orlok" close --name smoke
"$orlok" open "$page/b.html" --phone --name smoke
is 360,3,5,One
"$orlok" close --name smoke
# So do a script and the clock, also when a batch changes them.
made() { got=$("$orlok" eval 'window.made+" "+new Date().getFullYear()+" "+document.title' --name smoke); [ "$got" = "$1" ] || { echo "expected $1, got $got"; exit 1; }; }
"$orlok" open "$page/b.html" --name smoke
"$orlok" script add 'window.made=1' --name smoke
"$orlok" clock freeze 2030-06-01 --name smoke
"$orlok" reload --name smoke
made "1 2030 One"
"$orlok" open "$page/b.html" --device "iPhone 15" --name smoke
made "1 2030 One"
"$orlok" click Next --follow --name smoke
"$orlok" reload --name smoke
made "1 2030 Smoke"
echo 'clock freeze 2031-06-01' | "$orlok" batch --name smoke
"$orlok" tab new "$page/b.html" --name smoke
made "1 2031 One"
"$orlok" close --name smoke
# A trace holds each command with its screenshot, console and network; a video holds the page moving.
"$orlok" open "$page/a.html" --name smoke
"$orlok" trace start "$page/trace.html" --name smoke
"$orlok" type Name Ana --name smoke
"$orlok" click Save --name smoke
"$orlok" trace stop --name smoke
grep -q "click Save" "$page/trace.html"
grep -q "Ana" "$page/trace.html"
"$orlok" video start --name smoke
"$orlok" eval "document.body.style.background='red'" --name smoke
"$orlok" video stop "$page/v.webm" --name smoke
[ -s "$page/v.webm" ]
"$orlok" close --name smoke
echo "smoke test passed"
