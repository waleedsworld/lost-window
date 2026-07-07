#!/bin/zsh
#
# Structural checks: every entrypoint the installer and Homebrew formula rely
# on must exist and carry a proper zsh shebang. These guard against a file
# being renamed or moved without updating install.sh / the formula.

describe "repository structure"

# Files install.sh explicitly requires (kept in sync with its own list).
typeset -a required_files=(
  "bin/lost-window"
  "bin/lost-window.swift"
  "bin/lost-window-install-apps"
  "raycast/force-show-lost-window.sh"
  "raycast/force-show-frontmost-window.sh"
  "shortcuts/force-show-lost-window.sh"
  "shortcuts/force-show-frontmost-window.sh"
  "install.sh"
  "Formula/lost-window.rb"
  "README.md"
  "LICENSE"
)

for rel in "${required_files[@]}"; do
  assert_file "$REPO_ROOT/$rel" "exists: $rel"
done

# Every shell entrypoint must start with a zsh shebang.
typeset -a shell_scripts=(
  "bin/lost-window"
  "bin/lost-window-install-apps"
  "install.sh"
  "raycast/force-show-lost-window.sh"
  "raycast/force-show-frontmost-window.sh"
  "shortcuts/force-show-lost-window.sh"
  "shortcuts/force-show-frontmost-window.sh"
)

for rel in "${shell_scripts[@]}"; do
  first_line="$(head -n 1 "$REPO_ROOT/$rel" 2>/dev/null)"
  assert_eq "#!/bin/zsh" "$first_line" "zsh shebang: $rel"
done

# The Swift source imports the frameworks it depends on.
swift_src="$(<"$REPO_ROOT/bin/lost-window.swift")"
assert_contains "$swift_src" "import AppKit" "swift imports AppKit"
assert_contains "$swift_src" "import ApplicationServices" "swift imports ApplicationServices"

# Sanity: no build-tool branding leaked into the tree.
assert_not_contains "$(<"$REPO_ROOT/README.md")" "lovable.dev" "README has no lovable branding"
