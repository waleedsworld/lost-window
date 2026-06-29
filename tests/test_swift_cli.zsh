#!/bin/zsh
#
# Tests for the Swift core (bin/lost-window.swift).
#
# We compile the single-file script once with `swiftc` and reuse the binary,
# which is much faster than re-running `swift <file>` per assertion. Only the
# command paths that do NOT require Accessibility permission or a GUI are
# exercised (version / help / argument validation), so the suite is
# deterministic on CI machines with no granted permissions.

describe "bin/lost-window.swift core"

if ! have_cmd swiftc; then
  skip "swift toolchain available" "swiftc not found"
  return 0
fi

SWIFT_SRC="$REPO_ROOT/bin/lost-window.swift"
BUILD_DIR="$(mktemp -d)"
LW_BIN="$BUILD_DIR/lost-window"

# Compilation itself is a meaningful test: it catches type errors before ship.
if swiftc -o "$LW_BIN" "$SWIFT_SRC" 2>"$BUILD_DIR/compile.log"; then
  _pass "swiftc compiles lost-window.swift cleanly"
else
  _fail "swiftc compiles lost-window.swift cleanly" "$(<"$BUILD_DIR/compile.log")"
  rm -rf "$BUILD_DIR"
  return 0
fi

# Read the declared version out of the source so the assertion tracks bumps.
declared_version="$(grep -oE 'lostWindowVersion = "[^"]+"' "$SWIFT_SRC" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+')"
assert_true "source declares a semantic version" test -n "$declared_version"

# version / --version / -v
for flag in version --version -v; do
  capture "$LW_BIN" "$flag"
  assert_status 0 "$STATUS" "$flag exits 0"
  assert_eq "lost-window $declared_version" "$OUT" "$flag prints lost-window $declared_version"
done

# help / --help / -h print usage and exit 0
for flag in help --help -h; do
  capture "$LW_BIN" "$flag"
  assert_status 0 "$STATUS" "$flag exits 0"
  assert_contains "$OUT" "Usage:" "$flag prints usage"
  assert_contains "$OUT" "Lost Window $declared_version" "$flag banner shows version"
done

# No command: usage + a "Missing command" error on a non-zero exit.
capture "$LW_BIN"
assert_status 1 "$STATUS" "no command exits 1"
assert_contains "$OUT" "Missing command" "no command reports Missing command"

# Unrecognised command behaves like no command (this is the exact contract the
# Homebrew formula's `test do` block asserts).
capture "$LW_BIN" __bad_command__
assert_status 1 "$STATUS" "unknown command exits 1"
assert_contains "$OUT" "Missing command" "unknown command reports Missing command"

# `list` requires no Accessibility permission. It must resolve to one of two
# documented outcomes and never crash: exit 0 with app names, or exit 1 with
# the explicit "No regular running apps" message.
capture "$LW_BIN" list
if [[ "$STATUS" == 0 ]]; then
  assert_true "list produced output" test -n "$OUT"
elif [[ "$STATUS" == 1 ]]; then
  assert_contains "$OUT" "No regular running apps" "list reports empty state cleanly"
else
  _fail "list exits with a documented status (0 or 1)" "got $STATUS: $OUT"
fi

rm -rf "$BUILD_DIR"
