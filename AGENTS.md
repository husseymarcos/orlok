This is a Blood package (`package.blood` + `.blood` files).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `./test.sh` after code edits (skip for docs-only edits; both auto-sync disk). `./test.sh` auto-detects Playwright's `chrome-headless-shell` and defaults `ORLOK_NO_SANDBOX=1` on Linux (pass `ORLOK_CHROME=` to skip browser tests); tag new browser tests `@tag("browser")` and start them with `browser()`.
