<div align="center">

# Lost Window

### Your Mac app is running, but the window vanished. This drags it back onscreen — in one command.

[![Platform](https://img.shields.io/badge/platform-macOS-000000?logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Language](https://img.shields.io/badge/Swift-script-F05138?logo=swift&logoColor=white)](https://www.swift.org/)
[![Shell](https://img.shields.io/badge/CLI-zsh-4EAA25?logo=gnu-bash&logoColor=white)](bin/lost-window)
[![Homebrew](https://img.shields.io/badge/install-Homebrew-FBB040?logo=homebrew&logoColor=white)](#homebrew)
[![Raycast](https://img.shields.io/badge/Raycast-Script%20Command-FF6363?logo=raycast&logoColor=white)](#raycast-setup)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

</div>

---

**Your macOS app is open, but no window shows.** The Dock swears it is running. Mission Control still renders a ghostly thumbnail. You click the icon and... nothing. The real window is stranded off-screen, minimized into oblivion, or wedged in some window-state limbo that "Show All Windows" politely ignores.

Lost Window is the boring little tool that drags that window back where you can see it.

<div align="center">

![Lost Window recovering an off-screen app window](assets/demo.svg)

<sub>A window stranded off-screen, yanked back to the top-left of the main display in one command.</sub>

</div>

If you searched for any of these, you are in the right place:

- macOS app is open but no window shows
- app is running but not visible on Mac
- `Show All Windows` sees the app but clicking it does nothing
- Mission Control shows the thumbnail but the app will not open
- app window is off-screen on macOS
- app disappeared from the desktop but is still running

## Features

- **One-command recovery** — no window-manager, no "quit and pray." Point it at a lost app and its window comes back.
- **Three ways to target** — pick from a list (`choose`), fix whatever is frontmost (`frontmost`), or name an app directly (`fix "SimpMusic"`).
- **Deliberate recovery routine** — unminimize, exit fullscreen, raise, and reposition to a sane, visible spot below the menu bar.
- **Fails loudly, never silently** — if an app genuinely has no recoverable window, it tells you instead of pretending it worked.
- **Multiple entrypoints** — a portable zsh CLI, a Homebrew formula, a curl installer, Raycast Script Commands, and native macOS Shortcuts launcher apps.
- **Zero build step** — the core logic is a Swift script run via `swift`; clone and go.
- **No hidden dependencies** — pure macOS Accessibility API, Xcode Command Line Tools, and a shell. That is it.

## What it actually does

No magic, no window-manager voodoo, no "quit and pray." Just a short, deliberate recovery routine over the macOS Accessibility API:

1. ask macOS for a regular running app
2. grab its focused (or main, or first available) window
3. unminimize it if needed
4. drop it out of fullscreen if needed
5. raise it to the front
6. shove it back to a sane, visible spot near the top-left of your main display — now automatically clearing the menu bar so the title bar stays clickable

If an app genuinely has no recoverable standard window, Lost Window fails loudly instead of pretending it worked. Honesty over guessing.

## Commands

| Command | What it does |
| --- | --- |
| `./bin/lost-window tui` | Full-screen interactive terminal picker — type to filter, arrow to move, Enter to recover |
| `./bin/lost-window choose` | Pick a running app from a native list, then yank its window back onscreen |
| `./bin/lost-window diagnose` | Scan every running app and report which windows look lost (minimized or off-screen) |
| `./bin/lost-window frontmost` | Fix the current frontmost app, no questions asked |
| `./bin/lost-window fix "SimpMusic"` | Target one app directly by name |
| `./bin/lost-window fix-all` | Recover every app whose window is currently lost, in one shot |
| `./bin/lost-window list` | Print every regular running app |
| `./bin/lost-window install-apps` | Build native launcher apps for the Dock / Shortcuts |
| `./bin/lost-window version` | Print the version |
| `./bin/lost-window help` | Show usage |

> Running from a fresh clone without installing? Prefix with the repo path, e.g. `./bin/lost-window choose`. Once installed via Homebrew or the curl installer, drop the prefix and just run `lost-window choose`.

Plus a few extras in the box:

- `raycast/` — Raycast Script Command wrappers
- `shortcuts/` — thin shell entrypoints for the macOS Shortcuts app
- `install.sh` — a curl-friendly one-liner installer
- `Formula/lost-window.rb` — a Homebrew formula

## Live demo

Live demo — deploying soon. Until then, the terminal session below shows the whole flow, and the real "demo" is you running one command on your own Mac the next time a window vanishes.

![Lost Window terminal session: listing running apps, then recovering a stranded "Music" window and the frontmost window](assets/demo.svg)

That is the whole flow: list what is running, point Lost Window at the app whose window wandered off, and it drags the window back onscreen.

## Requirements

You will need, at minimum:

- **macOS** (this is macOS-only, top to bottom)
- **Xcode Command Line Tools** — the core recovery logic runs through `swift`. If you have never installed them:
  ```bash
  xcode-select --install
  ```
- **Accessibility permission** for whichever app launches the command (Terminal, Raycast, or Shortcuts). Grant it in:
  `System Settings → Privacy & Security → Accessibility`

Skip the Accessibility grant and the tool tells you exactly why it stopped, instead of failing silently.

## Interactive terminal UI

Prefer to stay in the terminal instead of a native picker dialog? Launch the TUI:

```bash
./bin/lost-window tui
```

It opens a full-screen, keyboard-driven interface:

- **type** to fuzzy-filter the running apps
- **↑ / ↓** (or **j / k**) to move the selection
- **Enter** to force the highlighted app's window back onscreen — the result shows in the status line, no need to leave
- **r** to refresh the running-app list
- **Esc** clears the filter (or quits when it is already empty); **q** quits outright

Everything happens inside your shell — no AppleScript dialog, no mouse. It needs a real interactive terminal; in a pipe or non-TTY context, fall back to `choose` or `fix`.

## Quick start (from the repo)

Clone it and run it in place — no build step, it is a Swift script:

```bash
git clone https://github.com/waleedsworld/lost-window.git
cd lost-window
./bin/lost-window tui
```

Prefer the native picker dialog instead?

```bash
./bin/lost-window choose
```

Lost a specific app? Skip the picker:

```bash
./bin/lost-window fix "SimpMusic"
```

Just lost focus on whatever was frontmost?

```bash
./bin/lost-window frontmost
```

Not sure which app went missing? Take a read-only inventory first, then recover them all at once:

```bash
./bin/lost-window diagnose   # flags minimized / off-screen windows, changes nothing
./bin/lost-window fix-all     # drags every lost window back, leaving healthy ones alone
```

The wrapper at [`bin/lost-window`](bin/lost-window) is a thin zsh shell around [`bin/lost-window.swift`](bin/lost-window.swift), which does the real Accessibility work.

## Install options

### Curl installer (fastest)

```bash
curl -fsSL https://raw.githubusercontent.com/waleedsworld/lost-window/main/install.sh | zsh
```

Want the native Dock/Shortcuts launcher apps too?

```bash
curl -fsSL https://raw.githubusercontent.com/waleedsworld/lost-window/main/install.sh | zsh -s -- --with-apps
```

That installs into `~/.local/share/lost-window` and symlinks `lost-window` into `~/.local/bin`. If `~/.local/bin` is not on your `PATH`, the installer tells you the one line to add to `~/.zshrc`.

### Homebrew

```bash
brew tap waleedsworld/lost-window
brew install --HEAD waleedsworld/lost-window/lost-window
```

After install, the CLI is available anywhere:

```bash
lost-window choose
lost-window frontmost
lost-window install-apps
```

## Raycast setup

This uses Raycast **Script Commands**, not a custom extension — dead-simple setup, and plenty for the job.

1. Open Raycast Preferences → `Extensions`.
2. Hit `+` → `Add Script Directory`.
3. Point it at this repo's [`raycast`](raycast) directory.
4. Run either **Force Show Lost Window** or **Force Show Frontmost Window**.

The picker (`Force Show Lost Window`) is the one you will reach for daily.

Docs, if you want them:
- Raycast Script Commands: https://github.com/raycast/script-commands
- Raycast FAQ (script commands vs extensions): https://developers.raycast.com/misc/faq

## Shortcuts setup

Two decent paths to a native keyboard shortcut.

### Easy native path

Build the launcher apps:

```bash
lost-window install-apps
```

That creates:

- `~/Applications/Lost Window/Force Show Lost Window.app`
- `~/Applications/Lost Window/Force Show Frontmost Window.app`

Then:

1. Open **Shortcuts** → new shortcut.
2. Add **Open App** → pick one of the generated Lost Window apps.
3. Assign a keyboard shortcut.

Cleanest flow, and you get something you can pin to the Dock too.

### Shell-script path

Prefer to keep it script-driven?

1. Open **Shortcuts** → new shortcut.
2. Add **Run Shell Script**, shell `/bin/zsh`.
3. Call one of:
   ```bash
   /absolute/path/to/repo/shortcuts/force-show-lost-window.sh
   /absolute/path/to/repo/shortcuts/force-show-frontmost-window.sh
   ```
4. Assign a keyboard shortcut in the shortcut details.

Accessibility note:
- If you trigger the generated launcher apps directly, add **those apps** to Accessibility.
- If you use **Run Shell Script** from Shortcuts, add **Shortcuts** itself to Accessibility.

## Dock usage

You still cannot inject a custom item into another app's Dock menu in any sane, supported way, so there is no native "Force Window to Show" beside "Show All Windows". What you *can* do:

1. Run `lost-window install-apps`
2. Pin `Force Show Lost Window.app` to the Dock

One-click Dock access, zero unsupported Dock hacks.

## Architecture

Lost Window is intentionally a thin stack: one Swift script does the real work, and every other entrypoint is a thin shell over the same CLI.

```
┌──────────────┬──────────────┬──────────────┬──────────────┐
│   Terminal   │   Raycast    │   Shortcuts  │ Dock launcher│
│   (direct)   │Script Command│ Run Shell /  │  .app bundle │
│              │              │   Open App   │              │
└──────┬───────┴──────┬───────┴──────┬───────┴──────┬───────┘
       │              │              │              │
       └──────────────┴──────┬───────┴──────────────┘
                             ▼
                   bin/lost-window  (zsh)
          arg parsing · app picker (osascript) · dispatch
                             │
                             ▼
                bin/lost-window.swift  (swift)
        macOS Accessibility API — the actual recovery routine
      unminimize → exit fullscreen → raise → reposition onscreen
```

- **`bin/lost-window`** — a zsh wrapper: parses the subcommand, drives the native picker via `osascript`, and hands off to the Swift script.
- **`bin/lost-window.swift`** — the engine. Talks to the Accessibility API (`AXUIElement`) to find and reposition windows. Run directly through `swift`, so there is nothing to compile.
- **`bin/lost-window-install-apps`** — generates the native `.app` launcher bundles for the Dock and Shortcuts.
- **`raycast/`, `shortcuts/`** — surface-level wrappers that call the same CLI, so behavior stays identical no matter how you invoke it.
- **`install.sh`, `Formula/lost-window.rb`** — distribution: curl one-liner and Homebrew, both pointing at the same source.

Why no Dock-menu hack? The dream feature — right-click an app in the Dock, see `Force Window to Show` next to `Show All Windows` — is simply not a sane, supported extension point on macOS. You *can* go down the hack route; it is brittle, invasive, and not something worth telling another developer to trust. So this ships the maintainable version: one real recovery command, and clean wrappers around it.

## Tests

A dependency-free test suite lives in [`tests/`](tests/) — it runs on the
`zsh` and `swift` toolchains that ship with macOS, no extra installs:

```sh
zsh tests/run.zsh
```

It compiles the Swift core, checks the CLI dispatcher and argument handling,
and does an offline end-to-end run of `install.sh`. CI runs it on every push
via [`.github/workflows/tests.yml`](.github/workflows/tests.yml). See
[`tests/README.md`](tests/README.md) for details.

## Notes

- Some apps expose weird or non-standard windows. Lost Window tries the focused window first, then the main window, then the first Accessibility window it can find.
- If an app truly has no recoverable standard window open, the command fails instead of guessing.
- Default recovery position is near the top-left of your main screen, tucked just below the menu bar. The goal is reliability, not fancy placement heuristics.

## License

MIT — see [LICENSE](LICENSE). Do what you like; keep the notice.
