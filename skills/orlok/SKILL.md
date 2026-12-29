---
name: orlok
description: Drive a real persistent Chrome browser from the shell using Orlok to inspect pages, click/type/test flows, check console/network errors, mock requests, and capture screenshots, traces, or videos. Use whenever you need to verify web UI changes, reproduce browser bugs, or interact with a live web app.
---

# Orlok — Agent Browser Playbook

Orlok keeps a real Chrome open between shell commands. Prefer Orlok over one-off Playwright/Puppeteer scripts for interactive browsing and verification.

## Setup & Self-Diagnosis

If `orlok` fails to launch Chrome:
```sh
orlok doctor        # checks Chrome path, container sandbox, ffmpeg, active sessions
orlok install       # downloads chrome-headless-shell into ~/.cache/orlok/chrome
```
Inside Docker/containers, set `ORLOK_NO_SANDBOX=1`. Run `orlok <cmd> --help` for concise per-command flags.

## Core Agent Loop

1. **Open the page** (use `--name` + `--share` when multiple agents run concurrently):
   ```sh
   orlok open localhost:3000/cart --name feat --share dev
   ```
2. **Inspect cheaply** — avoid dumping huge pages into context:
   ```sh
   orlok see --interactive            # controls, headings, alerts only (skips body text)
   orlok see --find "Checkout"        # searches the whole page (even past 200 items) with context
   orlok see --in "Order summary"     # scopes output to one section, modal, or table
   ```
   Every line gets a short ref (`e5`). Prefer `eN` refs from the last `see` — they target the exact DOM node and fail cleanly as stale if the element leaves the page.
3. **Act with real browser input**:
   ```sh
   orlok type Email ana@example.com
   orlok click e5
   orlok select Country "United States"
   orlok press Enter
   ```
   Locators also accept `role=button[name="Save"]`, `label=Email`, `placeholder=Search`, `testid=pay`, `text="Go"`, `css=#save`, and `--in PART` / `--nth N`.
4. **Verify what changed** without re-reading the whole page:
   ```sh
   orlok see --changes                # only lines added/removed since the last see
   orlok expect "Order placed" visible
   orlok expect url "*/confirmation/*"
   ```
5. **Check for silent failures**:
   ```sh
   orlok console error                # JS errors + failed network requests
   orlok network                      # numbered request list; `orlok network N` for headers/body
   ```
6. **Capture evidence** when needed:
   ```sh
   orlok shot after.png               # or --full, --el TEXT
   orlok trace start && ... && orlok trace stop trace.html
   ```
7. **Always clean up** when done (each browser holds memory):
   ```sh
   orlok close                        # or `orlok close --all` / `orlok sessions`
   ```

## High-Value Patterns

- **Batching for speed:** Pipe multiple commands into `orlok batch` over one connection.
- **Structured output:** Add `--json` to any command (`see` returns `result.items[]`, `network`/`console` return `result.entries[]`, `tabs` returns `result.tabs[]`).
- **Mocking & debugging:** `orlok route add "*/api/pay" --status 500 --body '{"err":"boom"}'`, `orlok clock freeze 2030-01-31T09:00`, `orlok emulate phone`, `orlok emulate offline` (blocks real `fetch`; `emulate online` restores it).
- **Hostile pages:** dialogs are dismissed by default mid-command (`orlok dialog accept` / `orlok dialog prompt TEXT` to answer them); a never-ending request or event stream settles after ~3 s stuck (10 s hard note) instead of hanging you — and `wait`/`expect --timeout MS` fail at your own budget. If a frame navigates, stay in it and keep commanding; `frame top` exits.
- **Human handoff:** `orlok open URL --headed` (or `--profile ./login`) lets a person complete 2FA/CAPTCHA while you keep driving the same session.
- **Keep a flow as a regression test:** Save commands in a `.test` file and run `orlok test tests/`.
