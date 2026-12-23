import copy
import importlib.util
import json
from pathlib import Path
import plistlib
import runpy
from types import SimpleNamespace
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "setup_app_switching", Path(__file__).with_name("setup-app-switching.py")
)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
RULE = json.loads(module.RULE_PATH.read_text())["rules"][0]


class AppSwitchingTests(unittest.TestCase):
    def test_preserves_other_profiles_and_rules_and_is_repeatable(self):
        other = {"description": "User rule", "manipulators": []}
        config = {"profiles": [
            {"name": "Work", "selected": True, "complex_modifications": {"rules": [other]}},
            {"name": "Other", "selected": False},
        ]}
        original = copy.deepcopy(config)
        self.assertTrue(module.update_config(config, RULE))
        self.assertEqual(config["profiles"][0]["complex_modifications"]["rules"], [RULE, other])
        self.assertEqual(config["profiles"][1], original["profiles"][1])
        self.assertFalse(module.update_config(config, RULE))
        self.assertTrue(module.update_config(config, RULE, undo=True))
        self.assertEqual(config, original)

    def test_creates_profile_and_replaces_old_managed_rule(self):
        config = {}
        self.assertTrue(module.update_config(config, RULE))
        rules = config["profiles"][0]["complex_modifications"]["rules"]
        rules[0] = {"description": RULE["description"], "manipulators": []}
        self.assertTrue(module.update_config(config, RULE))
        self.assertEqual(config["profiles"][0]["complex_modifications"]["rules"], [RULE])

    def test_rejects_ambiguous_profile_without_changes(self):
        config = {"profiles": [{"selected": True}, {"selected": True}]}
        original = copy.deepcopy(config)
        with self.assertRaises(ValueError):
            module.update_config(config, RULE)
        self.assertEqual(config, original)

    def test_option_is_retained_until_tab_is_pressed(self):
        for side, manipulator in zip(("left", "right"), RULE["manipulators"]):
            self.assertEqual(manipulator["to"], [{"key_code": f"{side}_option"}])
            trigger = manipulator["to_if_other_key_pressed"][0]
            self.assertEqual(trigger["other_keys"][0]["key_code"], "tab")
            self.assertEqual(trigger["to"], [{"key_code": f"{side}_command"}])

    def test_syncs_only_saved_external_swaps_and_preserves_devices(self):
        external = {"vendor_id": 1, "product_id": 2, "is_keyboard": True, "is_pointing_device": True}
        builtin = {"vendor_id": 3, "product_id": 4, "is_keyboard": True}
        unrelated = {"from": {"key_code": "caps_lock"}, "to": [{"key_code": "escape"}]}
        config = {"profiles": [{"selected": True, "devices": [
            {"identifiers": external, "ignore": False, "simple_modifications": [unrelated]}
        ]}]}
        connected = [
            {"device_identifiers": external},
            {"device_identifiers": builtin, "is_built_in_keyboard": True},
        ]
        self.assertTrue(module.sync_modifier_swaps(config, {(1, 2), (3, 4)}, connected))
        devices = config["profiles"][0]["devices"]
        self.assertEqual(len(devices), 1)
        self.assertFalse(devices[0]["ignore"])
        self.assertEqual(devices[0]["simple_modifications"][0], unrelated)
        mappings = {item["from"]["key_code"]: item["to"][0]["key_code"]
                    for item in devices[0]["simple_modifications"]}
        self.assertEqual(mappings["left_control"], "left_command")
        self.assertEqual(mappings["right_control"], "right_command")
        self.assertEqual(mappings["left_command"], "left_control")
        self.assertFalse(module.sync_modifier_swaps(config, {(1, 2)}, connected))

    def test_sync_rejects_conflicting_modifier_mapping(self):
        identifiers = {"vendor_id": 1, "product_id": 2, "is_keyboard": True}
        config = {"profiles": [{"selected": True, "devices": [
            {"identifiers": identifiers, "simple_modifications": [
                {"from": {"key_code": "left_control"}, "to": [{"key_code": "escape"}]}
            ]}
        ]}]}
        with self.assertRaises(ValueError):
            module.sync_modifier_swaps(config, {(1, 2)}, [{"device_identifiers": identifiers}])

    def test_native_swap_detection_requires_exact_directional_mapping(self):
        keyboard = runpy.run_path(str(Path(__file__).with_name("swap-ctrl-command.py")))
        entries = [{"HIDKeyboardModifierMappingSrc": source, "HIDKeyboardModifierMappingDst": target}
                   for source, target in keyboard["SWAP"].items()]
        custom = copy.deepcopy(entries)
        custom[0]["HIDKeyboardModifierMappingSrc"] = custom[0]["HIDKeyboardModifierMappingDst"]
        preferences = {
            "com.apple.keyboard.modifiermapping.1-2-0": entries,
            "com.apple.keyboard.modifiermapping.3-4-0": custom,
            "unrelated": entries,
        }
        with patch("subprocess.run", return_value=SimpleNamespace(stdout=plistlib.dumps(preferences))):
            self.assertEqual(keyboard["native_swapped_keyboards"](), {(1, 2)})


if __name__ == "__main__":
    unittest.main()
