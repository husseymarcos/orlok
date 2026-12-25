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
Open shadow roots are searched too, by text and by `css=`; one selector can't cross from a page into
a shadow root.

## Commands

- **Navigation & tabs:** `open` (`--profile DIR`), `attach PORT`, `back`, `forward`, `reload`, `tabs`, `tab N|new|close`, `frame SEL|top`
- **Interaction:** `click` (`--follow` goes to the tab it opens), `dblclick`, `rightclick`, `hover`, `drag`, `drop` (`--path FILE`, `--data TYPE=VALUE`), `type` (`--append`; without a field it types into whatever has focus), `select`, `check`/`uncheck`, `upload`, `press` (supports chords like `Control+a`, `Shift+Tab`), `scroll`
- **Keyboard & mouse:** `keydown`/`keyup KEY`, `mousemove X Y`, `mousedown`/`mouseup [left|right|middle]`, `mousewheel DX DY`, for canvas apps, games and maps
- **Inspection & capture:** `see`, `url`, `title`, `text`, `html`, `wait` (`--gone`, `--url`, `--timeout`), `shot` (`--full`, `--scale`, `--el`), `pdf`, `downloads`, `console` (`error|warning|clear`), `network`, `eval`
- **State, emulation & mocking:** `cookies`, `storage` (`--session`), `state save|load`, `header`, `emulate` (`dark|light|print|screen|offline|phone|geo|tz|ua`), `route` (mock/abort requests), `dialog`, `batch` (multi-step stdin over one connection), `close`

## Your own Chrome, or a kept login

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

## Install

You need [`chrome-headless-shell`](https://googlechromelabs.github.io/chrome-for-testing/).

**Homebrew (macOS Apple silicon, Linux x86_64):**

```sh
brew install husseymarcos/tap/orlok
```

Ready-made programs for Linux (x86_64) and
macOS (Apple silicon) are also on the [releases page](https://github.com/husseymarcos/orlok/releases):

```sh
curl -fsSL https://github.com/husseymarcos/orlok/releases/latest/download/orlok-linux-x86_64.tar.gz | tar -xz orlok   # or orlok-macos-arm64
```

To build it yourself, install [Blood](https://blood-lang.org) 0.0.19+:

```sh
git clone https://github.com/husseymarcos/orlok
cd orlok
blood build orlok.main --release -o ./orlok
```

`./test.sh` runs the tests. Set `ORLOK_CHROME` to include the ones that need a browser.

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
  A `--headed` window is never closed for you. After `attach`, only the session ends.
- `keydown` and `mousedown` hold until `keyup` and `mouseup`, also for the commands in between:
  `keydown Shift`, then `click`, is a Shift-click. `mousewheel` and `mousedown` act where the last
  `mousemove`, `hover` or `click` left the pointer. A new tab starts with nothing held.
- For elements with `draggable=true`, use `drag`: Chrome stops sending mouse events once such a drag starts.
- `state load` fills localStorage for every site in the file right away, so you can run it before
  opening any of them. `state save` writes every site visited since Chrome started.
- An element that is moving is pressed once it stops, or after 5 seconds if it never does.
- A click that opens a tab prints its number and address. You stay on the old tab unless you add
  `--follow`. Numbers can change when tabs open or close, so check `orlok tabs` before using an old one.
- `--headed` launches a visible browser window.
- `alert`, `confirm` and `prompt` boxes are dismissed by default, or configured with `orlok dialog`.
- Page errors are printed if they happen while a command runs, and console/network activity can be
  inspected with `orlok console` and `orlok network`. Both show failed requests with their address.
- While Chrome is open, other programs on your computer can control it, as with any browser in
  remote debugging mode. `close` quits it and deletes its cookies by default.
  After `attach` it only disconnects. With `--profile` it keeps the folder.
- Every pull request is tested with `chrome-headless-shell` on Linux (x86_64) and macOS (Apple silicon).
  Current versions of Google Chrome start but can't open pages yet.

## License

MIT
