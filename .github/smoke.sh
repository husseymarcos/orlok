#!/bin/sh
# Drives a browser with a built program: ./smoke.sh ./orlok
set -eu
orlok=$1
page=$(mktemp -d)
trap '"$orlok" close --name smoke >/dev/null 2>&1 || :; rm -rf "$page"' EXIT
echo '<title>Smoke</title><label>Name <input></label><button onclick="document.title=document.querySelector(`input`).value">Save</button>' > "$page/a.html"
"$orlok" --version | grep -F "orlok "
"$orlok" --help | grep -F "usage: orlok"
"$orlok" see --help | grep -F -- "--interactive"
"$orlok" doctor | grep -F "chrome: ok"
"$orlok" open "$page/a.html" --name smoke
"$orlok" sessions | grep -F "smoke"
"$orlok" see --interactive --json --name smoke | grep -F '"items":['
"$orlok" type Name Ana --name smoke
"$orlok" click Save --name smoke
[ "$("$orlok" title --name smoke)" = Ana ]
"$orlok" url --name smoke --json | grep -F '"ok":true,"command":"url","exit":0'
if "$orlok" click Missing --name smoke --json >"$page/missing.json" 2>/dev/null; then echo "click Missing should exit 1"; exit 1; fi
grep -F '"ok":false,"command":"click","exit":1' "$page/missing.json"
grep -F '"message":"can'"'"'t find \"Missing\" on the page; run: orlok see"' "$page/missing.json"
if "$orlok" bogus --json >"$page/bogus.json" 2>/dev/null; then echo "bogus should exit 2"; exit 1; fi
grep -F '"exit":2' "$page/bogus.json"
# --json as an option value stays a value (plain text error, nothing on stdout).
if "$orlok" open x --size --json >"$page/lit.txt" 2>"$page/lit.err"; then echo "--size --json should fail as a size"; exit 1; fi
[ ! -s "$page/lit.txt" ]
grep -F 'is not a size' "$page/lit.err"
# --in before the command, and batch stdin through --json.
"$orlok" --in css=body click Save --name smoke --json | grep -F '"ok":true,"command":"click","exit":0'
printf 'url\ntitle\n' | "$orlok" batch --name smoke --json | grep -F '"ok":true,"command":"batch","exit":0'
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
"$orlok" open "$page/b.html" --name smoke
"$orlok" expect title One --name smoke
"$orlok" expect Next visible --name smoke
"$orlok" shot "$page/b.png" --name smoke
"$orlok" expect shot "$page/b.png" --timeout 5000 --name smoke
if "$orlok" expect Nope visible --timeout 300 --name smoke 2>/dev/null; then echo "expect Nope visible should have failed"; exit 1; fi
"$orlok" close --name smoke
# Test files: setup runs before each file, files run in parallel sessions, failures keep artifacts.
mkdir -p "$page/suite"
printf '<title>Smoke</title><button id=go onclick="document.title='\''Done'\''">Go</button>' > "$page/suite/page.html"
printf 'open %s/suite/page.html\n' "$page" > "$page/suite/setup.txt"
printf 'click Go\nexpect title Done\n' > "$page/suite/good.test"
printf 'expect MissingThing visible --timeout 300\n' > "$page/suite/bad.test"
if "$orlok" test "$page/suite" --out "$page/results" --workers 2 --retries 1 >"$page/test.out" 2>&1; then echo "test with a failing file should exit 1"; exit 1; fi
grep -F 'tests="2" failures="1"' "$page/results/results.xml"
grep -F '(tried 2 times)' "$page/results/results.xml"
[ -s "$page/results/failures/bad.png" ]
[ -s "$page/results/failures/bad.console.log" ]
[ -s "$page/results/failures/bad.network.log" ]
[ -s "$page/results/logs/good.log" ]
if [ -e "$page/results/failures/good.png" ]; then echo "a passing file should keep no screenshot"; exit 1; fi
"$orlok" test "$page/suite" --out "$page/results2" --grep good >/dev/null
grep -F 'tests="1" failures="0"' "$page/results2/results.xml"
# Shard 1 of 2 over the sorted files (bad.test, good.test) runs only bad.test.
if "$orlok" test "$page/suite" --out "$page/results3" --shard 1/2 --report "$page/shard.xml" >/dev/null 2>&1; then echo "the shard's failing file should exit 1"; exit 1; fi
grep -F 'classname="bad.test"' "$page/shard.xml"
if grep -F 'classname="good.test"' "$page/shard.xml"; then echo "shard 1/2 should not run good.test"; exit 1; fi
echo "smoke test passed"
