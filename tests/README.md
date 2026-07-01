# Tests

A dependency-free test suite for Lost Window. Everything runs on the `zsh`
and `swift` toolchains that ship with macOS — no `bats`, `shunit2`, or other
extra installs.

## Running

```sh
zsh tests/run.zsh
```

Use `NO_COLOR=1` for plain output (handy in CI logs):

```sh
NO_COLOR=1 zsh tests/run.zsh
```

The runner exits non-zero if any assertion fails, so it plugs straight into
CI (see `.github/workflows/tests.yml`).

## Layout

| File | What it covers |
| --- | --- |
| `lib.zsh` | Tiny TAP-style assertion harness (`assert_eq`, `assert_contains`, `capture`, …). |
| `run.zsh` | Runner: sources the harness and every `test_*.zsh`, prints a summary. |
| `test_structure.zsh` | Required files exist and shell entrypoints carry a `#!/bin/zsh` shebang. |
| `test_cli_wrapper.zsh` | `bin/lost-window` dispatcher: `help`/`-h`/`--help` and unknown-command handling. |
| `test_swift_cli.zsh` | Compiles `bin/lost-window.swift` and checks `version`/`help`/argument validation. |
| `test_install.zsh` | `install.sh` argument handling plus an offline end-to-end install into temp dirs. |

## Scope

The suite deliberately covers only the paths that need neither a GUI nor
granted Accessibility permission, so it is deterministic on headless CI
machines. The window-recovery commands (`fix`, `frontmost`, `choose`) drive
the live Accessibility API and are exercised manually.
