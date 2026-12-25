#!/bin/sh
# Runs the tests. Without ORLOK_CHROME, the ones that need a browser are listed as skipped.
set -eu
cd "$(dirname "$0")"
if [ -n "${ORLOK_CHROME:-}" ]; then exec blood test "$@"; fi
blood test --skip-tag browser "$@"
blood test --tag browser --list | sed -n 's/^orlok\.\(.*\) (depth .*/skipped \1: ORLOK_CHROME is not set/p'
