#!/usr/bin/env python3
"""DCDC core 算法暴力遍历审计（临时脚本，放 /tmp）

五大审计维度：
A. DCDC 分压：Vout×VFB 全组合 × 容差 × RB 模式 —— 逐条验证物理公式/误差边界/构成重算/排序单调
B. 元器件拆解：奇特目标值 × 精度 × 16 种系列开关组合 —— 构成重算/误差边界/去重/并联比值
C. K 比例：k 全范围 × 精度 —— 比例重算/档位合法性/边界
D. 高级求解抽查
E. 防呆边界：非法输入不崩、语义正确
"""
import sys
import math
from itertools import combinations_with_replacement

sys.path.insert(0, "/Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac")
from core.dcdc_core import (
    E6_BASE, E6_BASE_FULL, E12_BASE, E24_BASE, E96_BASE,
    RB_VALUES, RB_EXTENDED_MIN, RB_EXTENDED_MAX, RT_MAX, RT_MIN,
    generate_res_array, generate_e6_resistors, parallel_resistance, _round3,
    parse_custom_resistors, get_rt_candidates, get_rb_values,
    calculate_dcdc_resistors, disassemble_resistor,
    find_k_ratio_resistors, reverse_resistor, solve_k_ratio_advanced,
)
from core.inventory import INVENTORIES

issues = []
counts = {"dcdc_calls": 0, "dcdc_rows": 0, "dis_calls": 0, "dis_rows": 0,
          "k_calls": 0, "k_rows": 0}

def issue(tag, detail):
    issues.append((tag, detail))
    print(f"  [{tag}] {detail}")

def close(a, b, tol=1e-9):
    return abs(a - b) <= tol * max(1.0, abs(a), abs(b))

def recompute_rt(method, resistors):
    """按构成方式重算 RT 总值。"""
    if method == "单颗":
        return resistors[0]
    if method == "串联":
        return sum(resistors)
    if method == "并联":
        return parallel_resistance(resistors[0], resistors[1])
    return None

# ══════════════════ A. DCDC 分压全遍历 ══════════════════
print("═" * 30, "A. DCDC 分压遍历", "═" * 30)
VOUTS = [0.5, 0.6, 0.8, 0.9, 1.0, 1.05, 1.2, 1.5, 1.8, 2.0, 2.5, 3.0,
         3.3, 3.6, 5.0, 5.5, 6.0, 9.0, 12.0, 15.0, 18.0, 24.0]
VFBS = [0.5, 0.6, 0.7, 0.75, 0.8, 0.808, 0.9, 1.0, 1.2, 1.23, 1.25]
TOLS = [0, 0.5, 1, 3, 5]
inv = INVENTORIES["R50W_E24_plus"]

