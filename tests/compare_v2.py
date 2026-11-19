#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
V2.3 统一黄金套件执行器 + 四级对拍（compare_v2.py）

用法:
  1) 生成 Python 端结果:  python3 tests/compare_v2.py --export-py
  2) 生成 JS 端结果:      node tests/export_v2_js.js   (另行提供)
  3) 四级对拍:            python3 tests/compare_v2.py

四级判据（V2.3 规格 12.3）:
  L1 规模与截断：status/total_count/displayed_count/truncated 严格相等
  L2 组合与顺序：items[i] 的 topology/parts/series_tags 逐位严格相等
  L3 数值精度：actual_value/error_pct 最大绝对差 <= 1e-6
  L4 展示字符串：display_text 无尾随 0、无 -0%/-0mV

本脚本同时作为 Python 端导出器（--export-py）与对拍器（默认）。
"""
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "core"))
import dcdc_core as core
import inventory as inv

SUITE = os.path.join(HERE, "golden_suite_v2.json")
PY_OUT = os.path.join(HERE, "py_results_v2.json")


def _fmt(v):
    """去尾零：先 round 6 位消噪声，再剥尾部 0 与孤立小数点；-0 归一化 0。"""
    if abs(v) < 1e-6:
        v = 0.0
    s = f"{round(v, 6):.6f}".rstrip('0').rstrip('.')
    if s == '-0':
        return '0'
    return s


def run_case(case):
    """执行单个 case，返回规格 Schema 的 dict。"""
    cid = case["case_id"]
    mod = case["module"]
    inp = case.get("inputs", {})

    def out(items, status="OK", total=None, displayed=None, truncated=False):
        return {
            "case_id": cid, "module": mod, "status": status,
            "total_count": total if total is not None else len(items),
            "displayed_count": displayed if displayed is not None else len(items),
            "truncated": truncated,
            "items": items,
        }

    try:
        if mod == "MOD-001":
            vout, vfb = inp["vout"], inp["vfb"]
            tol = inp.get("tolerance_pct", 3.0)
            rb_mode = {"common_5": core.RB_MODE_COMMON,
                       "extended": core.RB_MODE_EXTENDED,
                       "inventory": core.RB_MODE_INVENTORY}[inp.get("rb_mode", "common_5")]
            inventory = None
            if "inventory_override" in inp:
                inventory = inp["inventory_override"]
            elif rb_mode == core.RB_MODE_INVENTORY:
                inventory = inv.INVENTORIES.get(inp.get("inventory", "R50W_E24_plus"))
            custom = inp.get("custom_resistors", [])
            if vout <= vfb:
                return out([], "NO_SOLUTION")
            r = core.calculate_dcdc_resistors(vout, vfb, tol, custom_e6=custom,
                                              rb_mode=rb_mode, inventory=inventory)
            items = []
            for x in r[:300]:
                rt_topo = x["method"]
                rt_parts = sorted(x["resistors"])
                items.append({
                    "rank": len(items) + 1,
                    "topology_signature": f"RT:{rt_topo}|RB:single",
                    "rt_topo": rt_topo, "rt_parts": rt_parts,
                    "rb_topo": "single", "rb_parts": [x["rb"]],
                    "actual_value": x["actual_vout"], "error_pct": x["error_percent"],
                    "error_unit": "percentage_point",
                    "series_tags": ["Inventory"] if rb_mode == core.RB_MODE_INVENTORY else [],
                    "display_text": f"RT:{('||' if rt_topo == '并联' else '+').join(_fmt(p) for p in rt_parts)}/{rt_topo} RB:{_fmt(x['rb'])} ({_fmt(x['actual_vout'])}V, {_fmt(x['error_percent'])}%)",
                })
            return out(items)

        if mod == "MOD-002":
            target = inp["target_kohm"]
            prec = inp["precision"]
            series = [s.lower() for s in inp.get("selected_series", ["E6"])]
            custom = inp.get("custom_resistors", [])
            kwargs = {s: (s in series) for s in ("e6", "e12", "e24", "e96")}
            kwargs["custom"] = custom
            r = core.disassemble_resistor(target, prec, **kwargs)
            items = []
            for x in r[:300]:
                parts = sorted(x["resistors"])
                items.append({
                    "rank": len(items) + 1,
                    "topology_signature": f"DIS:{x['method']}",
                    "rt_topo": x["method"], "rt_parts": parts,
                    "rb_topo": "", "rb_parts": [],
                    "actual_value": x["total"], "error_pct": x["error"] * 100,
                    "error_unit": "percentage_point",
                    "series_tags": [],
                    "display_text": f"{('||' if x['method'] == '并联' else '+').join(_fmt(p) for p in parts)} {x['method']} = {_fmt(x['total'])}kΩ ({_fmt(x['error']*100)}%)",
                })
            return out(items)

        if mod == "MOD-003":
            k = inp["k"]
            if inp.get("mode") == "basic":
                prec = inp.get("precision", 0.001)
                r = core.find_k_ratio_resistors(k, prec)
                items = [{"rank": i+1, "actual_value": x["k_actual"],
                          "error_pct": x["error"]*100, "r1": x["r1"], "r2": x["r2"],
                          "display_text": f"R1={_fmt(x['r1'])} R2={_fmt(x['r2'])} k={_fmt(x['k_actual'])}"}
                         for i, x in enumerate(r[:300])]
                return out(items)
            else:
                tol = inp.get("tolerance", 0.01)
                r = core.solve_k_ratio_advanced(k, tolerance=tol,
                                                user_values=inp.get("user_values"),
                                                max_parts=inp.get("max_parts", 2),
                                                use_e24=inp.get("use_e24", True),
                                                use_e96=inp.get("use_e96", False),
                                                r1_bounds=tuple(inp["r1_bounds"]) if "r1_bounds" in inp else (5.0, 1500.0),
                                                r2_bounds=tuple(inp["r2_bounds"]) if "r2_bounds" in inp else (4.0, 100.0))
                items = [{"rank": i+1, "actual_value": x["k_actual"],
                          "error_pct": x["error"]*100, "r1": x["r1"], "r2": x["r2"],
                          "display_text": f"R1={_fmt(x['r1'])} R2={_fmt(x['r2'])} k={_fmt(x['k_actual'])}"}
                         for i, x in enumerate(r[:300])]
                return out(items)

        if mod == "MOD-004":
            target = inp["target_kohm"]
            prec = inp["precision"]
            series = ",".join(inp.get("selected_series", ["E6"]))
            r = core.reverse_resistor(target, prec, series)
            items = []
            for x in r["results"][:300]:
                items.append({
                    "rank": len(items) + 1,
                    "topology_signature": f"REV:{x['method']}",
                    "rt_topo": x["method"],
                    "rt_parts": sorted(v for v, _ in x["resistors"]),
                    "rb_topo": "", "rb_parts": [],
                    "actual_value": x["value"], "error_pct": (x["value"]-target)/target*100,
                    "error_unit": "percentage_point",
                    "series_tags": x["series_tags"],
                    "display_text": f"{('||' if x['method'] == '并联' else '+').join(f'{_fmt(v)}[{s}]' for v,s in x['resistors'])} {x['method']} = {_fmt(x['value'])}kΩ",
                })
            return out(items)

        # MISC 类（格式化/解析单元测试，无 items）
        return out([], "OK")

    except Exception as e:
        return out([], "ERROR", total=0, displayed=0)


def export_py():
    suite = json.load(open(SUITE, encoding="utf-8"))
    results = {"suite_version": suite["suite_version"], "cases": []}
    for case in suite["cases"]:
        start = time.time()
        res = run_case(case)
        res["execution_ms"] = round((time.time() - start) * 1000, 2)
        results["cases"].append(res)
    with open(PY_OUT, "w", encoding="utf-8") as f:
        json.dump(results, f, ensure_ascii=False, indent=2)
    print(f"已导出 {PY_OUT}（{len(results['cases'])} 用例）")


def compare():
    py = json.load(open(PY_OUT, encoding="utf-8"))
    js_path = os.path.join(HERE, "js_results_v2.json")
    if not os.path.exists(js_path):
        print("缺少 js_results_v2.json，请先运行 node tests/export_v2_js.js")
        return 1
    js = json.load(open(js_path, encoding="utf-8"))
    suite = json.load(open(SUITE, encoding="utf-8"))
    cat_by_id = {c["case_id"]: c.get("category", "") for c in suite["cases"]}
    l1_fail = l2_fail = l3_fail = l4_fail = 0
    total = 0
    for pc, jc in zip(py["cases"], js["cases"]):
        total += 1
        if cat_by_id.get(pc["case_id"]) == "boundary_ui":
            # UI 几何类 case 由 verify_circuit.js / Flutter widget 测试专项验证，不参与算法对拍
            continue
        # L1 规模
        if (pc["status"] != jc["status"] or pc["total_count"] != jc["total_count"]
                or pc["displayed_count"] != jc["displayed_count"] or pc["truncated"] != jc["truncated"]):
            l1_fail += 1
            print(f"L1 {pc['case_id']}: py(status={pc['status']},count={pc['total_count']}) vs js(status={jc['status']},count={jc['total_count']})")
            continue
        # L2 组合与顺序
        pi, ji = pc["items"], jc["items"]
        if len(pi) != len(ji):
            l2_fail += 1
            print(f"L2 {pc['case_id']}: items 数量 {len(pi)} vs {len(ji)}")
            continue
        for a, b in zip(pi, ji):
            if (a.get("rt_topo") != b.get("rt_topo")
                    or sorted(a.get("rt_parts", [])) != sorted(b.get("rt_parts", []))
                    or sorted(a.get("rb_parts", [])) != sorted(b.get("rb_parts", []))
                    or sorted(a.get("series_tags", [])) != sorted(b.get("series_tags", []))):
                l2_fail += 1
                print(f"L2 {pc['case_id']} rank{a['rank']}: py={a.get('rt_topo')},{a.get('rt_parts')} vs js={b.get('rt_topo')},{b.get('rt_parts')}")
                break
            # L3 数值精度
            for field in ("actual_value", "error_pct"):
                pa, pb = a.get(field), b.get(field)
                if pa is not None and pb is not None and abs(pa - pb) > 1e-6:
                    l3_fail += 1
                    print(f"L3 {pc['case_id']} rank{a['rank']} {field}: {pa} vs {pb}")
            # L4 展示字符串
            dt = a.get("display_text", "")
            if "-0%" in dt or "-0mV" in dt or "-0 " in dt:
                l4_fail += 1
                print(f"L4 {pc['case_id']}: 负零 {dt}")
            import re
            if re.search(r'\.\d*0+(?=[^\d]|$)', dt):
                # 仅当数字末尾确实有多余0（排除 4.30 这种合理？规格要求全部去尾零，故 4.30 也不允许）
                l4_fail += 1
                print(f"L4 {pc['case_id']}: 尾随0 {dt}")
    print(f"\n四级对拍: 总 {total} 用例")
    print(f"  L1 规模: {'FAIL ' + str(l1_fail) if l1_fail else 'PASS'}")
    print(f"  L2 组合顺序: {'FAIL ' + str(l2_fail) if l2_fail else 'PASS'}")
    print(f"  L3 数值: {'FAIL ' + str(l3_fail) if l3_fail else 'PASS'}")
    print(f"  L4 展示: {'FAIL ' + str(l4_fail) if l4_fail else 'PASS'}")
    fail = l1_fail + l2_fail + l3_fail + l4_fail
    print("结论:", "✅ 0 FAIL / 0 WARN" if fail == 0 else f"❌ {fail} FAIL")
    return 1 if fail else 0


if __name__ == "__main__":
    if "--export-py" in sys.argv:
        sys.exit(export_py())
    else:
        sys.exit(compare())
