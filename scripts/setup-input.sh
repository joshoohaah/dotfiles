#!/usr/bin/env bash
# Windows-style input: traditional scroll direction, and Alt+Space for Spotlight.
# Usage: ./scripts/setup-input.sh          apply
#        ./scripts/setup-input.sh --undo   back to the macOS defaults
set -euo pipefail

OPTION_KEY=524288 # Alt on a PC keyboard
COMMAND_KEY=1048576
SPOTLIGHT_HOTKEY=64 # "Show Spotlight search" in AppleSymbolicHotKeys

case "${1:-}" in
  "") natural_scroll=false modifier=$OPTION_KEY shortcut="Alt+Space" ;;
  --undo) natural_scroll=true modifier=$COMMAND_KEY shortcut="Command+Space" ;;
  *) echo "usage: $0 [--undo]" >&2; exit 2 ;;
esac

# One setting covers both the mouse and the trackpad
defaults write NSGlobalDomain com.apple.swipescrolldirection -bool "$natural_scroll"

# Parameters are: ASCII code (32 = space), key code (49 = space), modifier
defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add "$SPOTLIGHT_HOTKEY" "
<dict>
  <key>enabled</key><true/>
  <key>value</key><dict>
    <key>type</key><string>standard</string>
    <key>parameters</key>
    <array><integer>32</integer><integer>49</integer><integer>$modifier</integer></array>
  </dict>
</dict>"

# Apply now where macOS allows it; otherwise the next login picks it up
activate=/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings
if [[ -x "$activate" ]]; then
  "$activate" -u || true
fi

echo "Natural scrolling: $natural_scroll. Spotlight: $shortcut. Log out and back in if either has not changed."
