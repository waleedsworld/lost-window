# Lost Window

**Your macOS app is open, but no window shows.** The Dock swears it is running. Mission Control still renders a ghostly thumbnail. You click the icon and... nothing. The real window is stranded off-screen, minimized into oblivion, or wedged in some window-state limbo that "Show All Windows" politely ignores.

Lost Window is the boring little tool that drags that window back where you can see it.

If you searched for any of these, you are in the right place:

- macOS app is open but no window shows
- app is running but not visible on Mac
- `Show All Windows` sees the app but clicking it does nothing
- Mission Control shows the thumbnail but the app will not open
- app window is off-screen on macOS
- app disappeared from the desktop but is still running

## What it actually does

No magic, no window-manager voodoo, no "quit and pray." Just a short, deliberate recovery routine over the macOS Accessibility API:

1. ask macOS for a regular running app
2. grab its focused (or main, or first available) window
3. unminimize it if needed
4. drop it out of fullscreen if needed
5. raise it to the front
6. shove it back to a sane, visible spot near the top-left of your main display — now automatically clearing the menu bar so the title bar stays clickable

If an app genuinely has no recoverable standard window, Lost Window fails loudly instead of pretending it worked. Honesty over guessing.

## What you get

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

Plus a few extras in the box:

- `raycast/` — Raycast Script Command wrappers
- `shortcuts/` — thin shell entrypoints for the macOS Shortcuts app
- `install.sh` — a curl-friendly one-liner installer
- `Formula/lost-window.rb` — a Homebrew formula

## Live demo

Live demo — deploying soon. (Realistically, the "demo" is you running one command on your own Mac the next time a window vanishes.)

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

## Why there is no Dock menu hack

The dream feature is obvious: right-click an app in the Dock, see `Force Window to Show` next to `Show All Windows`, click, move on. That is simply not a sane, supported extension point on macOS. You *can* go down the hack route — it is brittle, invasive, and not something worth telling another developer to trust.

So this ships the maintainable version:

- one real recovery command
- one Raycast flow
- one Shortcuts flow
- one installable Dock launcher path
- one Homebrew path
- one curl quick-install path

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
