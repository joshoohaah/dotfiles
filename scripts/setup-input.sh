#!/usr/bin/env bash
# Windows-style input: traditional scroll direction, Alt+Space for Spotlight,
# and Alt+Shift+S to copy a screen clipping.
# Usage: ./scripts/setup-input.sh          apply
#        ./scripts/setup-input.sh --undo   back to the macOS defaults
set -euo pipefail

# Modifier bits. Option is Alt on a PC keyboard, Command is the Windows key.
SHIFT=131072
CONTROL=262144
OPTION=524288
COMMAND=1048576

# Ids in AppleSymbolicHotKeys
COPY_SCREEN_AREA=31
SPOTLIGHT=64

# set_hotkey ID ASCII_CODE KEY_CODE MODIFIERS
set_hotkey() {
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add "$1" "
<dict>
  <key>enabled</key><true/>
  <key>value</key><dict>
    <key>type</key><string>standard</string>
    <key>parameters</key>
    <array><integer>$2</integer><integer>$3</integer><integer>$4</integer></array>
  </dict>
</dict>"
}

# The scroll setting covers both the mouse and the trackpad
case "${1:-}" in
  "")
    defaults write NSGlobalDomain com.apple.swipescrolldirection -bool false
    set_hotkey "$SPOTLIGHT" 32 49 "$OPTION"                    # Alt+Space
    set_hotkey "$COPY_SCREEN_AREA" 115 1 "$((OPTION + SHIFT))" # Alt+Shift+S
    summary="Windows-style scrolling, Alt+Space for Spotlight, Alt+Shift+S to copy a clipping."
    ;;
  --undo)
    defaults write NSGlobalDomain com.apple.swipescrolldirection -bool true
    set_hotkey "$SPOTLIGHT" 32 49 "$COMMAND"
    set_hotkey "$COPY_SCREEN_AREA" 52 21 "$((CONTROL + SHIFT + COMMAND))"
    summary="Restored the macOS scrolling, Spotlight and screenshot defaults."
    ;;
  *)
    echo "usage: $0 [--undo]" >&2
    exit 2
    ;;
esac

# Apply now where macOS allows it; otherwise the next login picks it up
activate=/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings
if [[ -x "$activate" ]]; then
  "$activate" -u || true
fi

echo "$summary Log out and back in if something has not changed."
