# FastFire

A very simple, open-source launcher for macOS. Swift and AppKit, no dependencies.

![Searching for an app](docs/images/apps.jpg)

## Why

I love this kind of app. I went from Alfred to Raycast, but I only ever used a small part of what they do: open an app, search Google, do a quick calculation, find something I copied, look up a word.

So I made the simplest version that does just that, for myself.

I know it isn't the only one. I have seen more than one open-source launcher like this in my X timeline. But we live in a time when you can wish for software and get it, so why not make your own?

**Missing something?** FastFire is small on purpose. Fork it and add what you need.

## What it does

Press <kbd>⌥</kbd><kbd>Space</kbd> and type.

### Open apps

Type part of a name, its initials (`vsc`), or pinyin (`weixin`, `wx`). Apps you use often move up.

### Search Google

When no app matches, Google is the first result. Return opens it in your default browser.

![Searching Google](docs/images/google.jpg)

### Calculate

`2(3+4)^2`, `100 + 10%`, `sqrt(2)`. Return copies the answer.

![Calculating](docs/images/calculator.jpg)

### Find what you copied

Type `clipboard` and press Return to search your clipboard history.

![Clipboard history](docs/images/clipboard.jpg)

### Look up a word

Type `define hello` or `词典 苹果`. Or type `dictionary`, press Return and look up one word after another.

![Looking up a word](docs/images/dictionary.jpg)

### Put it where you like

Drag the launcher by its search bar or footer. It snaps to the guides when it gets close, and remembers where you left it.

![Dragging the launcher, with guides](docs/images/drag.jpg)

## Install

You need macOS 14 or later and Xcode 16 or later.

```sh
make install   # builds FastFire.app and copies it to /Applications
```

FastFire lives in the menu bar. To change the shortcut, open it at login or manage the clipboard history, choose Settings in its menu, or press ⌘, in the launcher.

If you use an input method such as Pinyin, turn on Start with an English keyboard in Settings. FastFire then opens with the U.S. or ABC keyboard. You can switch while it is open, and your earlier input source returns when it closes.

If Raycast or Alfred already uses ⌥Space, record another shortcut in Settings.

![Settings](docs/images/settings.jpg)

## Keys

| Key | Does |
| --- | --- |
| ↑ ↓ or ⌃P ⌃N | Move the selection |
| Return | Open or copy the selected result |
| ⌘1 to ⌘9 | Open that result |
| ⌘⌫ | Delete the selected clipboard entry |
| ⌘, | Open Settings |
| Esc | Clear the text, then go back, then close |

## Privacy

- FastFire makes no network requests. A Google search opens in your default browser.
- The clipboard history keeps the last 200 texts and copied files (you can change the number or turn it off in Settings) in `~/Library/Application Support/FastFire`, unencrypted but readable only by your user account. Images are not recorded.
- Entries that password managers mark as concealed or transient are never recorded.
- It needs no Accessibility permission. Choosing a clipboard entry copies it; you paste it with ⌘V.

## Development

```sh
make test      # run the unit tests
make run       # build and open dist/FastFire.app
make icon      # redraw Resources/AppIcon.icns
```

| Module | Contains |
| --- | --- |
| `FastFireCore` | Every feature, without views. Each implements `ResultProvider`; `SearchCoordinator` orders their results |
| `FastFireUI` | The launcher panel, its view model and the Settings window |
| `FastFire` | The app delegate and the menu bar item, which wire the rest together |

To add a feature, write a `ResultProvider`, add it to `SearchCoordinator`, and handle any new `ResultAction` in `ActionPerformer`.

`scripts/bundle.sh` signs ad hoc by default. Set `SIGN_IDENTITY` to sign with your own certificate and `ARCHS="arm64 x86_64"` to build a universal app.

## License

[MIT](LICENSE)
