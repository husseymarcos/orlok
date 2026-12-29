#!/bin/sh
# Runs the tests. Without ORLOK_CHROME (or an auto-detected Playwright headless shell),
# the ones that need a browser are listed as skipped. Pass ORLOK_CHROME= to force skipping.
set -eu
cd "$(dirname "$0")"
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
if [ -n "${ORLOK_CHROME:-}" ]; then
    if [ "$(uname -s)" = "Linux" ] && [ -z "${ORLOK_NO_SANDBOX+x}" ]; then
        ORLOK_NO_SANDBOX=1
        export ORLOK_NO_SANDBOX
    fi
    exec blood test "$@"
fi
blood test --skip-tag browser "$@"
blood test --tag browser --list | sed -n 's/^orlok\.\(.*\) (depth .*/skipped \1: ORLOK_CHROME is not set/p'
