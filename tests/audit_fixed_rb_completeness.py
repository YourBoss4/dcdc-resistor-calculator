#!/usr/bin/env python3
"""专项审计 F：指定 RB 轮流遍历 × 所有 RT 实现方案完备性对照 + 修复后的 C 段复跑

对照方法（最强审计）：不调用 get_rt_candidates，按文档口径独立重建 RT 网格
（单颗 / 两颗串联 / 两颗并联 ratio<=200，范围 [1,1000]），
对每个 (RB, Vout, VFB, tol) 逐点核对 core 输出：
  F1 结果里所有 RB 必须等于指定 RB（不允许混入其他档位）
  F2 expected(手工网格) vs actual(core) 双向 diff：缺=漏解 / 多=伪解
  F3 排序单调（颗数→误差类型→|误差|）
  F4 手工网格有解而 core 返回空 = 严重漏解
"""
import sys
import math
from itertools import combinations_with_replacement

sys.path.insert(0, "/Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac")
from core.dcdc_core import (
    E6_BASE, RB_VALUES, RT_MIN, RT_MAX, PARALLEL_MAX_RATIO,
    MULTIPLIERS, generate_res_array, parallel_resistance, _round3,
    get_rb_values, calculate_dcdc_resistors, solve_k_ratio_advanced,
)

issues = []

def issue(tag, detail):
    issues.append((tag, detail))
    print(f"  [{tag}] {detail}")

def close(a, b, tol=1e-9):
    return abs(a - b) <= tol * max(1.0, abs(a), abs(b))

# ── 独立重建 RT 网格（不依赖 core 的 get_rt_candidates）──
def build_rt_grid():
    pool = sorted({round(b * m, 2) for b in E6_BASE for m in MULTIPLIERS
                   if 1.0 <= b * m <= RT_MAX})
    grid = []
    for r in pool:
        if RT_MIN <= r <= RT_MAX:
            grid.append((r, "单颗", (r,)))
    for r1, r2 in combinations_with_replacement(pool, 2):
        s = r1 + r2
        if RT_MIN <= s <= RT_MAX:
            grid.append((s, "串联", (r1, r2)))
        p = parallel_resistance(r1, r2)
        if p is not None and RT_MIN <= p <= RT_MAX:
            grid.append((p, "并联", (r1, r2)))
    return grid

GRID = build_rt_grid()
print(f"独立 RT 网格：{len(GRID)} 个候选（单颗+串联+并联）")

# ── F 专项：指定 RB 轮流遍历 ──
TUNER_RB = [4.7, 10.0, 20.0, 22.0, 47.0, 49.9, 100.0]   # 调谐滑块 7 档
ALL_RB = sorted(set(TUNER_RB) | set(get_rb_values("extended")))
VOUTS = [0.9, 1.2, 1.8, 3.3, 5.0, 9.0, 12.0]
VFBS = [0.6, 0.8, 0.808, 1.23]
TOLS = [0, 1, 3]

n_calls = n_rows = 0
for rb in ALL_RB:
    for vout in VOUTS:
        for vfb in VFBS:
            if vfb >= vout:
                continue
            k = vout / vfb - 1
            for tol in TOLS:
                n_calls += 1
                results = calculate_dcdc_resistors(
                    vout, vfb, tolerance=tol, custom_rb=[rb])
                n_rows += len(results)
                lower = 0.0 if tol == 0 else -1.0

                # F1 RB 隔离
                for r in results:
                    if not close(r["rb"], rb, 1e-9):
                        issue("F1-RB混入", f"指定 RB={rb} 却出现 rb={r['rb']} (V{vout}/F{vfb}/tol{tol})")

                # F2 完备性双向对照
                expected = set()
                for rt, method, parts in GRID:
                    av = vfb * (1 + rt / rb)
                    ep = (av - vout) / vout * 100
                    if lower - 1e-9 <= ep <= tol + 1e-9:
                        expected.add((_round3(rt), method, tuple(sorted(parts))))
                actual = {(_round3(r["rt"]), r["method"],
                           tuple(sorted(r["resistors"]))) for r in results}
                missing = expected - actual
                extra = actual - expected
                ctx = f"RB={rb} V{vout}/F{vfb}/tol{tol} K={k:.4f}"
                if missing:
                    issue("F2-漏解", f"{ctx}: 缺 {len(missing)} 个: {sorted(missing)[:3]}")
                if extra:
                    issue("F2-伪解", f"{ctx}: 多 {len(extra)} 个: {sorted(extra)[:3]}")

                # F3 排序单调
                prev = None
                for r in results:
                    et = 0 if abs(r["error_mv"]) < 0.001 else (1 if r["error_mv"] > 0 else 2)
                    key = (r["resistor_count"], et, abs(r["error_percent"]))
                    if prev is not None and key < prev:
                        issue("F3-排序", f"{ctx}: key={key} 出现在 {prev} 之后")
                    prev = key

                # F4 空结果但手工网格有解
                if not results and expected:
                    issue("F4-严重漏解", f"{ctx}: 手工网格有 {len(expected)} 解，core 返回空")

print(f"F 完成：{n_calls} 次调用 / {n_rows} 行结果")

# ── F5 构成方式覆盖统计：指定每档 RB 时单颗/串联/并联是否都会出现 ──
print("── F5 构成方式覆盖 ──")
for rb in TUNER_RB:
    methods_seen = set()
    for vout in [0.9, 1.2, 1.8, 2.5, 3.3, 3.6, 4.2, 5.0, 6.0, 9.0, 12.0, 15.0]:
        for vfb in VFBS:
            if vfb >= vout:
                continue
            for tol in [0.5, 1, 3]:
                for r in calculate_dcdc_resistors(vout, vfb, tol, custom_rb=[rb]):
                    methods_seen.add(r["method"])
    print(f"  RB={rb:>6}: 可实现方式 = {sorted(methods_seen)}")

# ── C 段修复复跑：advanced dict 访问 ──
print("── C-fix advanced 复核 ──")
adv = solve_k_ratio_advanced(4.5, 0.01, max_results=500)
print(f"  advanced(全默认) k=4.5 tol=1% max500: {len(adv)} 组")
bad = 0
for x in adv:
    ka = x["r1"] / x["r2"]
    if abs(ka - x["k_actual"]) > 1e-9:
        issue("K高级重算", f"{x['r1']}/{x['r2']} ≠ {x['k_actual']}")
        bad += 1
    if abs(ka - 4.5) / 4.5 > 0.01 + 1e-12:
        issue("K高级越界", f"r1={x['r1']} r2={x['r2']} k={ka:.5f}")
        bad += 1
print(f"  重算/越界异常: {bad}")

# 与 Flutter 测试口径一致的单颗约束
adv1 = solve_k_ratio_advanced(4.5, 0.01, max_parts=1, max_results=500)
print(f"  advanced(max_parts=1): {len(adv1)} 组（对照 Dart 测试 6 组口径）")
for x in adv1[:8]:
    print(f"    R1={x['r1']} ({x['r1_way']['method']})  R2={x['r2']} ({x['r2_way']['method']})  k={x['k_actual']:.4f}")

print()
print("═" * 30, "F 专项结论", "═" * 30)
print(f"发现问题: {len(issues)} 个")
for tag, d in issues[:40]:
    print(f"  [{tag}] {d}")
if len(issues) > 40:
    print(f"  ...（其余 {len(issues) - 40} 条同类别）")