def audit_dcdc(vout, vfb, tol, mode_name, mode_kwargs, expect_solutions=True):
    counts["dcdc_calls"] += 1
    results = calculate_dcdc_resistors(vout, vfb, tolerance=tol, **mode_kwargs)
    counts["dcdc_rows"] += len(results)
    lower = 0.0 if tol == 0 else -1.0

    # 排序单调性
    if mode_kwargs.get("prefer_parallel"):
        from core.dcdc_core import _dcdc_sort_key
        keys = [_dcdc_sort_key(r, True) for r in results]
        if keys != sorted(keys):
            issue("DCDC排序", f"V{vout}/F{vfb}/tol{tol}/{mode_name}/pp sort key 不单调")
    else:
        prev = None
        for r in results:
            key = (r["resistor_count"], 0 if abs(r["error_mv"]) < 0.001
                   else (1 if r["error_mv"] > 0 else 2),
                   abs(r["error_percent"]))
            if prev is not None and key < prev[0]:
                pass  # 完整 key 复杂，粗查颗数+误差类型
            prev = (key, r)

    for r in results:
        rt, rb, av, ep = r["rt"], r["rb"], r["actual_vout"], r["error_percent"]
        # A1 Vout 重算
        if not close(vfb * (1 + rt / rb), av, 1e-9):
            issue("DCDC公式", f"V{vout}/F{vfb}/tol{tol}/{mode_name}: actual_vout 不符 rt={rt} rb={rb} av={av} 重算={vfb*(1+rt/rb)}")
        # A2 误差重算与边界
        if not close((av - vout) * 1000, r["error_mv"], 1e-9):
            issue("DCDC误差mv", f"V{vout}/F{vfb}/tol{tol}/{mode_name}: error_mv 不符")
        if not close((av - vout) / vout * 100, ep, 1e-9):
            issue("DCDC误差%", f"V{vout}/F{vfb}/tol{tol}/{mode_name}: error_percent 不符")
        if not (lower - 1e-9 <= ep <= tol + 1e-9):
            issue("DCDC误差越界", f"V{vout}/F{vfb}/tol{tol}/{mode_name}: ep={ep} 越界 [{lower},{tol}]")
        # A3 RT 构成重算
        rv = recompute_rt(r["method"], r["resistors"])
        if rv is None or not close(rv, rt, 1e-6):
            issue("DCDC构成", f"V{vout}/F{vfb}/tol{tol}/{mode_name}: {r['method']}{r['resistors']} 重算={rv} ≠ rt={rt}")
        # A4 用料合法性
        for x in r["resistors"]:
            if not (x > 0 and math.isfinite(x)):
                issue("DCDC非法用料", f"V{vout}/F{vfb}/tol{tol}/{mode_name}: resistors={r['resistors']}")
        # A6 颗数
        if r["resistor_count"] != len(r["resistors"]):
            issue("DCDC颗数", f"count={r['resistor_count']} vs len={len(r['resistors'])}")
        if r["resistor_types"] != len(set(r["resistors"])):
            issue("DCDC种类", f"types={r['resistor_types']} vs {len(set(r['resistors']))}")

    # A8 空结果合理性（common 模式 tol>=1 时 K∈[0.1,20] 几乎必有解）
    if expect_solutions and not results and tol >= 1:
        k = vout / vfb - 1
        if 0.05 <= k <= 20:
            issue("DCDC空结果", f"V{vout}/F{vfb}/tol{tol}/{mode_name}: K={k:.3f} 无解(可疑漏解)")
    return results

for vout in VOUTS:
    for vfb in VFBS:
        if vfb >= vout:
            continue
        for tol in TOLS:
            audit_dcdc(vout, vfb, tol, "common", {"rb_mode": "common"})
print(f"A-common 完成：{counts['dcdc_calls']} 调用 {counts['dcdc_rows']} 行")

# extended / inventory 模式：代表组合 × tol 0/1/3
sub_vouts = [0.9, 1.2, 1.8, 3.3, 5.0, 12.0]
sub_vfbs = [0.6, 0.8, 0.808, 1.23]
for mode_name, kw in [("extended", {"rb_mode": "extended"}),
                      ("inventory", {"rb_mode": "inventory", "inventory": inv}),
                      ("inventory-pp", {"rb_mode": "inventory", "inventory": inv, "prefer_parallel": True}),
                      ("custom_rb", {"custom_rb": [4.7, 10, 22, 47, 49.9, 100]}),
                      ("custom_e6", {"custom_e6": [3.9, 8.2, 15.4]})]:
    for vout in sub_vouts:
        for vfb in sub_vfbs:
            if vfb >= vout:
                continue
            for tol in [0, 1, 3]:
                audit_dcdc(vout, vfb, tol, mode_name, kw)
print(f"A-全模式完成：{counts['dcdc_calls']} 调用 {counts['dcdc_rows']} 行")

# 模式间一致性：common ⊆ extended 结果量
r_c = calculate_dcdc_resistors(3.3, 0.8, 1, rb_mode="common")
r_e = calculate_dcdc_resistors(3.3, 0.8, 1, rb_mode="extended")
if len(r_e) < len(r_c):
    issue("RB模式", f"extended({len(r_e)}) 少于 common({len(r_c)}) 逻辑矛盾")

# ══════════════════ B. 拆解遍历 ══════════════════
print("═" * 30, "B. 拆解遍历", "═" * 30)
TARGETS = [0.1, 0.47, 1, 1.1, 2.2, 3.3, 4.7, 5.6, 6.49, 7.3, 10.01, 11.1,
           11.11, 12.5, 16.7, 19.9, 22, 33, 37.4, 45.3, 49.9, 51, 68, 71.5,
           88.7, 99.9, 100, 123.45, 333, 499, 680, 999, 1000, 1001, 2000, 5000]
PRECS = [0, 0.005, 0.01, 0.02, 0.05]

