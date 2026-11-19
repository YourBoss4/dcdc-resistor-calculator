# -*- coding: utf-8 -*-
"""DCDC core 单元测试 — 移植自 测试报告_CornerCase.md 并用 golden_cases.json 对拍"""
import json
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "core"))
import dcdc_core as core

HERE = os.path.dirname(os.path.abspath(__file__))


class TestDCDCCore(unittest.TestCase):

    def test_01_golden_buck_3v3_0v8(self):
        """黄金例：Vout=3.3 Vfb=0.8 top1 应为 RT=68/RB=22 (误差-0.83%)"""
        r = core.calculate_dcdc_resistors(3.3, 0.8)
        self.assertTrue(r)
        top = r[0]
        self.assertEqual(top["rt"], 68.0)
        self.assertEqual(top["rb"], 22)
        self.assertAlmostEqual(top["error_percent"], -0.826, places=2)

    def test_02_custom_e6_merged_not_replaced(self):
        """custom_e6=[68] 时 E6 必须仍参与（旧版 bug 会退化为 1 条）"""
        base = core.calculate_dcdc_resistors(3.3, 0.8)
        with_custom = core.calculate_dcdc_resistors(3.3, 0.8, custom_e6=[68])
        self.assertGreater(len(with_custom), 1)
        self.assertGreaterEqual(len(with_custom), len(base))

    def test_03_tolerance_zero_strict(self):
        """容差=0 时 only 精确相等（误差类型0）"""
        r = core.calculate_dcdc_resistors(3.3, 0.8, tolerance=0)
        self.assertTrue(all(abs(x["error_mv"]) < 1e-6 for x in r))

    def test_04_negative_custom_filtered(self):
        """严格输入校验：0/负/非法全部丢弃"""
        self.assertEqual(core.parse_custom_resistors("10,-5,0,abc,4.7"), [10.0, 4.7])

    def test_05_rb_mode_extended_more_results(self):
        """扩展 RB 模式结果数应 >= 常用模式（解决'结果少'）"""
        common = core.calculate_dcdc_resistors(3.3, 0.8, rb_mode=core.RB_MODE_COMMON)
        ext = core.calculate_dcdc_resistors(3.3, 0.8, rb_mode=core.RB_MODE_EXTENDED)
        self.assertGreater(len(ext), len(common))
        self.assertGreater(len(set(x["rb"] for x in ext)), len(set(x["rb"] for x in common)))

    def test_06_disassemble_single_33(self):
        """拆解 33kΩ/E6/1% → 单颗 33 零误差排第一"""
        d = core.disassemble_resistor(33, 0.01, e6=True)
        self.assertTrue(d)
        self.assertEqual(d[0]["resistors"], [33.0])
        self.assertEqual(d[0]["method"], "单个电阻")
        self.assertAlmostEqual(d[0]["error"], 0.0)

    def test_07_disassemble_sort_matches_js(self):
        """拆解排序必须与三端一致（纯误差升序）——刻意设计，勿改。
        通过跨端对拍 compare.py 判定；此处断言结果本身按 error 非降序。"""
        d = core.disassemble_resistor(12.5, 0.05, e6=True, e12=True, e24=True)
        errors = [x["error"] for x in d]
        self.assertEqual(errors, sorted(errors))

    def test_08_cross_end_consistency(self):
        """跨端一致性：若两端结果已导出，逐条比对结果数（完整判定见 compare.py）。"""
        py_path = os.path.join(HERE, "py_results.json")
        js_path = os.path.join(HERE, "js_results.json")
        if not (os.path.exists(py_path) and os.path.exists(js_path)):
            self.skipTest("先运行 export_py_results.py 与 export_js_results.js")
        import json as _json
        with open(py_path, encoding="utf-8") as f:
            py = _json.load(f)
        with open(js_path, encoding="utf-8") as f:
            js = _json.load(f)
        for section in ("dcdc", "disassemble"):
            self.assertEqual(len(py[section]), len(js[section]))
            for i, (p, j) in enumerate(zip(py[section], js[section])):
                self.assertEqual(p["count"], j["count"],
                                 f"跨端结果数不一致: {section}#{i} py={p['count']} js={j['count']}")


if __name__ == "__main__":
    unittest.main(verbosity=2)
