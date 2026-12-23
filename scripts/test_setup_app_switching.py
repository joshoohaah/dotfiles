import copy
import importlib.util
import json
from pathlib import Path
import unittest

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


if __name__ == "__main__":
    unittest.main()
