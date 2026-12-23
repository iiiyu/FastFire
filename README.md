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

You need macOS 14 or later, on Apple silicon or Intel.

1. Download the zip from the [latest release](https://github.com/iiiyu/FastFire/releases/latest) and open it.
2. Move FastFire to your Applications folder and open it.

The app is signed by NEURAL CRAFT LIMITED and notarized by Apple.

Or build it yourself with Xcode 16 or later:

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

## Security and privacy

A launcher sees everything you type into it and everything you copy. That should stay on your Mac.

- **No network code.** FastFire never connects to the internet: no analytics, no crash reports, no account, no update check. When you choose a Google search, it hands the address to your browser, and only then does Google see your query.
- **No special permissions.** It doesn't ask for Accessibility, Screen Recording, Input Monitoring or Full Disk Access. That is why choosing a clipboard entry copies it and leaves the ⌘V to you.
- **No dependencies.** It only uses Apple's frameworks, so there is no third-party code to trust.
- **Passwords stay out of the history.** Entries that password managers mark as concealed or transient are never recorded.
- **What it remembers stays local.** To sort results, it counts which apps you open. That stays in its preferences file on your Mac.
- **You control the clipboard history.** It stays in `~/Library/Application Support/FastFire`. Delete single entries, clear everything, or turn it off in Settings. By default it keeps the last 200 texts and copied files, and never images.
- **Small enough to check.** Read the source and build it yourself.

The clipboard history is not encrypted. The file is readable only by your user account, but other software running under your account can read it too.

## Size

| App | Download | Installed |
| --- | ---: | ---: |
| **FastFire 0.1.0** | **1 MB** | **2.8 MB** |
| Alfred 6.0.6 | 5.2 MB | 18.9 MB |
| LaunchBar 6.24 | 15.0 MB | 28.7 MB |
| Sol 2.1.365 | 15.0 MB | 38.7 MB |
| Raycast 2.18.1 | 170.3 MB | 292.4 MB |

Measured on 24 December 2026 from each app's official download. Raycast's is for Apple silicon only; the others also run on Intel. These apps do far more than FastFire, so this shows what a small feature set costs, not who writes better code.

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

`scripts/bundle.sh` signs ad hoc by default. Set `SIGN_IDENTITY` to sign with your own certificate and `ARCHS="arm64 x86_64"` to build a universal app. `scripts/release.sh` builds the notarized download.

## License

[MIT](LICENSE)
