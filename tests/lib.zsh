#!/bin/zsh
#
# Tiny dependency-free test harness for the Lost Window project.
#
# It emits TAP-ish ("ok N - ...") lines so the output is easy to read by
# humans and machines alike, tracks pass/fail/skip counts, and exits non-zero
# from `finish` when anything failed. No external tools (bats, shunit2, ...)
# are required — just zsh, which every macOS install ships.

emulate -L zsh
setopt no_unset pipe_fail

typeset -g TESTS_RUN=0
typeset -g TESTS_PASSED=0
typeset -g TESTS_FAILED=0
typeset -g TESTS_SKIPPED=0
typeset -g CURRENT_SUITE="general"

# Colours, but only when writing to a terminal and NO_COLOR is unset.
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  typeset -g C_GREEN=$'\e[32m' C_RED=$'\e[31m' C_YELLOW=$'\e[33m' C_DIM=$'\e[2m' C_RESET=$'\e[0m'
else
  typeset -g C_GREEN="" C_RED="" C_YELLOW="" C_DIM="" C_RESET=""
fi

# describe <suite name> — group the following assertions under a heading.
describe() {
  CURRENT_SUITE="$1"
  print -r -- "${C_DIM}# ${CURRENT_SUITE}${C_RESET}"
}

_pass() {
  (( TESTS_RUN++, TESTS_PASSED++ ))
  print -r -- "${C_GREEN}ok${C_RESET} ${TESTS_RUN} - $1"
}

_fail() {
  (( TESTS_RUN++, TESTS_FAILED++ ))
  print -r -- "${C_RED}not ok${C_RESET} ${TESTS_RUN} - $1"
  [[ -n "${2:-}" ]] && print -r -- "  ${C_DIM}${2}${C_RESET}"
}

# skip <desc> [reason] — record an intentionally skipped check.
skip() {
  (( TESTS_RUN++, TESTS_SKIPPED++ ))
  print -r -- "${C_YELLOW}ok${C_RESET} ${TESTS_RUN} - $1 ${C_DIM}# SKIP ${2:-}${C_RESET}"
}

have_cmd() { command -v "$1" >/dev/null 2>&1; }

# capture <cmd> [args...] — run a command, storing combined output in $OUT
# and its exit status in $STATUS. Never aborts the harness on failure.
typeset -g OUT="" STATUS=0
capture() {
  OUT="$("$@" 2>&1)" && STATUS=0 || STATUS=$?
  return 0
}

assert_eq() {
  # assert_eq <expected> <actual> <desc>
  if [[ "$1" == "$2" ]]; then
    _pass "$3"
  else
    _fail "$3" "expected: [$1]  actual: [$2]"
  fi
}

assert_status() {
  # assert_status <expected-code> <actual-code> <desc>
  if [[ "$1" == "$2" ]]; then
    _pass "$3"
  else
    _fail "$3" "expected exit $1, got $2"
  fi
}

assert_contains() {
  # assert_contains <haystack> <needle> <desc>
  if [[ "$1" == *"$2"* ]]; then
    _pass "$3"
  else
    _fail "$3" "substring not found: [$2]"
  fi
}

assert_not_contains() {
  if [[ "$1" != *"$2"* ]]; then
    _pass "$3"
  else
    _fail "$3" "unexpected substring present: [$2]"
  fi
}

assert_file() {
  # assert_file <path> <desc>
  if [[ -f "$1" ]]; then
    _pass "$2"
  else
    _fail "$2" "missing file: $1"
  fi
}

assert_true() {
  # assert_true <desc> <cmd...> — passes when the command exits 0.
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then
    _pass "$desc"
  else
    _fail "$desc" "command failed: $*"
  fi
}

# finish — print a summary line and exit with the harness's overall status.
finish() {
  print -r -- ""
  print -r -- "1..${TESTS_RUN}"
  local summary="${TESTS_PASSED} passed, ${TESTS_FAILED} failed, ${TESTS_SKIPPED} skipped"
  if (( TESTS_FAILED > 0 )); then
    print -r -- "${C_RED}FAIL${C_RESET} — ${summary}"
    exit 1
  fi
  print -r -- "${C_GREEN}PASS${C_RESET} — ${summary}"
  exit 0
}
