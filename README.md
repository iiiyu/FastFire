# FastFire

A small, fast, open-source launcher for macOS, in the spirit of Raycast and Alfred. Written in Swift and AppKit with no external dependencies.

Press <kbd>⌥</kbd><kbd>Space</kbd> and type:

| To | Type |
| --- | --- |
| Launch an app | Part of its name, its initials (`vsc`), or pinyin (`weixin`, `wx`) |
| Search Google | Anything. When nothing else matches, it is the first result |
| Calculate | `2(3+4)^2`, `100 + 10%`, `sqrt(2)`. Return copies the answer |
| Search the clipboard history | `clipboard`, then Return |
| Look up a word | `define hello` or `词典 苹果`, or open `dictionary` and type words |

## Install

You need macOS 14 or later and Xcode 16 or later.

```sh
make install   # builds FastFire.app and copies it to /Applications
```

FastFire lives in the menu bar. Its menu changes the shortcut, turns on Launch at Login and clears the clipboard history.

If you use an input method such as Pinyin, turn on Start with English Keyboard in the menu. FastFire then opens with the U.S. or ABC keyboard. You can switch while it is open, and your earlier input source returns when it closes.

If Raycast or Alfred already uses ⌥Space, pick another shortcut in the menu.

## Keys

| Key | Does |
| --- | --- |
| ↑ ↓ or ⌃P ⌃N | Move the selection |
| Return | Open or copy the selected result |
| ⌘1 to ⌘9 | Open that result |
| ⌘⌫ | Delete the selected clipboard entry |
| Esc | Clear the text, then go back, then close |

## Privacy

- FastFire makes no network requests. A Google search opens in your default browser.
- The clipboard history keeps the last 200 texts and copied files in `~/Library/Application Support/FastFire`, unencrypted but readable only by your user account. Images are not recorded.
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
| `FastFireUI` | The launcher panel and its view model |
| `FastFire` | The app delegate and the menu bar item, which wire the rest together |

To add a feature, write a `ResultProvider`, add it to `SearchCoordinator`, and handle any new `ResultAction` in `ActionPerformer`.

`scripts/bundle.sh` signs ad hoc by default. Set `SIGN_IDENTITY` to sign with your own certificate and `ARCHS="arm64 x86_64"` to build a universal app.

## License

[MIT](LICENSE)
