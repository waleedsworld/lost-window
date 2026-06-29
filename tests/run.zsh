#!/bin/zsh
#
# Test runner for Lost Window.
#
#   ./tests/run.zsh            # run the whole suite
#   NO_COLOR=1 ./tests/run.zsh # plain output (for logs / CI)
#
# Sources the harness, then every tests/test_*.zsh file in sorted order, and
# exits non-zero if any assertion failed. No third-party dependencies.

emulate -L zsh
set -u

SCRIPT_DIR="${0:A:h}"
export REPO_ROOT="${SCRIPT_DIR:h}"

source "$SCRIPT_DIR/lib.zsh"

print -r -- "Lost Window test suite"
print -r -- "repo: $REPO_ROOT"
print -r -- ""

for test_file in "$SCRIPT_DIR"/test_*.zsh; do
  source "$test_file"
  print -r -- ""
done

finish
