"""
Unified automated tests for dcdc-resistor-calculator (integrated with HW_clac core & inventory).
Run with: python3 -m unittest test_single_resistor.py -v
"""

import json
import os
import tempfile
import unittest

import dcdc_resistor_calculator_v01 as v1
import dcdc_resistor_calculator_v02 as v2
from core import dcdc_core as dc
from core import inventory as inv
import DCDC2_Designer_RTresistor_calc_GUI as gui


class TestDesignDecisionsAndTables(unittest.TestCase):
    def test_dcdc_e6_omits_1_5_while_disassemble_includes_1_5(self):
        # Per docs/DESIGN_DECISIONS.md (deliberate design decision from HW_clac)
        self.assertEqual(dc.E6_BASE, [1.0, 2.2, 3.3, 4.7, 6.8])
        self.assertEqual(dc.E6_BASE_FULL, [1.0, 1.5, 2.2, 3.3, 4.7, 6.8])
        self.assertEqual(v1.E6_BASE, [1.0, 2.2, 3.3, 4.7, 6.8])
        self.assertEqual(v2.E6_BASE, [1.0, 2.2, 3.3, 4.7, 6.8])

    def test_e96_exact_96_values_with_2_15(self):
        self.assertEqual(len(dc.E96_BASE), 96)
        self.assertIn(2.15, dc.E96_BASE)
        self.assertNotIn(2.16, dc.E96_BASE)

    def test_rb_values_include_22(self):
        expected = [4.7, 10, 22, 47, 100]
        self.assertEqual(dc.RB_VALUES, expected)
        self.assertEqual(v1.RB_VALUES, expected)
        self.assertEqual(v2.RB_VALUES, expected)


class TestHWClacCoreIntegration(unittest.TestCase):
    def test_inventory_6_user_verification_cases_3v3_0v6(self):
        res = dc.calculate_dcdc_resistors(
            3.3, 0.6, tolerance=1.0,
            rb_mode=dc.RB_MODE_INVENTORY,
            inventory=inv.R50W_E24_PLUS,
            prefer_parallel=True,
        )
        for expr, rt_val, rb_val, _nom in inv.VERIFY_CASES_3V3_0V6:
            matched = any(abs(r["rb"] - rb_val) < 1e-3 and abs(r["rt"] - rt_val) < 1e-2 for r in res)
            self.assertTrue(matched, f"Missing verified case {expr} / RB={rb_val}")

    def test_golden_cases_execute_cleanly(self):
        path = os.path.join(os.path.dirname(__file__), "tests", "golden_cases.json")
        with open(path, encoding="utf-8") as fh:
            data = json.load(fh)
        for case in data["dcdc"]:
            res = dc.calculate_dcdc_resistors(
                case["vout"], case["vfb"], case["tolerance"],
                custom_e6=case.get("customE6"),
            )
            self.assertIsInstance(res, list)
            if case["tolerance"] == 0:
                for item in res:
                    self.assertLessEqual(abs(item["error_percent"]), 1e-6)
        for case in data["disassemble"]:
            opts = case["options"]
            res = dc.disassemble_resistor(
                case["target"], case["precision"],
                e6=opts.get("e6", False),
                e12=opts.get("e12", False),
                e24=opts.get("e24", False),
                e96=opts.get("e96", False),
                custom=opts.get("custom"),
            )
            self.assertGreater(len(res), 0)
            # Disassemble must be sorted monotonically by error ascending
            errs = [item["error"] for item in res]
            self.assertEqual(errs, sorted(errs))

    def test_unit_and_silkscreen_parser(self):
        self.assertEqual(gui.parse_custom_friendly("4R7， 2K2; 470Ω 10k 1M5 -5 abc 0"), [0.0047, 2.2, 0.47, 10.0, 1500.0])

    def test_k_ratio_basic_and_advanced(self):
        basic = dc.find_k_ratio_resistors(4.5, precision=0.005)
        self.assertGreater(len(basic), 0)
        adv = dc.solve_k_ratio_advanced(4.5, tolerance=0.005, use_e24=True, max_parts=2)
        self.assertGreater(len(adv), 0)

    def test_reverse_resistor_manual_series_no_auto_upgrade_and_identical_pairs(self):
        # 10||10 = 5 kΩ must be found
        out = dc.reverse_resistor(5.0, precision=0.001, series="E6")
        self.assertEqual(out["series"], ["E6"])
        self.assertTrue(any(item["method"] == "并联" and [v for v, _ in item["resistors"]] == [10.0, 10.0] for item in out["results"]))
        # Impossible tiny precision in E6 must NOT auto-upgrade
        miss = dc.reverse_resistor(12.345, precision=0.00001, series="E6")
        self.assertIsNone(miss["series"])
        self.assertEqual(miss["results"], [])

    def test_prefer_parallel_and_asymmetric_error_window(self):
        res = dc.calculate_dcdc_resistors(3.3, 0.8, tolerance=3.0, prefer_parallel=True)
        self.assertGreater(len(res), 0)
        for item in res:
            self.assertGreaterEqual(item["error_percent"], -1.0 - 1e-6)
            self.assertLessEqual(item["error_percent"], 3.0 + 1e-6)
        # First 2-part result with prefer_parallel should be parallel
        two_part = [r for r in res if r["resistor_count"] == 2]
        if two_part:
            self.assertEqual(two_part[0]["method"], "并联")


class TestCLICompatibility(unittest.TestCase):
    def test_custom_e6_and_validation_in_v1_v2(self):
        r1 = v1.calculate_dcdc_resistors(2.0, 1.0, custom_e6=[10.0], custom_rb=[10.0])
        self.assertEqual(r1[0]["rt"], 10.0)
        r2 = v2.calculate_dcdc_resistors(2.0, 1.0, custom_e6=[10.0], custom_rb=[10.0])
        self.assertEqual(r2[0]["rt"], 10.0)
        with self.assertRaises(ValueError):
            v2.calculate_dcdc_resistors(3.3, 0)
        self.assertEqual(v2.calculate_dcdc_resistors(0.5, 0.8), [])

    def test_bilingual_txt_export_v2(self):
        results = v2.calculate_dcdc_resistors(3.3, 0.8)
        self.assertTrue(results)
        with tempfile.TemporaryDirectory() as tmp:
            path = v2.export_results_to_txt(results, 3.3, 0.8, output_dir=tmp)
            with open(path, encoding="utf-8") as fh:
                content = fh.read()
            self.assertIn("Series", content)
            self.assertNotIn("and 100 串联", content)


class TestGUIV4Contracts(unittest.TestCase):
    def test_i18n_key_parity_zh_en(self):
        self.assertEqual(set(gui.TRANSLATIONS["zh"].keys()), set(gui.TRANSLATIONS["en"].keys()))

    def test_chinese_method_literals_mapped_at_display_layer_only(self):
        self.assertEqual(gui.tr_method("en", "单颗"), "Single")
        self.assertEqual(gui.tr_method("en", "并联"), "Parallel")
        self.assertEqual(gui.tr_method("en", "串联"), "Series")
        self.assertEqual(gui.tr_method("en", "三并"), "3-Parallel")
        self.assertEqual(gui.tr_method("zh", "并联"), "并联")


if __name__ == "__main__":
    unittest.main()
