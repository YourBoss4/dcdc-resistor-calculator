#!/usr/bin/env python3
"""奖牌制黄金解提炼 v2 —— 按用户四条权重准则筛选 🥇黄金 / 🥈白银 / 🥉青铜解。

用户权重准则（优先级从高到低）：
  1. 完美精确：误差 = 0%
  2. 最少元器件：颗数越少越好
  3. 最通用 E6 数值：RT 构成部件全部属于 E6 展开网格（base∈{1,2.2,3.3,4.7,6.8}×{1,10,100,1000}）
  4. 轻微超压 0.5%~1%：IR-drop 裕量兜底（欠压为最差方向，-1% 下界内可用但降级）

评级规则（规则式，可解释；同牌内再按评分函数排序）：
  🥇 金牌 = 误差精确 0%，且在所有 0% 解中颗数最少 + RT 部件全 E6
  🥈 银牌 = 误差精确 0%（但颗数非最少或含非 E6 部件）
           或 0% < |误差| ≤ 0.5% 且颗数=该档最少 + 全 E6
  🥉 铜牌 = 0.5% < |误差| ≤ 1%（含轻微超压裕量解与 -1% 下界内欠压解，超压优先）

同牌内评分（数值权重，100 分制）：
  score = 40×(1 − min(|ep|,1)/1)        # 精确度
        + 30×(min_count/count)          # 颗数
        + 20×e6_ratio                   # E6 通用性
        + 10×common_ratio               # 10/47/100 大宗料占比
        − 15×(1 若 0.5 < ep ≤ 1 否则 0)  # 超压裕量降温（可用但需知晓）
输出：docs/黄金解速查表.md（奖牌版）
"""
import sys
import os
import json

sys.path.insert(0, "/Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac")
from core.dcdc_core import (
    calculate_dcdc_resistors, get_rb_values, generate_res_array, E6_BASE,
)

TUNER_RB = [4.7, 10.0, 20.0, 22.0, 47.0, 49.9, 100.0]
RB_POOL = sorted(set(TUNER_RB) | set(get_rb_values("extended")))
E6_GRID = set(generate_res_array(E6_BASE))
COMMON = {10.0, 47.0, 100.0}

VOUTS = [0.9, 1.0, 1.05, 1.2, 1.5, 1.8, 2.5, 3.0, 3.3, 3.6, 4.0, 5.0, 6.0,
         9.0, 12.0, 15.0, 24.0]
VFBS = [0.5, 0.6, 0.7, 0.75, 0.8, 0.808, 0.9, 1.0, 1.2, 1.23, 1.25]


def fmt(v):
    s = f"{v:.1f}" if v >= 100 else (f"{v:.2f}" if v >= 10 else f"{v:.3f}")
    return s.rstrip("0").rstrip(".")


def parts_str(r):
    return ("‖" if r["method"] == "并联" else "+").join(fmt(x) for x in r["resistors"])


def current(vout, rt, rb):
    uA = vout / (rt + rb) * 1000
    return f"{uA/1000:.2f} mA" if uA >= 1000 else f"{uA:.1f} μA"


def e6_ratio(r):
    return sum(1 for x in r["resistors"] if x in E6_GRID) / len(r["resistors"])


def common_ratio(r):
    return sum(1 for x in r["resistors"] if x in COMMON) / len(r["resistors"])


def score(r, min_count):
    ep = r["error_percent"]
    s = 40 * (1 - min(abs(ep), 1.0))
    s += 30 * (min_count / r["resistor_count"])
    s += 20 * e6_ratio(r)
    s += 10 * common_ratio(r)
    if 0.5 < ep <= 1.0:
        s -= 15  # 超压裕量降温
    return s


def medal_of(r, zero_min_count, scene_min_count):
    """gold: 0% 且 0%解内颗数最少且全E6；
    silver: 0% 非金，或 |ep|≤0.5% 且颗数=全场景最少且全E6；
    bronze: 其余 |ep|≤1%。"""
    ep, c, e6 = r["error_percent"], r["resistor_count"], e6_ratio(r)
    if abs(ep) < 1e-9:
        if c == zero_min_count and e6 == 1.0:
            return "gold"
        return "silver"
    if abs(ep) <= 0.5 and c == scene_min_count and e6 == 1.0:
        return "silver"
    return "bronze"


MEDAL_ORDER = {"gold": 0, "silver": 1, "bronze": 2}
MEDAL_ICON = {"gold": "🥇 金", "silver": "🥈 银", "bronze": "🥉 铜"}

results = []  # (vout, vfb, rows_annotated)
for vout in VOUTS:
    for vfb in VFBS:
        if vfb >= vout:
            continue
        rows = calculate_dcdc_resistors(vout, vfb, tolerance=1.0,
                                        rb_mode="common", custom_rb=RB_POOL)
        if not rows:
            results.append((vout, vfb, []))
            continue
        zero_rows = [r for r in rows if abs(r["error_percent"]) < 1e-9]
        zero_min = min((r["resistor_count"] for r in zero_rows), default=99)
        min_count = min(r["resistor_count"] for r in rows)
        for r in rows:
            r["_e6"] = e6_ratio(r)
            r["_medal"] = medal_of(r, zero_min, min_count)
            r["_score"] = score(r, min_count)
        # 排序：奖牌 → 评分
        rows.sort(key=lambda r: (MEDAL_ORDER[r["_medal"]], -r["_score"]))
        results.append((vout, vfb, rows))