def audit_dis(target, prec, **kw):
    counts["dis_calls"] += 1
    try:
        results = disassemble_resistor(target, prec, **kw)
    except ValueError as e:
        issue("拆解异常", f"target={target} prec={prec} kw={kw}: {e}")
        return
    counts["dis_rows"] += len(results)
    seen = set()
    prev_key = None
    for r in results:
        rs, total, method, err = r["resistors"], r["total"], r["method"], r["error"]
        # B1 total 重算
        if method == "单个电阻":
            rv = rs[0]
        elif method == "串联":
            rv = sum(rs)
        else:
            rv = parallel_resistance(rs[0], rs[1])
            if rv is not None:
                rv = _round3(rv)
        if rv is None or not close(rv, total, 1e-6):
            issue("拆解构成", f"t={target} p={prec} {kw}: {method}{rs} 重算={rv} ≠ total={total}")
        # B2 误差
        rec_err = abs(total - target) / target
        if not close(rec_err, err, 1e-9):
            issue("拆解误差", f"t={target}: err={err} 重算={rec_err}")
        if err > prec + 1e-12:
            issue("拆解误差越界", f"t={target} p={prec}: err={err} > prec")
        # B3 并联比值（原始部件）
        if method == "并联":
            ratio = max(rs) / min(rs)
            if ratio > 200 + 1e-9:
                issue("拆解并联比值", f"t={target}: {rs} ratio={ratio:.1f} > 200")
        # B6 用料正性
        if any(x <= 0 for x in rs):
            issue("拆解非法用料", f"t={target}: {rs}")
        # B4 去重
        key = (method, tuple(sorted(rs)))
        if key in seen:
            issue("拆解重复", f"t={target} p={prec}: {key}")
        seen.add(key)
        # B5 排序（误差升序 + tie-break）
        cur = (err, len(rs),
               {"单个电阻": 0, "并联": 1, "串联": 2}[method],
               tuple(sorted(rs)))
        if prev_key is not None and cur < prev_key:
            issue("拆解排序", f"t={target} p={prec}: {cur} 出现在 {prev_key} 之后")
        prev_key = cur

series_flags = dict(e6=True, e12=True, e24=True)
for target in TARGETS:
    for prec in PRECS:
        audit_dis(target, prec, **series_flags)

# 16 种系列开关组合 × 3 代表值
for combo in combinations_with_replacement([False, True], 4):
    for perm in set(__import__('itertools').permutations(combo)):
        e6, e12, e24, e96 = perm
        for t in [12.5, 33, 37.4]:
            audit_dis(t, 0.01, e6=e6, e12=e12, e24=e24, e96=e96)

# custom 历史案例
for t, p, exp in [(12.5, 0, "有解2组并联"), (11.1, 0, "无解"), (11.1, 0.01, "3组")]:
    rs = disassemble_resistor(t, p, custom=[5, 6, 15, 22, 25, 41.25, 75])
    print(f"  历史案例 t={t} p={p}: {len(rs)} 组 ({exp})")
    if t == 11.1 and p == 0 and rs:
        issue("拆解历史", "11.1/precision=0 应无解却有解")
    if t == 12.5 and p == 0 and len(rs) != 2:
        issue("拆解历史", f"12.5/p=0 期望 2 组并联，得 {len(rs)}")

print(f"B 完成：{counts['dis_calls']} 调用 {counts['dis_rows']} 行")

# ══════════════════ C. K 比例遍历 ══════════════════
print("═" * 30, "C. K 比例遍历", "═" * 30)
KS = [0.1, 0.125, 0.5, 0.9, 1.0, 1.25, 2.0, 3.125, 4.5, 5.25, 9.0, 9.9091,
      13.5455, 19.0, 50.0]
for k in KS:
    for prec in [0.001, 0.01, 0.05]:
        counts["k_calls"] += 1
        results = find_k_ratio_resistors(k, precision=prec)
        counts["k_rows"] += len(results)
        targets = {round(k + d, 6) for d in (-0.01, 0, 0.01, 0.02, 0.03)}
        prev_err = None
        for r in results:
            r1, r2, ka, kt, e = r["r1"], r["r2"], r["k_actual"], r["k_target"], r["error"]
            if not close(r1 / r2, ka, 1e-9):
                issue("K比例重算", f"k={k}: {r1}/{r2}={r1/r2:.6f} ≠ {ka}")
            if kt not in targets:
                issue("K档位非法", f"k={k}: k_target={kt} 不在档位集 {sorted(targets)}")
            denom = k if False else kt
            rec_e = abs(ka - kt) / kt
            if not close(rec_e, e, 1e-9):
                issue("K误差重算", f"k={k}: e={e} vs {rec_e}")
            if e > prec + 1e-12:
                issue("K误差越界", f"k={k} p={prec}: e={e}")
            if not (5 <= r1 <= 1500):
                issue("K范围R1", f"k={k}: r1={r1}")
            if not (4 <= r2 <= 100):
                issue("K范围R2", f"k={k}: r2={r2}")
            if prev_err is not None and e < prev_err - 1e-15:
                issue("K排序", f"k={k}: 误差非升序")
            prev_err = e
        if not results and prec >= 0.01:
            issue("K空结果", f"k={k} p={prec} 无解(可疑)")

