#!/usr/bin/python3
"""Add or remove the dotfiles Alt+Tab rule in the selected Karabiner profile."""
import argparse
import json
from pathlib import Path
import shutil
import tempfile


RULE_PATH = Path(__file__).resolve().parent.parent / "configs/karabiner-app-switching.json"


def update_config(config, rule, undo=False):
    profiles = config.get("profiles", [])
    selected = [profile for profile in profiles if profile.get("selected")]
    if not profiles and not undo:
        selected = [{"name": "Default profile", "selected": True}]
        config["profiles"] = selected
    if len(selected) != 1:
        raise ValueError("Expected exactly one selected Karabiner profile; select one in Karabiner first.")
    profile = selected[0]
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
    args = parser.parse_args()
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
        if not update_config(config, rule, args.undo):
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
    except (OSError, ValueError, TypeError, AttributeError) as error:
        parser.exit(1, f"error: {error}\n")


if __name__ == "__main__":
    main()
