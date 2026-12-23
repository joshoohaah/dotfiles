#!/usr/bin/python3
"""Swap Control and Command on external keyboards, so Ctrl+C, Ctrl+F and
Ctrl+L work as they do on Windows. The built-in keyboard is left alone.

Same setting as System Settings > Keyboard > Keyboard Shortcuts > Modifier Keys.

Usage: ./scripts/swap-ctrl-command.py          choose keyboards to swap
       ./scripts/swap-ctrl-command.py --undo   put them back
"""
import plistlib
import re
import subprocess
import sys

# HID usage codes, as macOS stores them (0x7 page, shifted left by 32 bits)
LEFT_CONTROL, LEFT_COMMAND = 0x7000000E0, 0x7000000E3
RIGHT_CONTROL, RIGHT_COMMAND = 0x7000000E4, 0x7000000E7
SWAP = {
    LEFT_CONTROL: LEFT_COMMAND,
    LEFT_COMMAND: LEFT_CONTROL,
    RIGHT_CONTROL: RIGHT_COMMAND,
    RIGHT_COMMAND: RIGHT_CONTROL,
}
INTERNAL_TRANSPORTS = ("FIFO", "SPI")
MANUAL = "System Settings > Keyboard > Keyboard Shortcuts > Modifier Keys"


def walk(node):
    """Yield every dictionary in an ioreg tree."""
    if isinstance(node, dict):
        yield node
        yield from walk(node.get("IORegistryEntryChildren", []))
    elif isinstance(node, list):
        for child in node:
            yield from walk(child)


def is_external_keyboard(device):
    return (
        device.get("PrimaryUsagePage") == 1
        and device.get("PrimaryUsage") == 6
        and device.get("VendorID")
        and device.get("ProductID")
        and not device.get("Built-In")
        and device.get("Transport") not in INTERNAL_TRANSPORTS
    )


def external_keyboards():
    """Return {(vendor id, product id): name}."""
    raw = subprocess.run(
        ["ioreg", "-a", "-l", "-r", "-c", "IOHIDDevice"], capture_output=True, check=True
    ).stdout
    tree = plistlib.loads(raw) if raw.strip() else []
    return {
        (d["VendorID"], d["ProductID"]): d.get("Product", "Unnamed keyboard")
        for d in walk(tree)
        if is_external_keyboard(d)
    }


def defaults(*args):
    return subprocess.run(["defaults", "-currentHost", *args], capture_output=True, text=True)


def current_state(key):
    """Return "none", "swapped" or "custom" for a keyboard's saved mapping."""
    result = defaults("read", "-g", key)
    if result.returncode != 0:
        return "none"
    pairs = {
        frozenset(map(int, re.findall(r"= \"?(\d+)", block)))
        for block in re.findall(r"\{(.*?)\}", result.stdout, re.S)
    }
    count = result.stdout.count("HIDKeyboardModifierMappingSrc")
    ours = {frozenset(pair) for pair in SWAP.items()}
    return "swapped" if pairs == ours and count == len(SWAP) else "custom"


def write_swap(key):
    entries = [
        "<dict>"
        f"<key>HIDKeyboardModifierMappingSrc</key><integer>{src}</integer>"
        f"<key>HIDKeyboardModifierMappingDst</key><integer>{dst}</integer>"
        "</dict>"
        for src, dst in SWAP.items()
    ]
    return defaults("write", "-g", key, "-array", *entries)


def native_swapped_keyboards():
    """Return device IDs with exactly our saved native Control/Command swap."""
    result = subprocess.run(
        ["defaults", "-currentHost", "export", "NSGlobalDomain", "-"],
        capture_output=True, check=True,
    )
    preferences = plistlib.loads(result.stdout)
    keyboards = set()
    for key, entries in preferences.items():
        match = re.fullmatch(r"com\.apple\.keyboard\.modifiermapping\.(\d+)-(\d+)-0", key)
        if not match or not isinstance(entries, list) or len(entries) != len(SWAP):
            continue
        if not all(isinstance(entry, dict) for entry in entries):
            continue
        pairs = {
            (entry.get("HIDKeyboardModifierMappingSrc"), entry.get("HIDKeyboardModifierMappingDst"))
            for entry in entries
        }
        if pairs == set(SWAP.items()):
            keyboards.add(tuple(map(int, match.groups())))
    return keyboards


def main():
    if sys.argv[1:] not in ([], ["--undo"]):
        sys.exit(__doc__)
    undo = bool(sys.argv[1:])
    keyboards = external_keyboards()
    if not keyboards:
        sys.exit(f"No external keyboard found. Plug it in and retry, or use {MANUAL}.")

    changed = False
    for (vendor, product), name in keyboards.items():
        key = f"com.apple.keyboard.modifiermapping.{vendor}-{product}-0"
        state = current_state(key)
        if state == "custom":
            print(f"{name}: has its own key mapping, left alone. Change it in {MANUAL}.")
            continue
        if (state == "swapped") != undo:
            print(f"{name}: nothing to do.")
            continue
        question = "Undo the swap" if undo else "Swap Control and Command"
        if not input(f"{question} on '{name}'? [y/N] ").lower().startswith("y"):
            continue
        result = defaults("delete", "-g", key) if undo else write_swap(key)
        if result.returncode != 0:
            sys.exit(f"{name}: could not save the setting: {result.stderr.strip()}")
        print(f"{name}: {'restored' if undo else 'swapped'}.")
        changed = True

    if changed:
        print("Log out and back in for this to take effect.")
        if not undo:
            print(
                "Terminal tip: to keep Ctrl+C as 'stop' in iTerm2, swap Control and Command\n"
                "back under iTerm2 > Settings > Keys > Remap Modifiers. That setting covers\n"
                "every keyboard, including the built-in one."
            )


if __name__ == "__main__":
    main()
