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

    def test_03b_bug6_fp_boundary_exact_hits(self):
        """bug#6 回归：容差边界浮点噪声不得吞掉精确解（2026-11-20 四端同步修复）。

        - K=0.5（0.9V@0.6V）指定 RB=20：10k 单颗精确命中，tolerance=0 必须返回 1 行
        - K=2（1.8V@0.6V）指定 RB=10：10+10 串联与 22||220 并联精确命中，必须返回 2 行
        - ep 恰好 = tolerance（1.2V@0.808V RB=4.7 → 4.7||4.7 = +1.0% 边界）tolerance=1 必须命中
        """
        r = core.calculate_dcdc_resistors(0.9, 0.6, 0, custom_rb=[20])
        self.assertEqual(len(r), 1, f"K=0.5/RB=20 精确解丢失: {r}")
        self.assertEqual((r[0]["rt"], r[0]["method"]), (10.0, "单颗"))

        r = core.calculate_dcdc_resistors(1.8, 0.6, 0, custom_rb=[10])
        self.assertEqual(len(r), 2, f"K=2/RB=10 精确解丢失: {r}")
        methods = {(tuple(x["resistors"]), x["method"]) for x in r}
        self.assertIn(((10.0, 10.0), "串联"), methods)
        self.assertIn(((22.0, 220.0), "并联"), methods)

        r = core.calculate_dcdc_resistors(1.2, 0.808, 1, custom_rb=[4.7])
        self.assertTrue(any(
            x["method"] == "并联" and tuple(x["resistors"]) == (4.7, 4.7)
            for x in r), f"边界解 4.7||4.7 丢失: {r}")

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

    def test_06b_dcdc_derived_rt_sequence_all_solvable(self):
        """拆解测试序列契约 v2（2026-11-20）：DCDC 环节 RB∈{10,22,47,100}k 下
        22 Vout × 17 真实芯片 VFB 场景的目标 RT = K×RB，去重 971 值（见
        tests/dcdc_derived_rt.json）。契约：
        ① 全量 971 值拆解"可计算"（不抛异常，无解时正确返回空——无解值本身
           也是有效测试输入，验证工具正确报告无解）；
        ② 可拆解域内（RT ≤ 1000kΩ，即拆解网格物理上限）在 E6+E24@1% 口径下
           必须 100% 有解。
        Flutter 拆解页预设胶囊 = 该序列按 K 四段的分层精选。"""
        seq_path = os.path.join(HERE, "dcdc_derived_rt.json")
        with open(seq_path, encoding="utf-8") as f:
            seq = json.load(f)
        entries = seq["entries"]
        self.assertEqual(seq["count"], 971, "全量序列应为 971 个唯一 RT 值")
        self.assertEqual(len(entries), 971)
        for e in entries:
            rt = e["rt"]
            d = core.disassemble_resistor(rt, 0.01, e6=True, e24=True)
            if rt <= 1000.0:
                self.assertTrue(d, f"RT={rt}k 在可拆解域内却无解（E6+E24@1%）")
            if d:
                # 构成重算自洽
                if d[0]["method"] == "串联":
                    total = sum(d[0]["resistors"])
                elif d[0]["method"] == "并联":
                    total = core.parallel_resistance(d[0]["resistors"][0],
                                                     d[0]["resistors"][1])
                else:
                    total = d[0]["resistors"][0]
                self.assertIsNotNone(total)
                self.assertAlmostEqual(total, d[0]["total"], places=2)
        stats = seq["stats"]
        self.assertEqual(stats["e6e24_1pct_solvable"], 949,
                         "可拆解域统计应与 JSON 生成时一致")

    def test_06c_disassemble_page_default_68_75(self):
        """拆解页默认值 68.75k（3.3V@0.8V·RB=22k 衍生）→ 100‖220 精确还原"""
        d = core.disassemble_resistor(68.75, 0.01, e6=True, e24=True)
        self.assertTrue(d)
        self.assertEqual(d[0]["method"], "并联")
        self.assertEqual(tuple(d[0]["resistors"]), (100.0, 220.0))
        self.assertAlmostEqual(d[0]["total"], 68.75, places=3)
        self.assertAlmostEqual(d[0]["error"], 0.0, places=9)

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
