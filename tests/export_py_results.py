#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
导出 Python core 在测试矩阵上的结果 (JSON)，供与 JS/Flutter 对拍。
用法: python3 tests/export_py_results.py
"""
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "core"))
import dcdc_core as core

HERE = os.path.dirname(os.path.abspath(__file__))

# 测试矩阵：正常 + 边界。与 golden_runner.js 中的 MATRIX 保持一致。
DCDC_CASES = [
    (3.3, 0.6, 3, None), (3.3, 0.8, 3, None), (5.0, 0.8, 3, None),
    (1.2, 0.6, 3, None), (1.8, 0.6, 3, None), (12.0, 0.6, 3, None),
    (0.9, 0.6, 3, None), (1.0, 1.0 - 1e-9, 3, None),
    (3.3, 0.8, 0, None), (3.3, 0.8, 0.1, None), (3.3, 0.8, 50, None),
    (3.3, 0.8, 3, [33, 47, 68]), (5.0, 0.8, 3, [10, 47, 100, 220]),
    (3.3, 0.8, 3, [-5, 0, 68]),   # 非法自定义应被过滤
]

DIS_CASES = [
    (1, 0.01, {"e6": True}),
    (10, 0.01, {"e6": True}),
    (12.5, 0.05, {"e6": True, "e12": True, "e24": True}),
    (33, 0.01, {"e6": True}),
    (0.5, 0.01, {"e6": True}),          # 边界：并联 1‖1
    (1000, 0.01, {"e6": True, "e24": True}),
    (12.5, 0.01, {"custom": [-1, 0, 12.5, 13]}),  # 非法自定义过滤
    (50, 0.02, {}),                      # 空选回落 E6_FULL
]


def dcdc_payload(vout, vfb, tol, custom):
    r = core.calculate_dcdc_resistors(vout, vfb, tol, custom_e6=custom)
    return {"count": len(r), "top": [
        {"rt": round(x["rt"], 6), "rb": x["rb"],
         "err": round(x["error_percent"], 6)} for x in r[:5]]}


def dis_payload(target, prec, opts):
    kw = {k: opts.get(k, False) for k in ("e6", "e12", "e24", "e96")}
    kw["custom"] = opts.get("custom")
    r = core.disassemble_resistor(target, prec, **kw)
    return {"count": len(r), "top": [
        {"total": round(x["total"], 6), "method": x["method"],
         "resistors": x["resistors"]} for x in r[:5]]}


out = {
    "dcdc": [dcdc_payload(*c) for c in DCDC_CASES],
    "disassemble": [dis_payload(*c) for c in DIS_CASES],
}
with open(os.path.join(HERE, "py_results.json"), "w", encoding="utf-8") as f:
    json.dump(out, f, ensure_ascii=False, indent=2)
print("已导出 py_results.json:", len(out["dcdc"]), "个 DCDC +", len(out["disassemble"]), "个拆解用例")
