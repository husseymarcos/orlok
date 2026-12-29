#!/bin/sh
# Times the orlok CLI against local test pages and prints a Markdown table
# (median/min/max ms per command). Builds a release binary into a temp dir,
# drives one named session and closes it on exit. BENCH_RUNS sets the run
# count per command (default 9; use an odd number for a true median).
set -eu
cd "$(dirname "$0")"

RUNS=${BENCH_RUNS:-9}
case "$RUNS" in
    ''|*[!0-9]*) RUNS=9 ;;
esac
if [ "$RUNS" -lt 1 ]; then RUNS=9; fi

TMP=$(mktemp -d)
NAME="bench$$"
BIN="$TMP/orlok"
cleanup() {
    "$BIN" --name "$NAME" close >/dev/null 2>&1 || true
    rm -rf "$TMP"
}
trap cleanup EXIT INT TERM

if [ -z "${ORLOK_CHROME+x}" ]; then
    for candidate in \
        "$HOME"/.cache/ms-playwright/chromium_headless_shell-*/chrome-headless-shell-linux64/chrome-headless-shell \
        "$HOME"/.cache/ms-playwright/chromium_headless_shell-*/chrome-linux/headless_shell; do
        if [ -x "$candidate" ]; then
            ORLOK_CHROME="$candidate"
            export ORLOK_CHROME
            break
        fi
    done
fi
if [ -z "${ORLOK_CHROME:-}" ]; then
    echo "bench.sh: no Chrome found; run 'orlok install' or set ORLOK_CHROME" >&2
    exit 1
fi
if [ "$(uname -s)" = "Linux" ] && [ -z "${ORLOK_NO_SANDBOX+x}" ]; then
    ORLOK_NO_SANDBOX=1
    export ORLOK_NO_SANDBOX
fi
export ORLOK_IDLE=0

echo "building release binary..." >&2
blood build orlok.main --release -o "$BIN" >/dev/null

cat > "$TMP/simple.html" <<'EOF'
<title>Bench</title>
<label>Mail <input id=m></label>
<button id=inc onclick="window.n=(window.n||0)+1">Inc</button>
EOF
awk 'BEGIN{print "<title>Big</title><h1>Big</h1>"; for(i=1;i<=3000;i++) printf "<div>Filler %d</div>\n", i; print "<button id=end>EndBtn</button>"}' > "$TMP/big.html"
printf 'eval 1+1\neval 1+1\neval 2+2\neval 2+2\neval 3+3\n' > "$TMP/batch.txt"

now_ms() { date +%s%N | cut -c1-13; }

report() {
    label=$1
    n=$2
    sorted=$(sort -n "$TMP/times.txt")
    med=$(echo "$sorted" | sed -n "$(( (n + 1) / 2 ))p")
    min=$(echo "$sorted" | sed -n '1p')
    max=$(echo "$sorted" | sed -n "${n}p")
    printf '| `%s` | %s | %s | %s |\n' "$label" "$med" "$min" "$max"
}

timeit() {
    label=$1
    shift
    : > "$TMP/times.txt"
    i=1
    while [ "$i" -le "$RUNS" ]; do
        t0=$(now_ms)
        "$@" >/dev/null 2>&1
        t1=$(now_ms)
        echo $((t1 - t0)) >> "$TMP/times.txt"
        i=$((i + 1))
    done
    report "$label" "$RUNS"
}

cores=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo "?")
echo "machine: $(uname -srm), $cores cores; runs per command: $RUNS"

t0=$(now_ms)
"$BIN" --name "$NAME" open "file://$TMP/simple.html" >/dev/null
t1=$(now_ms)
echo "cold open (includes Chrome launch): $((t1 - t0)) ms"

# Warm up the daemon and page before timing.
"$BIN" --name "$NAME" eval 1+1 >/dev/null
"$BIN" --name "$NAME" see >/dev/null

echo
echo "| Command | median ms | min ms | max ms |"
echo "|---|---:|---:|---:|"
timeit "eval 1+1" "$BIN" --name "$NAME" eval 1+1
timeit "see" "$BIN" --name "$NAME" see
timeit "click Inc" "$BIN" --name "$NAME" click Inc
timeit "type Mail" "$BIN" --name "$NAME" type Mail bench@example.com
timeit "expect Inc visible" "$BIN" --name "$NAME" expect Inc visible
timeit "shot" "$BIN" --name "$NAME" shot "$TMP/shot.png"
timeit "open (warm)" "$BIN" --name "$NAME" open "file://$TMP/simple.html"

: > "$TMP/times.txt"
i=1
while [ "$i" -le "$RUNS" ]; do
    t0=$(now_ms)
    "$BIN" --name "$NAME" batch < "$TMP/batch.txt" >/dev/null 2>&1
    t1=$(now_ms)
    echo $((t1 - t0)) >> "$TMP/times.txt"
    i=$((i + 1))
done
report "batch (5 commands)" "$RUNS"

"$BIN" --name "$NAME" open "file://$TMP/big.html" >/dev/null
timeit "see (3000-node page)" "$BIN" --name "$NAME" see
timeit "see --find (3000-node page)" "$BIN" --name "$NAME" see --find "Filler 2999"
timeit "click (3000-node page)" "$BIN" --name "$NAME" click EndBtn
