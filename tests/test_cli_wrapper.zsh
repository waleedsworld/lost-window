#!/bin/zsh
#
# Behavioural tests for the bin/lost-window zsh dispatcher.
#
# The wrapper's `help`/`--help`/`-h` and unknown-command branches are pure
# shell — they never invoke Swift or the Accessibility API — so they are fully
# testable in any environment. Scripts are run through `zsh <path>` so the
# suite does not depend on the executable bit being set on the checkout.

describe "bin/lost-window dispatcher"

WRAPPER="$REPO_ROOT/bin/lost-window"

# help
capture zsh "$WRAPPER" help
assert_status 0 "$STATUS" "help exits 0"
assert_contains "$OUT" "Usage:" "help prints a Usage: header"
assert_contains "$OUT" "lost-window fix" "help lists the fix command"
assert_contains "$OUT" "install-apps" "help lists install-apps"

# -h / --help are aliases of help
capture zsh "$WRAPPER" -h
assert_status 0 "$STATUS" "-h exits 0"
assert_contains "$OUT" "Usage:" "-h prints usage"

capture zsh "$WRAPPER" --help
assert_status 0 "$STATUS" "--help exits 0"
assert_contains "$OUT" "Usage:" "--help prints usage"

# Unknown command: usage goes to stderr and the exit code is 1.
capture zsh "$WRAPPER" __definitely_not_a_command__
assert_status 1 "$STATUS" "unknown command exits 1"
assert_contains "$OUT" "Usage:" "unknown command prints usage"

# The default command (no args) is `choose`; the case statement must route it
# there rather than to the unknown-command branch. We can't drive the GUI
# picker, but we can confirm the dispatcher recognises the documented verbs by
# checking `help` output enumerates them.
for verb in choose list frontmost fix install-apps version; do
  capture zsh "$WRAPPER" help
  assert_contains "$OUT" "$verb" "documented verb present: $verb"
done
