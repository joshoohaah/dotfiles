#!/usr/bin/python3
"""Add or remove the dotfiles Alt+Tab rule in the selected Karabiner profile."""
import argparse
import json
from pathlib import Path
import runpy
import shutil
import subprocess
import tempfile


RULE_PATH = Path(__file__).resolve().parent.parent / "configs/karabiner-app-switching.json"


def selected_profile(config):
    selected = [profile for profile in config.get("profiles", []) if profile.get("selected")]
    if len(selected) != 1:
        raise ValueError("Expected exactly one selected Karabiner profile; select one in Karabiner first.")
    return selected[0]


def sync_modifier_swaps(config, keyboard_ids, connected_devices):
    """Preserve native swaps when physical events go through Karabiner."""
    profile = selected_profile(config)
    devices = profile.setdefault("devices", [])
    swaps = {
        "left_control": "left_command", "left_command": "left_control",
        "right_control": "right_command", "right_command": "right_control",
    }
    changed = False
    for connected in connected_devices:
        identifiers = connected["device_identifiers"]
        device_ids = (identifiers.get("vendor_id"), identifiers.get("product_id"))
        if (device_ids not in keyboard_ids or not identifiers.get("is_keyboard")
                or connected.get("is_built_in_keyboard") or identifiers.get("is_virtual_device")):
            continue
        device = next((item for item in devices if item["identifiers"] == identifiers), None)
        if device is None:
            device = {"identifiers": identifiers}
            devices.append(device)
        mappings = device.setdefault("simple_modifications", [])
        for source, target in swaps.items():
            existing = [item for item in mappings if item["from"].get("key_code") == source]
            desired = {"from": {"key_code": source}, "to": [{"key_code": target}]}
            if existing:
                if existing != [desired]:
                    raise ValueError(f"Keyboard {device_ids} has a custom {source} mapping; left unchanged.")
            else:
                mappings.append(desired)
                changed = True
    return changed


def update_config(config, rule, undo=False):
    profiles = config.get("profiles", [])
    selected = [profile for profile in profiles if profile.get("selected")]
    if not profiles and not undo:
        selected = [{"name": "Default profile", "selected": True}]
        config["profiles"] = selected
    profile = selected_profile(config)
    modifications = profile.setdefault("complex_modifications", {})
    rules = modifications.setdefault("rules", [])
    if not isinstance(rules, list):
        raise ValueError("Karabiner complex modification rules must be a list.")
    remaining = [item for item in rules if item.get("description") != rule["description"]]
    desired = remaining if undo else [rule, *remaining]
    if rules == desired:
        return False
    modifications["rules"] = desired
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--undo", action="store_true")
    parser.add_argument("--sync-control-command", action="store_true",
                        help="Copy existing native keyboard swaps into Karabiner for connected external keyboards.")
    args = parser.parse_args()
    if args.undo and args.sync_control_command:
        parser.error("--undo and --sync-control-command cannot be combined")
    path = Path.home() / ".config/karabiner/karabiner.json"
    try:
        rule = json.loads(RULE_PATH.read_text())["rules"][0]
        if path.is_symlink():
            raise ValueError(f"Refusing to replace a symlink: {path}")
        if args.undo and not path.exists():
            print("No Karabiner configuration to undo.")
            return
        original = path.read_bytes() if path.exists() else None
        config = json.loads(original) if original is not None else {}
        changed = update_config(config, rule, args.undo)
        if args.sync_control_command:
            keyboard = runpy.run_path(str(Path(__file__).with_name("swap-ctrl-command.py")))
            connected = subprocess.run(
                ["karabiner_cli", "--list-connected-devices"],
                capture_output=True, text=True, check=True,
            )
            changed = sync_modifier_swaps(
                config, keyboard["native_swapped_keyboards"](), json.loads(connected.stdout)
            ) or changed
        if not changed:
            print("Alt+Tab rule already configured." if not args.undo else "Alt+Tab rule already absent.")
            return
        path.parent.mkdir(parents=True, exist_ok=True)
        if original is not None:
            with tempfile.NamedTemporaryFile(prefix="karabiner.json.backup-", dir=path.parent, delete=False) as backup:
                backup.write(original)
                print(f"Previous configuration backed up to {backup.name}")
        with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as output:
            temporary = Path(output.name)
            try:
                json.dump(config, output, indent=2)
                output.write("\n")
                output.flush()
                if original is not None:
                    shutil.copymode(path, temporary)
                if (path.read_bytes() if path.exists() else None) != original:
                    raise ValueError("Karabiner configuration changed during setup; retry.")
                temporary.replace(path)
            finally:
                temporary.unlink(missing_ok=True)
        print("Alt+Tab rule removed." if args.undo else
              "Alt+Tab rule saved. Open Karabiner-Elements (17 or newer) and grant its requested permissions.")
    except (OSError, ValueError, TypeError, AttributeError, KeyError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"error: {error}\n")


if __name__ == "__main__":
    main()
