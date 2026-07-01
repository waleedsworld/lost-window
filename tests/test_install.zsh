#!/bin/zsh
#
# Tests for install.sh — argument handling plus an end-to-end offline install.
#
# The installer supports a LOST_WINDOW_SOURCE_DIR override so it can install
# from a local checkout instead of downloading a tarball. We use that here to
# exercise the real copy / chmod / symlink logic without touching the network,
# writing everything into throwaway temp directories.

describe "install.sh"

INSTALL_SH="$REPO_ROOT/install.sh"

# --help / -h print usage and exit 0.
capture zsh "$INSTALL_SH" --help
assert_status 0 "$STATUS" "--help exits 0"
assert_contains "$OUT" "Usage:" "--help prints usage"
assert_contains "$OUT" "LOST_WINDOW_INSTALL_DIR" "--help documents env overrides"

# Unknown argument is rejected with a non-zero exit and an explanatory message.
capture zsh "$INSTALL_SH" --not-a-real-flag
assert_status 1 "$STATUS" "unknown flag exits 1"
assert_contains "$OUT" "Unknown argument" "unknown flag is reported"

# End-to-end install from the local source tree into temp dirs.
SANDBOX="$(mktemp -d)"
INSTALL_DIR="$SANDBOX/share"
BIN_DIR="$SANDBOX/bin"

capture env \
  LOST_WINDOW_SOURCE_DIR="$REPO_ROOT" \
  LOST_WINDOW_INSTALL_DIR="$INSTALL_DIR" \
  LOST_WINDOW_BIN_DIR="$BIN_DIR" \
  zsh "$INSTALL_SH"
assert_status 0 "$STATUS" "offline install exits 0"

# Payload landed where install.sh promised.
assert_file "$INSTALL_DIR/bin/lost-window" "installs bin/lost-window"
assert_file "$INSTALL_DIR/bin/lost-window.swift" "installs the swift core"
assert_file "$INSTALL_DIR/raycast/force-show-lost-window.sh" "installs raycast script"
assert_file "$INSTALL_DIR/shortcuts/force-show-frontmost-window.sh" "installs shortcuts script"

# The CLI symlink exists, points into the install dir, and is runnable.
if [[ -L "$BIN_DIR/lost-window" ]]; then
  _pass "creates a lost-window symlink in bin dir"
else
  _fail "creates a lost-window symlink in bin dir" "not a symlink: $BIN_DIR/lost-window"
fi
assert_true "installed CLI is executable" test -x "$BIN_DIR/lost-window"

# Installed wrapper's pure-shell path works end to end.
capture "$BIN_DIR/lost-window" help
assert_status 0 "$STATUS" "installed lost-window help exits 0"
assert_contains "$OUT" "Usage:" "installed lost-window help prints usage"

# The installer chmod's every entrypoint executable after copying.
for rel in \
  bin/lost-window \
  bin/lost-window-install-apps \
  raycast/force-show-lost-window.sh \
  shortcuts/force-show-frontmost-window.sh; do
  assert_true "installed script is executable: $rel" test -x "$INSTALL_DIR/$rel"
done

rm -rf "$SANDBOX"
