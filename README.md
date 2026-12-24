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
orlok close
```

Chrome stays open between commands, so the page, the login and the form you were filling in are
still there. Elements are found by the text a person would read, and clicks and typing go
through Chrome's real input, not a script. Each command waits for the page to finish loading.

## Install

You need [Blood](https://blood-lang.org) 0.0.19 and Chrome, Chromium or `chrome-headless-shell`.

```sh
git clone https://github.com/husseymarcos/orlok
cd orlok
blood build orlok.main --release -o ./orlok
```

Orlok looks for the browser in your `PATH` and in Playwright's downloads. Set `ORLOK_CHROME`
to use another one. Run `orlok` alone to see every command and option.

## Speed

One screenshot of a product catalog at 360x740, on a shared 4-core cloud server. Both tools
used the same Chrome and gave the same image:

| | Time |
|---|---|
| Playwright script, starting Chrome each time | 1.4–1.8 s |
| Orlok, first command, starting Chrome | 0.8–0.9 s |
| Orlok, opening the page again | 0.35–0.6 s |
| Orlok, page already open | **0.18–0.19 s** |

Most of the gain comes from keeping Chrome open and not loading Playwright.

## Good to know

- `--phone` sets the screen size. It doesn't imitate a phone's touch or browser name.
- `alert` and `confirm` boxes are dismissed, and their text is printed.
- Page errors are printed if they happen while a command runs.
- While Chrome is open, other programs on your computer can control it, as with any browser in
  remote debugging mode. `close` quits it and deletes its cookies.
- Not supported yet: uploads, downloads, several tabs, and content inside iframes.
- Only tested on Linux with `chrome-headless-shell`.

## License

MIT