lines = []
lines.append("# DCDC 分压黄金解速查表（奖牌制 v2）\n")
lines.append("> 💡 **交互式表格与 A4 打印版**：")
lines.append("> - 本地双击直接打开：[`docs/黄金解速查表.html`](黄金解速查表.html) 或 [`docs/DCDC设计速查与测试序列-交互表格.html`](DCDC设计速查与测试序列-交互表格.html)")
lines.append("> - **功能特性**：支持按 Vout / VFB / 奖牌 / RB / RT构成 / 误差范围多维度即时筛选、全文模糊查询、表头排序，以及专为 A4 纸优化的无裁切打印 / 导出 PDF。")
lines.append(">")
lines.append("> 生成：`python3 tests/export_golden_solutions.py`（2026-11-20，core 全网格遍历提炼）")
lines.append("> RB 候选 = 调谐滑块 8 档 ∪ extended 全系列；RT = E6 网格（单颗/两颗串/两颗并，比值≤200）。")
lines.append(">")
lines.append("> **评级权重准则（用户钦定，优先级从高到低）**：")
lines.append("> 1. 完美精确（误差=0%）→ 2. 最少元器件 → 3. 最通用 E6 数值 → 4. 轻微超压 0.5%~1% 裕量兜底")
lines.append(">")
lines.append("> | 奖牌 | 判定规则 | 工程含义 |")
lines.append("> |---|---|---|")
lines.append("> | 🥇 金 | 误差=0% 且颗数最少且全 E6 | 免校准直接抄原理图，BOM 最简 |")
lines.append("> | 🥈 银 | 误差=0%（颗数/用料非最优）或 \\|误差\\|≤0.5% 最优构成 | 免校准，用料稍多或略妥协 |")
lines.append("> | 🥉 铜 | 0.5%<\\|误差\\|≤1%（超压裕量优先于欠压） | 需 IR-drop 裕量评估后使用 |")
lines.append(">")
lines.append("> 同牌内评分 = 40×精确度 + 30×颗数 + 20×E6占比 + 10×大宗料占比 − 15×超压降温。\n")

stats = {"gold": 0, "silver": 0, "bronze": 0}
lines.append("## 各场景奖牌解（每场景展示最优 2 组，第二组为备选）\n")
lines.append("| 场景 (Vout@VFB) | K | 奖牌 | RT 构成 | RB | 实际 Vout | 误差 | 回路电流 | 评分 |")
lines.append("|---|---|---|---|---|---|---|---|---|")
for vout, vfb, rows in results:
    if not rows:
        lines.append(f"| {vout}V @ {vfb}V | {vout/vfb-1:.3f} | — | 全网格无解（E6 稀疏），切库存库模式 | — | — | — | — | — |")
        continue
    top_medal = rows[0]["_medal"]
    stats[top_medal] += 1
    for shown, r in enumerate(rows[:2]):
        scene = f"**{vout}V @ {vfb}V**" if shown == 0 else "（备选）"
        lines.append(
            f"| {scene} | {vout/vfb-1:.4g} | {MEDAL_ICON[r['_medal']]} "
            f"| {fmt(r['rt'])}k ({parts_str(r)} {r['method']}) | {fmt(r['rb'])}k "
            f"| {r['actual_vout']:.4f}V | {r['error_percent']:+.3f}% "
            f"| {current(vout, r['rt'], r['rb'])} | {r['_score']:.1f} |")

print("统计（场景首牌）：金", stats["gold"], "银", stats["silver"], "铜", stats["bronze"])

out = "/Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac/docs/黄金解速查表.md"
with open(out, "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")
print(f"已写入 {out}")

# 同时导出机器可读 JSON，供交互式表格与检索工具使用
json_entries = []
for vout, vfb, rows in results:
    k_val = round(vout / vfb - 1, 6)
    for rank, r in enumerate(rows[:2], start=1):
        json_entries.append({
            "scene": f"{vout}V @ {vfb}V",
            "vout": vout,
            "vfb": vfb,
            "k": k_val,
            "rank": rank,
            "is_primary": (rank == 1),
            "medal": r["_medal"],
            "medal_label": MEDAL_ICON[r["_medal"]],
            "rt": r["rt"],
            "rt_fmt": fmt(r["rt"]),
            "rt_parts": r["resistors"],
            "rt_method": r["method"],
            "rt_desc": f"{fmt(r['rt'])}k ({parts_str(r)} {r['method']})",
            "rb": r["rb"],
            "rb_fmt": fmt(r["rb"]),
            "actual_vout": round(r["actual_vout"], 4),
            "error_percent": round(r["error_percent"], 4),
            "current_str": current(vout, r["rt"], r["rb"]),
            "score": round(r["_score"], 1),
        })

json_payload = {
    "spec": "DCDC 分压黄金解速查表（奖牌制 v2）",
    "stats": stats,
    "total_scenes": len(results),
    "total_entries": len(json_entries),
    "vouts": VOUTS,
    "vfbs": VFBS,
    "entries": json_entries,
}
json_out = "/Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac/tests/golden_solutions.json"
with open(json_out, "w", encoding="utf-8") as f:
    json.dump(json_payload, f, ensure_ascii=False, indent=1)
print(f"已写入 {json_out} (共 {len(json_entries)} 条记录)")
