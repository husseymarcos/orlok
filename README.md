<p align="center">
  <img src="brand/logo.png" alt="Orlok: a white mouse pointer with black bat wings on red" width="160" />
</p>

<h1 align="center">Orlok</h1>

<p align="center">
  <strong>Drive a real browser from the shell, one short command at a time.</strong><br/>
  Written in <a href="https://blood-lang.org">Blood</a>, for coding agents and people who take a lot of screenshots
</p>

```sh
orlok open localhost:3000/login --phone
orlok see                                # headings, buttons, links and fields on screen
orlok type Email ana@example.com
orlok press Enter
orlok click "Add product" --shot sheet.png
orlok state save auth.json               # Playwright-compatible storageState
orlok close
```

Chrome stays open between commands, so the page, the login and the form you were filling in are
still there. Elements are found by the text a person would read, and clicks and typing go
through Chrome's real input, not a script. Each command waits for the page to finish loading.

## Commands

- **Navigation & tabs:** `open`, `back`, `forward`, `reload`, `tabs`, `tab N|new|close`, `frame SEL|top`
- **Interaction:** `click`, `dblclick`, `rightclick`, `hover`, `drag`, `type` (`--append`), `select`, `check`/`uncheck`, `upload`, `press` (supports chords like `Control+a`, `Shift+Tab`), `scroll`
- **Inspection & capture:** `see`, `url`, `title`, `text`, `html`, `wait` (`--gone`, `--url`, `--timeout`), `shot` (`--full`, `--scale`, `--el`), `pdf`, `downloads`, `console`, `network`, `eval`
- **State, emulation & mocking:** `cookies`, `storage` (`--session`), `state save|load`, `header`, `emulate` (`dark|light|print|screen|offline|phone|geo|tz|ua`), `route` (mock/abort requests), `script`, `clock`, `auth`, `dialog`, `batch` (multi-step stdin over one connection), `close`

### Before the page loads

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
  to it with `tab N` and reload.

## Install

You need [Blood](https://blood-lang.org) 0.0.19+ and Chrome, Chromium or `chrome-headless-shell`.

```sh
git clone https://github.com/husseymarcos/orlok
cd orlok
blood build orlok.main --release -o ./orlok
```

Orlok looks for the browser in your `PATH` and in Playwright's downloads. Set `ORLOK_CHROME`
to use another one. Run `orlok` alone to see every command and option.

## Speed

Measured on a shared 4-core Linux server against a local demo shop (1280x800, same Chrome,
median of 9 runs):

| Command | Time |
|---|---|
| `orlok eval 1+1` | **3.9 ms** |
| `orlok see` | **6.1 ms** |
| `orlok type` | **10.4 ms** |
| `orlok click` | **13.1 ms** |
| `orlok open` (warm) | **28–36 ms** |
| `orlok shot` (PNG) | **54–71 ms** |
| `orlok open --shot` (PNG) | **86–117 ms** |
| `orlok batch` (5 commands, 1 connection) | **31.8 ms** |

## Good to know

- `--phone` sets the viewport to 360x740 with touch emulation and the user agent of Safari on iOS 26.
- Chrome closes by itself after 15 minutes without a command, and its cookies go with it. Files it
  downloaded stay until the next `open`. Set `ORLOK_IDLE` to other minutes, or to 0 to keep it open.
  A `--headed` window is never closed for you.
- `--headed` launches a visible browser window.
- `alert`, `confirm` and `prompt` boxes are dismissed by default, or configured with `orlok dialog`.
- Page errors are printed if they happen while a command runs, and console/network activity can be
  inspected with `orlok console` and `orlok network`.
- While Chrome is open, other programs on your computer can control it, as with any browser in
  remote debugging mode. `close` quits it and deletes its cookies.
- Only tested on Linux with `chrome-headless-shell`.

## License

MIT
