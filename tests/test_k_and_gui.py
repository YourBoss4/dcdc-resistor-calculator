# -*- coding: utf-8 -*-
"""K 比例完整化 + GUI 集成契约 测试（边界/判定/回归）"""
import inspect
import os
import sys
import time
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "core"))
import dcdc_core as core


class TestKAdvancedParams(unittest.TestCase):

    def setUp(self):
        self.kw = dict(use_e24=True, r1_bounds=(5, 1000), r2_bounds=(4, 100))

    def test_01_max_parts_1_only_single(self):
        """颗数约束=1：R1/R2 都只能是单颗"""
        r = core.solve_k_ratio_advanced(4.5, 0.01, max_parts=1,
                                        max_results=500, **self.kw)
        for x in r:
            self.assertEqual(x["r1_way"]["count"], 1)
            self.assertEqual(x["r2_way"]["count"], 1)

    def test_02_max_parts_validation(self):
        """颗数约束只接受 1/2/3"""
        for bad in (0, 4, -1):
            with self.assertRaises(ValueError):
                core.solve_k_ratio_advanced(4.5, 0.01, max_parts=bad, **self.kw)

    def test_03_r1_series_toggle(self):
        """R1 禁串联 → 结果中 R1 无串联实现"""
        r = core.solve_k_ratio_advanced(4.5, 0.01, max_parts=2,
                                        r1_allow_series=False,
                                        max_results=500, **self.kw)
        self.assertTrue(r)
        self.assertTrue(all(x["r1_way"]["method"] != "串联" for x in r))

    def test_04_r2_parallel_toggle(self):
        """R2 禁并联 → 结果中 R2 无并联实现"""
        r = core.solve_k_ratio_advanced(4.5, 0.01, max_parts=2,
                                        r2_allow_parallel=False,
                                        max_results=500, **self.kw)
        self.assertTrue(r)
        self.assertTrue(all(x["r2_way"]["method"] != "并联" for x in r))

    def test_05_both_ways_disabled_means_single_only(self):
        """R1/R2 串并全禁 → 等价单颗"""
        r = core.solve_k_ratio_advanced(
            4.5, 0.01, max_parts=2,
            r1_allow_series=False, r1_allow_parallel=False,
            r2_allow_series=False, r2_allow_parallel=False,
            max_results=500, **self.kw)
        for x in r:
            self.assertEqual(x["r1_way"]["method"], "单颗")
            self.assertEqual(x["r2_way"]["method"], "单颗")

    def test_06_six_cases_still_hit_with_toggles_default(self):
        """默认参数下仍命中用户 6 方案（回归保护）"""
        start = time.time()
        r = core.solve_k_ratio_advanced(4.5, 0.01, max_parts=2,
                                        max_results=2000, **self.kw)
        self.assertLess(time.time() - start, 2.0)
        got = {(round(x["r1"], 2), x["r2"]) for x in r}
        for rt, rb in [(45.055, 10), (54, 12), (90, 20),
                       (109, 24), (122, 27), (136, 30)]:
            self.assertTrue(any(abs(a - rt) < 0.1 and b == rb for a, b in got))

    def test_07_tolerance_zero_strict(self):
        """tol=0 仅保留 k_actual 精确等于 target"""
        r = core.solve_k_ratio_advanced(4.5, 0.0, max_parts=1,
                                        max_results=500, **self.kw)
        for x in r:
            self.assertAlmostEqual(x["k_actual"], 4.5, places=6)

    def test_08_priority_single_first(self):
        """优先级：单颗组合(count小)排在多颗前"""
        r = core.solve_k_ratio_advanced(4.5, 0.02, max_parts=2,
                                        max_results=500, **self.kw)
        counts = [x["priority"][0] for x in r]
        self.assertEqual(counts, sorted(counts))

    def test_09_forbidden_excluded_from_parts(self):
        """禁止元件不出现在任何用料中"""
        r = core.solve_k_ratio_advanced(4.5, 0.02, max_parts=3,
                                        forbidden=[10, 20],
                                        max_results=500, **self.kw)
        for x in r:
            self.assertNotIn(10, x["r1_way"]["parts"] + x["r2_way"]["parts"])
            self.assertNotIn(20, x["r1_way"]["parts"] + x["r2_way"]["parts"])

    def test_10_invalid_inputs(self):
        """非法输入必须抛异常（不是静默返回空）"""
        for bad_k in (0, -1, float("nan")):
            with self.assertRaises(ValueError):
                core.solve_k_ratio_advanced(bad_k, 0.01, **self.kw)
        for bad_tol in (-1, float("inf")):
            with self.assertRaises(ValueError):
                core.solve_k_ratio_advanced(4.5, bad_tol, **self.kw)


class TestGUIContract(unittest.TestCase):
    """GUI 调用层契约（不需真的启动窗口，用签名核对防止大写键 bug 回归）"""

    def test_11_disassemble_keyword_contract(self):
        """disassemble_resistor 的系列参数是小写 e6/e12/e24/e96"""
        params = inspect.signature(core.disassemble_resistor).parameters
        for key in ("e6", "e12", "e24", "e96"):
            self.assertIn(key, params)
            self.assertNotIn(key.upper(), params)

    def test_12_gui_uses_lower_keys(self):
        """GUI 源码里拆解调用必须用 .lower() 转换系列键"""
        gui_path = os.path.join(os.path.dirname(__file__), "..", "desktop", "gui.py")
        if not os.path.exists(gui_path):
            self.skipTest("gui.py 不存在")
        with open(gui_path, encoding="utf-8") as f:
            src = f.read()
        self.assertIn("s.lower()", src, msg="GUI 必须用 s.lower() 传小写系列键")


if __name__ == "__main__":
    unittest.main(verbosity=2)