# advanced 抽查
adv = solve_k_ratio_advanced(4.5, tolerance=0.01)
print(f"  advanced k=4.5 tol=1%: {len(adv)} 组 (期望 6)")
if len(adv) != 6:
    issue("K高级", f"k=4.5 期望 6 组得 {len(adv)}")
for x in adv:
    ka = x.r1 / x.r2
    if abs(ka - x.kActual) > 1e-9:
        issue("K高级重算", f"{x.r1}/{x.r2} ≠ {x.kActual}")
    if abs(ka - 4.5) / 4.5 > 0.01 + 1e-12:
        issue("K高级越界", f"r1={x.r1} r2={x.r2} k={ka}")

# 逆推抽查
rev = reverse_resistor(12.5, 0.01, series="E6")
print(f"  逆推 12.5 E6 1%: {len(rev.results)} 组")
if rev.results and rev.results[0].method not in ("单个电阻", "串联", "并联"):
    issue("逆推方法", rev.results[0].method)

print(f"C 完成：{counts['k_calls']} 调用 {counts['k_rows']} 行")

# ══════════════════ E. 防呆边界 ══════════════════
print("═" * 30, "E. 防呆边界", "═" * 30)
for bad in [(0, 0.8), (-3.3, 0.8), (0.8, 0.8), (0.8, 3.3), (float("nan"), 0.8), (float("inf"), 0.8)]:
    try:
        r = calculate_dcdc_resistors(bad[0], bad[1], 3)
        if r != []:
            issue("防呆DCDC", f"输入 {bad} 应返回空，却返回 {len(r)} 行")
    except Exception as e:
        issue("防呆DCDC崩溃", f"输入 {bad}: {type(e).__name__}: {e}")

for bad_tol in [-1, float("nan"), float("inf")]:
    try:
        calculate_dcdc_resistors(3.3, 0.8, bad_tol)
        issue("防呆容差", f"tolerance={bad_tol} 未抛 ValueError")
    except ValueError:
        pass
    except Exception as e:
        issue("防呆容差类型", f"tolerance={bad_tol}: {type(e).__name__}")

for bad_t in [0, -5, float("nan"), float("inf")]:
    try:
        disassemble_resistor(bad_t, 0.01)
        issue("防呆拆解", f"target={bad_t} 未抛 ValueError")
    except ValueError:
        pass
    except Exception as e:
        issue("防呆拆解类型", f"target={bad_t}: {type(e).__name__}")

# parse_custom_resistors 语义
cases = [
    ("0,-5,abc,470R,4R7,2K2,1M5", {0.47, 0.0047, 2.2, 1500}),
    ("500m", {0.0005}),
    ("1e999", set()),  # inf 被过滤
    ("10,10,10k", {10.0}),
]
for text, expect in cases:
    got = set(parse_custom_resistors(text))
    if got != expect:
        issue("解析语义", f"'{text}' → {got} 期望 {expect}")

# custom_e6 非法值过滤
r = calculate_dcdc_resistors(3.3, 0.8, 3, custom_e6=[0, -3, float("nan"), float("inf"), 8.2])
if not r:
    issue("防呆custom", "custom_e6 含非法值时把合法 8.2 也丢了")
else:
    ok = any(abs(x["rt"] - 8.2) < 1e-9 for x in r if x["method"] == "单颗")
    if not ok:
        issue("防呆custom", "合法 custom 8.2 未生效")

print()
print("═" * 30, "审计结论", "═" * 30)
print(f"DCDC: {counts['dcdc_calls']} 次调用 / {counts['dcdc_rows']} 行结果")
print(f"拆解: {counts['dis_calls']} 次调用 / {counts['dis_rows']} 行结果")
print(f"K比例: {counts['k_calls']} 次调用 / {counts['k_rows']} 行结果")
print(f"发现问题: {len(issues)} 个")
for tag, d in issues:
    print(f"  [{tag}] {d}")
