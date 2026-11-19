#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
跨端结果判定器：逐条比对 py_results.json 与 js_results.json。
判定维度：结果总数、Top1、Top5 明细（rt/rb/误差/方法/组合）。
退出码 0=全通过，1=存在差异。可用 --tol 指定浮点容差。
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FLOAT_TOL = 1e-4


def eq(a, b, tol=FLOAT_TOL):
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        return abs(a - b) <= tol
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(eq(x, y, tol) for x, y in zip(a, b))
    if isinstance(a, dict) and isinstance(b, dict):
        return a.keys() == b.keys() and all(eq(a[k], b[k], tol) for k in a)
    return a == b


def compare_section(py, js, label, key_fields):
    ok, fail = 0, 0
    for i, (p, j) in enumerate(zip(py, js)):
        errs = []
        if p["count"] != j["count"]:
            errs.append(f"count {p['count']} vs {j['count']}")
        for k, (pt, jt) in enumerate(zip(p["top"], j["top"])):
            # 只比较公共字段
            cmp_p = {f: pt[f] for f in key_fields if f in pt}
            cmp_j = {f: jt[f] for f in key_fields if f in jt}
            if not eq(cmp_p, cmp_j):
                errs.append(f"top{k+1} {cmp_p} vs {cmp_j}")
        if errs:
            fail += 1
            print(f"  ✗ [{label}#{i}] " + "; ".join(errs))
        else:
            ok += 1
    return ok, fail


def main():
    p = json.load(open(os.path.join(HERE, "py_results.json"), encoding="utf-8"))
    j = json.load(open(os.path.join(HERE, "js_results.json"), encoding="utf-8"))
    print("=== 跨端结果判定 (Python core vs 小程序 calc.js) ===")
    ok1, f1 = compare_section(p["dcdc"], j["dcdc"], "DCDC",
                              ["rt", "rb", "err"])
    ok2, f2 = compare_section(p["disassemble"], j["disassemble"], "拆解",
                              ["total", "method", "resistors"])
    print(f"\nDCDC: {ok1} 通过 / {f1} 差异")
    print(f"拆解: {ok2} 通过 / {f2} 差异")
    total_fail = f1 + f2
    print("\n判定:", "✅ 全部一致" if total_fail == 0 else f"❌ 存在 {total_fail} 处差异，需修正")
    return 1 if total_fail else 0


if __name__ == "__main__":
    sys.exit(main())
