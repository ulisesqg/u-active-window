# U Active Window

A prettier take on Omarchy's built-in *Active window* bar widget. It shows the
focused window as a soft, theme-aware pill:

**[app icon]  App name  ·  Window title**

- App icon from the window's desktop entry (with a Nerd Font fallback glyph).
- App name in your theme's accent color; a duplicated `" - App"` suffix is
  trimmed from the title (`Inbox - Mozilla Firefox` → `Firefox · Inbox`).
- A short settle animation when focus moves to another window. Title updates
  inside the same window don't animate.
- Left click opens a details card (icon, app name, full title, app ID).
  Middle click closes the window.
- Works on horizontal and vertical bars (vertical shows the icon only, with the
  title in the tooltip), transparent/glassy/opaque bars, and every theme.
- Follows `omarchy toggle animations`, and pauses animation while the bar is
  hidden, locked, or covered by a fullscreen window.
- English and Spanish strings; other languages fall back to English.

Requires Omarchy 4.5 or later (tested on 4.6.1). It runs inside
`omarchy-shell` and does not start a second Quickshell process.

## Install

From git:

```bash
omarchy plugin add https://github.com/ulisesqg/u-active-window --enable
```

Or by hand:

```bash
git clone https://github.com/ulisesqg/u-active-window \
  ~/.config/omarchy/plugins/io.github.ulisesqg.u-active-window
omarchy plugin enable io.github.ulisesqg.u-active-window
```

It lands in the `left` section. To replace the built-in widget:

```bash
omarchy bar put io.github.ulisesqg.u-active-window --section left
omarchy plugin disable omarchy.active-window   # optional
```

## Usage

| Action        | Result                       |
|---------------|------------------------------|
| Hover         | Tooltip with app and title   |
| Left click    | Toggle the details card      |
| Middle click  | Close the focused window     |

### Settings

Set from the bar settings, or with `omarchy bar set`:

| Key           | Default | Meaning                                  |
|---------------|---------|------------------------------------------|
| `maxWidth`    | `320`   | Maximum width in px; titles are elided   |
| `showIcon`    | `true`  | Show the app icon                        |
| `showAppName` | `true`  | Show the accent-colored app name         |
| `pill`        | `true`  | Draw the rounded background              |

```bash
omarchy bar set io.github.ulisesqg.u-active-window maxWidth 420
omarchy bar set io.github.ulisesqg.u-active-window pill false
```

## Dependencies

Only what Omarchy already ships: `omarchy-shell` (Quickshell, Qt 6) and the
bar's Nerd Font. No network access, no helper scripts, no privileged commands.

For development: `node` runs the helper tests (`node tests/model.test.mjs`).

## Remove

```bash
omarchy plugin remove io.github.ulisesqg.u-active-window
```

Or disable it and delete the folder:

```bash
omarchy plugin disable io.github.ulisesqg.u-active-window
rm -rf ~/.config/omarchy/plugins/io.github.ulisesqg.u-active-window
```

## Security

Window titles come from arbitrary apps, so they are treated as untrusted:
control and bidi characters are stripped, length is capped, every `Text` uses
`Text.PlainText`, and markup is escaped before reaching the shared tooltip.
`tests/model.test.mjs` covers markup-shaped input.

## License

MIT
