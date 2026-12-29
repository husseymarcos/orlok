[![BloodPkg](https://bloodpkg.org/badge/husseymarcos/orlok.svg)](https://bloodpkg.org/pkg/husseymarcos/orlok/)

<p align="center">
  <img src="brand/banner.svg" alt="Orlok — the browser your agent drives. A terminal shows orlok open, see, click, expect and console commands running against localhost." />
</p>

<h1 align="center">Orlok</h1>

<p align="center">
  <strong>The browser your agent drives.</strong><br/>
  A real Chrome that stays open between commands, from any shell, for any agent —
  and the people who check its work.
</p>

The agent opens a page, looks at it, acts, checks what changed and leaves evidence behind:

```sh
orlok open localhost:3000/cart --name feat --share dev
orlok see --find checkout            # only the lines that matter, each with a ref like e5
orlok click "Add product"
orlok expect "css=.cart-count" text "1"
orlok console error                  # anything red while the command ran?
orlok network 3                      # what failed, if anything
orlok shot cart.png
```

## Quick start

**1. Install** (macOS Apple silicon, Linux x86_64 — or see [binaries & building from source](#install)):

```sh
brew install husseymarcos/tap/orlok
orlok install   # optional: downloads chrome-headless-shell if no Chrome is installed
orlok doctor
```

**2. Wire it into your agent** (Claude Code, Codex, OpenCode, Cursor, etc.) — copy [skills/orlok/SKILL.md](skills/orlok/SKILL.md) into your agent's skills directory, or add this to `AGENTS.md` / `CLAUDE.md`:

```markdown
- Use `orlok` to inspect and verify web pages (`orlok open URL`, `orlok see --interactive`,
  `orlok click e5`, `orlok see --changes`, `orlok console error`, `orlok network`, `orlok close`).
- Run `orlok <cmd> --help` for flags and `orlok doctor` if Chrome fails to start.
```

## How it works

Chrome stays open between commands, so the page, the login and the form you were filling in are
still there. Each command is short and returns in a few milliseconds, so the agent can change its
mind after every step instead of sending a blind script; `batch` sends several commands over one
connection when speed matters more. Elements are found by the text a person would read, and clicks
and typing go through Chrome's real input, not a script. Each command waits for the page to finish
loading.

`see` gives every line a short reference (`e5`) that all commands accept, so two buttons called
"Go" stay apart without `--nth`; a reference whose element has left the page fails as stale
instead of pressing whatever replaced it. `see --interactive` skips body prose and images so large
apps stay compact, `see --in "Order summary"` scopes the view to one section or modal, `see --find TEXT`
searches the full page (even past 200 items) with a line of context around each match, and
`see --changes` shows only what appeared or disappeared since the last `see`. Icon-only buttons and
ARIA states (`expanded`, `collapsed`, `selected`, `current`, `invalid`) are included too.

Wherever text works, so do `role=button[name="Go"]`, `label=Email`, `placeholder=Search`,
`testid=pay`, exact `text="Go"` or a pattern like `text=/^go$/i`, and `css=#save`. Add
`--in "Order summary"` to look only inside one part of the page, such as a section or a table row.
Open shadow roots and the selected iframe are searched too; one `css=` selector can't cross from
a page into a shadow root. `see` also lists the contents of iframes from this site (indented; use
`frame` for one from another site) and the page's plain text.

Every command takes `--json` and uses exit codes, so any agent or script can drive Orlok without an
SDK. There is nothing to wire up: if it has a shell, it has a browser.

## What Orlok is for

- **Verify the web work it just did.** This is the normal session: open the local page, `see` what
  is there, fill and click, `expect` the result, read `console` and `network`, take a `shot`. The
  agent checks its own feature before saying it is done.
- **Diagnose a bug on a page.** Reproduce it with `emulate --phone`, `route --delay`, `clock`,
  `console`, `network` and a saved `HAR`; hand over a `trace` or a `video` that shows what happened.
- **Hand a step to a person.** `--headed` shows the real window; the human logs in, solves the
  CAPTCHA or points at the bug; the agent keeps using the same session. `attach` drives the
  Chrome you already have open, `--profile` keeps a login between runs, and `record` turns what
  the person did into commands that can be replayed.
- **Keep what it learned.** When an exploratory flow should stay working, save the same commands
  as a `.test` file and run them with sharding, retries, a JUnit report and failure artifacts. See
  [When you want it to repeat](#when-you-want-it-to-repeat-test-files).
- **Run several agents at once.** `--name` gives each task its own session; `--share GROUP` puts
  them in one Chrome with separate cookies, storage, downloads and tabs.

Orlok is not a Playwright replacement and does not try to run existing browser test suites
unchanged. It speaks only Chrome DevTools Protocol: one engine, real Chrome, deep coverage of what
a real browser does. For cross-browser test suites, use [Playwright](https://playwright.dev).

## Commands

- **Navigation & tabs:** `open` (`--profile DIR`), `attach PORT`, `back`, `forward`, `reload`, `resize WxH`, `tabs`, `tab N|new|close`, `frame SEL|top`
- **Interaction:** `click` (`--follow` goes to the tab it opens), `dblclick`, `rightclick`, `hover`, `drag`, `drop` (`--path FILE`, `--data TYPE=VALUE`), `type` (`--append`; without a field it types into whatever has focus), `select`, `check`/`uncheck`, `upload`, `press` (supports chords like `Control+a`, `Shift+Tab`), `scroll`, `record` (prints what a person does in a `--headed` window as commands for `batch`)
- **Keyboard & mouse:** `keydown`/`keyup KEY`, `mousemove X Y`, `mousedown`/`mouseup [left|right|middle]`, `mousewheel DX DY`, for canvas apps, games and maps
- **Inspection & capture:** `see` (`--interactive`, `--find TEXT`, `--in PART`, `--changes`), `url`, `title`, `text`, `html`, `wait` (`--gone`, `--url`, `--timeout`), `expect` (checks that retry, below), `shot` (`--full`, `--scale`, `--el`), `pdf`, `downloads`, `console` (`error|warning|clear`), `network`, `eval`, `trace start|stop FILE.html` (every command with its screenshot, console and network in one HTML file), `video start|stop FILE.webm|FILE.png` (record the page as a video), `locator` (the best way to refer to an element, outlined on the page; `locator clear` removes the outline)
- **State, emulation & mocking:** `cookies` (`get|set|delete|clear`, `--domain`), `storage` (`get|set|delete|clear`, `--session`), `state save|load`, `header`, `emulate` (`dark|light|print|screen|offline|phone|geo|tz|ua|reduced-motion|forced-colors|contrast|locale|permissions|reset`), `route` (mock/abort requests), `script`, `clock`, `auth`, `dialog`, `batch` (multi-step stdin over one connection), `test DIR` (run `*.test` files in parallel, below), `sessions` (list active sessions), `doctor` (check Chrome, sandbox and ffmpeg), `install` (download `chrome-headless-shell`), `help [CMD]` / `CMD --help`, `version`, `close` (`--all`)

### Checks that wait

`expect` retries until the check passes or `--timeout MS` runs out (default 10000, like `wait`). `--not` flips a check: it waits until the check stops holding. A failure prints what was expected and what was found, and exits 1.

```sh
orlok expect "Pay" visible
orlok expect "css=.spinner" hidden --timeout 3000
orlok expect css=#total text "Total: 12"
orlok expect Email value ana@example.com
orlok expect "css=.item" count 3
orlok expect url "*/checkout/*"
orlok expect title "Your cart"
orlok expect shot baseline.png
```

- Element checks take the same locators as other commands, with `--in`, `--nth` and `--frame`. The checks are the words above: `visible`, `hidden`, `enabled`, `disabled`, `checked`, `unchecked`, `text VALUE` (a case-insensitive substring of the element's text, or a `/pattern/flags`), `value VALUE` (exact, or a pattern; for a `<select>`, the option's value or text counts) and `count N` (the best matches, visible or not; a `css=` selector counts every match).
- `expect url|title PATTERN` checks the page itself. A pattern is a substring, a glob with `*` (URL only), or a `/pattern/flags`.
- `expect shot FILE.png` captures the page (with `--shot`'s `--full`, `--scale` and `--el`) and compares every pixel with the saved PNG. On a mismatch it writes the differing pixels in red, the rest dark, to `FILE.diff.png` (or `--diff FILE`) and fails. Save a baseline once with `orlok shot FILE.png`. JPEG baselines are not compared: they are lossy.
- For example, a failure looks like: `expected "css=#total" text to contain "Tax", found: "Total: 12"`.

## Working with a person

A visible window lets a person do the steps an agent cannot: log in, answer 2FA, read a code or
point at what is wrong. The session stays the same, so the agent continues from there.

```sh
orlok open localhost:3000 --headed
```

`--headed` launches a visible browser window, and Orlok never closes that window for you. Without a
URL, `record` watches the page that is already open.

### Recording what a person does

`orlok record https://example.com --headed` opens a visible window and prints one Orlok command for each thing done there — clicks, typing, selects, checkboxes, drags, and key presses such as Enter — ready to save for `batch`. Each element is outlined as it is taken down. Stop with Ctrl-C, by closing the window, or from another terminal with `orlok record stop`. With no URL it records the page that is already open.

```sh
orlok record https://shop.test --headed > flow.txt   # use the window, then stop it
orlok batch < flow.txt
```

- A navigation nobody clicked for gets its own `open` line; one a click caused is left to that click, so replaying does not open the page twice.
- Typed values are printed as they are, passwords included: keep the file like a secret. Text typed across lines becomes one line with spaces.
- Recording listens to the top page, not inside iframes. Hovering, scrolling and file uploads are not recorded.
- `orlok locator "Pay"` prints the best way to refer to an element — a test id first, then role and name, a field's label, exact text, or a CSS selector — verifies it finds that element, and outlines it. Give the printed line to `click`/`type` as it is, `--nth` included when it prints one.

### Your own Chrome, or a kept login

`attach` drives a Chrome that is already open, on the tab last used there. Start that Chrome with a
debugging port and a folder of its own:

```sh
google-chrome --remote-debugging-port=9222 --user-data-dir="$HOME/chrome-debug"
orlok attach 9222
orlok see
orlok close                              # only disconnects; Chrome and its tabs stay open
```

`open URL` then loads in that tab; use `tab new URL` to leave it as it is. Downloads go where that Chrome
puts them, not to `orlok downloads`.

`--profile` keeps cookies and logins in a folder for next time. Orlok never deletes that folder:

```sh
orlok open example.com/login --profile ./shop-login
orlok close
orlok open example.com --profile ./shop-login
```

- Pass it each time `open` starts Chrome; without it you get an empty profile.
- One browser at a time can use a folder. A second one is refused.
- Cookies without an expiry date are lost when Chrome closes, as in any browser.
- Use a folder made for Orlok, not your everyday Chrome's: Orlok turns off extensions and the system
  keyring, so logins saved there may not work.
- Anyone who can read the folder can use its logins. Keep it out of git.

## Before the page loads

These need an open browser (`orlok open about:blank` will do), apply to every later page and new
tab, and last until `close`.

```sh
orlok script add "window.flags={beta:true}"  # or a FILE.js; runs before the page's own scripts
orlok clock freeze 2030-01-31T09:00          # the date stands still; timers keep running
orlok clock advance 30m                      # moves the date, and timers that are now due fire once
orlok clock set 2030-01-31T09:00             # the date runs on from here; `clock reset` undoes it
orlok auth ana made-up-password localhost:3000
orlok open https://localhost:8443 --insecure
orlok open example.com --proxy user:made-up-password@proxy.test:8080
```

- Each script runs inside a function: write `window.x = 1`, not `var x = 1`, to share a value.
- `clock` changes `Date`, `setTimeout` and `setInterval`, not `performance.now()`, `Intl` defaults,
  `Temporal` or workers.
- `auth` answers any site that asks, unless you name one. Chrome remembers a login that worked:
  to use another one on the same site, `close` first.
- `--insecure` accepts self-signed certificates until `close`. It is off unless you ask for it.
- `--proxy` is chosen when Chrome starts, and also carries requests to `localhost`. Write special
  characters in the password as `%40`.
- They don't reach frames from another site, or a window a page opens by itself until you switch
  to it with `--follow` or `tab N` and reload.

## JSON output and exit codes

Every command accepts `--json`. It prints exactly one JSON object on stdout and nothing on
stderr, so scripts never parse the text output:

```sh
$ orlok click Save --json
{"ok":true,"command":"click","exit":0,"result":{"text":"clicked Save  (https://shop.test/cart)"},"notes":[]}
$ orlok click Missing --json; echo $?
{"ok":false,"command":"click","exit":1,"error":{"message":"can't find \"Missing\" on the page; run: orlok see"},"notes":[]}
1
```

- `ok` and `exit` say whether the command worked; `command` is the command word.
- `result.text` is what the command prints without `--json`, minus its trailing newline
  (`""` when it prints nothing, like `close`). Multi-line output keeps its newlines.
- `error.message` is the usual `orlok: ...` error without the prefix. When a command printed
  something before failing (a click whose `--shot` then fails), that text is in `error.text`.
- `notes` holds the other stderr lines of the run: page errors and hints such as several
  elements matching one text.

Exit codes are the same with and without `--json`:

| Code | Meaning |
|---|---|
| 0 | The command worked. |
| 1 | The command failed: not found, timed out, a Chrome or page error, or an invalid option value. |
| 2 | Usage error: no command, an unknown command, or the wrong number of arguments. Without `--json` this prints the usage text; with `--json` it is the `error.message`. |

`batch --json` prints one object for the whole batch: `result.text` is the combined output,
and a failing line stops the batch with that line's error in `error.message`.

`see --json`, `tabs --json`, `network --json` and `console --json` also include structured fields
alongside `result.text`: `items` (with `ref`, `kind`, `text`, `depth`) plus `url`/`title` for `see`,
`tabs` for `tabs`, and `entries` for `network` and `console`.

## When you want it to repeat: test files

The session above is exploratory. When a flow proved worth keeping, save the same commands as a
`.test` file and let Orlok run it on every change. A test file is the commands you would type, one
per line; `#` starts a comment. There is no SDK and no build step.

`orlok test DIR` runs every `*.test` file under DIR (subfolders included, in path order) and reports one result per file. An optional `setup.txt` beside the tests runs before every file, in the same session, so a login done there is there for the steps. Each file gets its own browser session in one shared Chrome (the `open --share` machinery): its cookies, storage, downloads and tabs start empty and stay its own, and a retry starts from an empty session again. Files run in parallel, `--workers N` at a time (by default 2 to 8, scaled to the CPU count). Steps run in the folder that holds the file, so `expect shot baseline.png` finds the baseline beside the test; an `open` URL is written as usual (an absolute path, `localhost:3000`, a full address). The runner owns the session, so `batch`, `close`, `tab`, `tabs`, `attach` and `test` cannot be steps, and neither can `--name`, `--share`, `--profile`, `--headed` or `--proxy`. A step may start with `orlok`, which is ignored. Two comment directives tune a file: `# name: TEXT` sets its report name (default: the file name) and `# retries: N` overrides `--retries` for that file. A file that cannot be read as steps fails with the reason and its line number, without stopping the others.

```sh
# tests/setup.txt
open localhost:3000/login
type Email ana@example.com
click "Sign in"
wait Dashboard
```

```sh
# tests/cart.test
# name: add to cart
click "Add product"
expect "Checkout" visible
click Checkout
expect url "*/checkout/*"
expect shot checkout.png
```

| Option | Meaning |
|---|---|
| `--grep TEXT` | Only files whose relative path or name contains TEXT (case-insensitive). |
| `--shard I/N` | Only shard I of N: of the filtered files in path order, file j (from 0) goes to shard `j % N + 1` on every machine, so run `--shard 1/4` … `--shard 4/4` on four machines and merge the reports. |
| `--workers N` | Files at once (default: 2 to 8, scaled to the CPU count). |
| `--retries N` | Retry a failed file N more times, each time in a fresh session (default 0; `# retries:` in a file wins). |
| `--out DIR` | Folder for the report and failure artifacts (default `test-results`). |
| `--report FILE` | Where the JUnit report goes (default `DIR/results.xml` inside `--out`). |
| `--timeout MS` | Give up on a file (all its tries) after MS; its log is kept. |

It writes a JUnit report (`testsuites`/`testsuite`/`testcase`, one testcase per file, `failure` with the message for a failed file) and, per failure, `DIR/failures/NAME.png`, `NAME.console.log` and `NAME.network.log` from the last try, named after the file's path (`auth/login.test` becomes `auth__login`). Every file's step output is in `DIR/logs/NAME.log`. Exit is 1 when any file failed, 0 when all passed (a filter or shard that matches nothing passes with an empty report); `--json` wraps the summary as usual.

```sh
orlok test tests --workers 4 --retries 1        # inspect test-results/results.xml
orlok test tests --shard 2/4 --report shard2.xml
orlok test tests/cart.test                       # one file
```

## Install

You need [`chrome-headless-shell`](https://googlechromelabs.github.io/chrome-for-testing/) or a current Chrome/Chromium/Brave/Edge; run `orlok install` to download `chrome-headless-shell` automatically, `orlok doctor` to check your setup, or set `ORLOK_CHROME`.

Orlok is only for Chrome and Chromium-based browsers: it speaks the Chrome DevTools Protocol and does not support Firefox, Safari or WebKit. For those, use [Playwright](https://playwright.dev).

**Homebrew (macOS Apple silicon, Linux x86_64):**

```sh
brew install husseymarcos/tap/orlok
orlok install   # optional: downloads chrome-headless-shell if no Chrome is installed
orlok doctor
```

Ready-made programs for Linux (`x86_64`, `arm64`) and
macOS (Apple silicon) are also on the [releases page](https://github.com/husseymarcos/orlok/releases):

```sh
curl -fsSL https://github.com/husseymarcos/orlok/releases/latest/download/orlok-linux-x86_64.tar.gz | tar -xz orlok   # or orlok-linux-arm64, orlok-macos-arm64
```

To build it yourself, install [Blood](https://blood-lang.org) 0.0.19+:

```sh
git clone https://github.com/husseymarcos/orlok
cd orlok
blood build orlok.main --release -o ./orlok
```

`./test.sh` runs the tests (browser tests included when a Chrome is found, as above). `./bench.sh`
times the CLI itself against local pages, and `blood bench` times the pure helpers it leans on
(PNG encode/decode, glob matching, batch decoding); see [Speed](#speed).

Orlok looks for the browser in your `PATH` and in Playwright's downloads. Set `ORLOK_CHROME`
to use another one. Run `orlok` alone to see every command and option.

## Speed

Each number below is a wall-clock CLI invocation (process start included) against local test
pages at 1280x800, median of 9 runs on a 4-core Linux x86_64 machine. Reproduce or re-measure
on your own machine any time:

```sh
./bench.sh            # CLI timings like the table below (BENCH_RUNS=N changes the run count)
blood bench           # pure helpers: png encode/decode, adler32, glob match, batch decode
```

The first `open` also launches Chrome itself (about 1.2 s cold here); every later command
reuses the open browser.

| Command | Median |
|---|---|
| `orlok eval 1+1` | **36 ms** |
| `orlok see` | **28 ms** |
| `orlok click` | **84 ms** |
| `orlok type` | **105 ms** |
| `orlok expect TEXT visible` | **32 ms** |
| `orlok shot` (PNG) | **68 ms** |
| `orlok open` (warm) | **53 ms** |
| `orlok batch` (5 commands, 1 connection) | **55 ms** |
| `orlok see` (3000-node page) | **47 ms** |
| `orlok see --find` (3000-node page) | **60 ms** |
| `orlok click` (3000-node page) | **45 ms** |

## Good to know

- `--phone` is a 360x740 screen with 3 pixels per point, touch, mobile layout and the user agent of Safari on iOS 26.
  `--device "iPhone 15"` emulates a real one: iPhone SE, 15, 15 Pro Max and 17, Pixel 8, Galaxy S24, iPad Mini and
  iPad Air, at the size of their full screen. Either lasts until `orlok emulate reset`, which also brings back the
  size from before.
- Screenshots have the pixel density of the emulated device. `--scale 1` makes them smaller.
- `orlok emulate permissions geolocation,camera=denied` answers permission prompts ahead of time.
- Chrome closes by itself after 15 minutes without a command, and its cookies go with it. Files it
  downloaded stay until the next `open`. Set `ORLOK_IDLE` to other minutes, or to 0 to keep it open.
  A `--headed` window is never closed for you. After `attach`, only the session ends.
- `keydown` and `mousedown` hold until `keyup` and `mouseup`, also for the commands in between:
  `keydown Shift`, then `click`, is a Shift-click. `mousewheel` and `mousedown` act where the last
  `mousemove`, `hover` or `click` left the pointer. A new tab starts with nothing held.
- For elements with `draggable=true`, use `drag`: Chrome stops sending mouse events once such a drag starts.
- `state load` fills localStorage for every site in the file right away, so you can run it before
  opening any of them. `state save` writes every site visited since Chrome started.
- `cookies set NAME VALUE [URL_OR_DOMAIN]` takes `--http-only`, `--secure`, `--same-site Strict|Lax|None`
  and `--expires` with a Unix time in seconds (Chrome keeps cookies for 400 days at most). Without an
  address, the cookie is for the open page.
- `--domain example.com` limits `cookies`, `cookies get`, `cookies delete` and `cookies clear` to that
  domain and its subdomains. Without it, `cookies delete NAME` deletes that cookie on every site.
- An element that is moving is pressed once it stops, or after 5 seconds if it never does.
- A click that opens a tab prints its number and address. You stay on the old tab unless you add
  `--follow`. Numbers can change when tabs open or close, so check `orlok tabs` before using an old one.
- `--name NAME` is a separate session in its own Chrome. To save memory, add `--share GROUP` to `open`:
  sessions with the same group use one Chrome, and each keeps its own cookies, storage, downloads and
  tabs. Later commands only need `--name`. `close` and the automatic close end one session at a time,
  and Chrome quits with the last one. It can't be combined with `--headed`.

  ```sh
  orlok open localhost:3000 --name ana --share shop
  orlok open localhost:3000 --name ben --share shop
  orlok click "Sign in" --name ana
  ```
- `alert`, `confirm` and `prompt` boxes are dismissed by default, or configured with `orlok dialog`
  (`accept`, `dismiss`, or `prompt TEXT` to answer a prompt with TEXT; `reset` goes back to dismissing).
  Dialogs are answered while a command runs, so a `confirm()` in a click handler never freezes the page.
- A request or event stream that never finishes does not hang Orlok: once the load has been stuck for
  about 3 seconds the page settles anyway, and if it is still loading after 10 seconds the command
  notes `the page was still loading after 10 seconds` and carries on with what is on screen. For a
  hard budget, `wait` and `expect` take `--timeout MS` and fail at it. A page that keeps reloading
  itself (a meta-refresh or script loop) can never go quiet, so after about 2 seconds of continuous
  reloading the command notes `the page kept reloading, so it never settled` and carries on; the
  next `open` recovers the session from the loop page.
- `orlok emulate offline` blocks real requests (`fetch` fails, `navigator.onLine` is `false`);
  `orlok emulate online` restores them.
- If a framed page navigates while you are inside it, the next command re-enters the frame where it
  landed. If the iframe was removed instead, the command fails with `can't find iframe ...`;
  `orlok frame top` always gets you back.
- Page errors are printed if they happen while a command runs, and console/network activity can be
  inspected with `orlok console` and `orlok network`. Both show failed requests with their address.
- `orlok network` numbers the requests it captured; `orlok network N` prints request N's headers
  and body and its response's (bodies over 1MB are not captured). `orlok wait --response PATTERN`
  waits until a matching request finishes; one that already finished counts.
- `orlok route add PATTERN` mocks matching requests (`--status`, `--body`, `--type`,
  `--resp-header K:V`, `--method GET`; repeat `--resp-header` for more). With `--pass` the real
  response happens instead: `--replace OLD=NEW` changes its body, `--status`, `--type` and
  `--resp-header` change its status and headers, and `--delay MS` holds it back (or delays a
  mock). `--abort` blocks requests. `orlok route remove PATTERN` drops one rule;
  `route clear` drops them all. The first matching rule wins.
- `orlok network save FILE.har` writes the captured session as a HAR file;
  `orlok network replay FILE.har` replaces the current routes with the recorded responses, so the
  same requests are answered again, by method. Binary bodies are not replayed (they come back
  empty), and bodies over 1MB are not in the HAR.
- While Chrome is open, other programs on your computer can control it, as with any browser in
  remote debugging mode. `close` quits it and deletes its cookies.
  After `attach` it only disconnects. With `--profile` it keeps the folder.
  Programs that connect that way see every session of a shared Chrome.
- Every pull request is tested with `chrome-headless-shell` on Linux (x86_64) and macOS (Apple silicon), and with Google Chrome on Linux.

## License

MIT
