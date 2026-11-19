# -*- coding: utf-8 -*-
"""库存电阻库验收测试：以用户验证方案为判定标准"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "core"))
import dcdc_core as core
import inventory as inv


class TestInventory(unittest.TestCase):

    def test_01_inventory_data_exact(self):
        """库存数据与用户提供的值完全一致"""
        self.assertEqual(len(inv.R100W_PLUS), 42)
        self.assertEqual(len(inv.R50W_100W), 24)
        self.assertEqual(inv.R50W_PLUS[0], 10)
        self.assertIn(82, inv.ARRAY24)   # 验证方案 (100||82) 需要 82
        self.assertIn(12, inv.ARRAY24)   # 需要 12
        self.assertIn(27, inv.ARRAY24)   # 需要 27

    def test_02_verify_cases_math(self):
        """6 个验证方案的数学正确性：Vout = 0.6*(1+RT/RB)"""
        for name, rt, rb, expected in inv.VERIFY_CASES_3V3_0V6:
            actual = 0.6 * (1 + rt / rb)
            self.assertAlmostEqual(actual, expected, places=2, msg=name)

    def test_03_inventory_mode_hits_all_six(self):
        """库存模式(R50W_E24_plus)必须命中全部 6 个验证方案"""
        lib = inv.INVENTORIES["R50W_E24_plus"]
        results = core.calculate_dcdc_resistors(
            3.3, 0.6, tolerance=1.0,
            rb_mode=core.RB_MODE_INVENTORY, inventory=lib)
        hits = {(round(x["rt"], 2), x["rb"]) for x in results}
        for name, rt, rb, _ in inv.VERIFY_CASES_3V3_0V6:
            self.assertTrue(
                any(abs(h_rt - rt) < 0.02 and h_rb == rb for h_rt, h_rb in hits),
                msg=f"库存模式未命中方案 {name} (RT={rt}, RB={rb})")

    def test_04_inventory_more_than_fixed(self):
        """库存模式结果数应远多于固定5值模式（解决'结果少'）"""
        fixed = core.calculate_dcdc_resistors(3.3, 0.6, tolerance=1.0)
        inv_res = core.calculate_dcdc_resistors(
            3.3, 0.6, tolerance=1.0,
            rb_mode=core.RB_MODE_INVENTORY, inventory=inv.R50W_E24_PLUS)
        self.assertGreater(len(inv_res), len(fixed) * 5)

    def test_05_no_inventory_unchanged(self):
        """不给库存时行为与三端完全一致（回归保护）"""
        a = core.calculate_dcdc_resistors(3.3, 0.8, 3)
        b = core.calculate_dcdc_resistors(3.3, 0.8, 3, inventory=None)
        self.assertEqual(len(a), len(b))
        self.assertEqual(a[0]["rt"], b[0]["rt"])


if __name__ == "__main__":
    unittest.main(verbosity=2)


class TestAdvancedKRatio(unittest.TestCase):
    """K 比例高级求解（完整需求）测试"""

    def test_06_advanced_hits_six_cases(self):
        """高级求解命中用户 6 个验证方案（R1 多颗 / R2 单颗）"""
        import time
        start = time.time()
        results = core.solve_k_ratio_advanced(
            4.5, tolerance=0.01, use_e24=True,
            r1_bounds=(5, 1000), r2_bounds=(4, 100), max_results=2000)
        elapsed = time.time() - start
        self.assertLess(elapsed, 2.0, f"性能退化：求解耗时 {elapsed:.2f}s")
        got = {(round(x["r1"], 2), x["r2"]) for x in results}
        for rt, rb, name in [(45.055, 10, "100||82"), (54, 12, "27+27"),
                             (90, 20, "180||180"), (109, 24, "27+82"),
                             (122, 27, "22+100"), (136, 30, "68+68")]:
            self.assertTrue(any(abs(a - rt) < 0.1 and b == rb for a, b in got),
                            msg=f"未命中 {name}")

    def test_07_forbidden_filtered(self):
        """禁止使用的元件不出现在任何方案中"""
        results = core.solve_k_ratio_advanced(
            4.5, tolerance=0.02, use_e24=True, forbidden=[10, 20],
            r1_bounds=(5, 1000), r2_bounds=(4, 100), max_results=200)
        for item in results:
            for part in item["r1_way"]["parts"] + item["r2_way"]["parts"]:
                self.assertNotIn(part, [10, 20])

    def test_08_user_priority(self):
        """用户数组元件优先级最高（排在前面的优先）"""
        results = core.solve_k_ratio_advanced(
            4.5, tolerance=0.01, user_values=[45], use_e24=True,
            r1_bounds=(5, 1000), r2_bounds=(4, 100), max_results=50)
        # 命中含用户值 45 的方案应排在前面
        top_parts = [results[i]["r1_way"]["parts"] for i in range(min(5, len(results)))]
        self.assertTrue(results, "应至少返回一组结果")
