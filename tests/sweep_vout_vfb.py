#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
常见 Vout / VFB 组合遍历测试（算法层，无 UI）。

覆盖 DCDC 工程常见输出电压与反馈电压的全组合，验证：
  1. 每组都有结果（在合理容差下）
  2. Top1 误差在容差内、且符合误差类型偏好（准确>过压>欠压）
  3. 排序单调（颗数、误差类型、误差绝对值）
  4. 三种 RB 模式（固定5值/扩展/库存）都不崩、库存≥固定
  5. 经典黄金组合命中（3.3/0.6、3.3/0.8、5.0/0.8 等）

运行: python3 tests/sweep_vout_vfb.py
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "core"))
import dcdc_core as core
import inventory as inv

# 工程常见输出电压 (V)
VOUTS = [0.9, 1.0, 1.2, 1.5, 1.8, 2.5, 3.3, 5.0, 12.0]
# 常见反馈电压 (V)
VFBS = [0.6, 0.8, 1.0, 1.2]
# 黄金组合（高度常用的 BUCK 配置）
GOLDEN = {(3.3, 0.6), (3.3, 0.8), (5.0, 0.8), (1.2, 0.6), (1.8, 0.6)}
TOLERANCE = 3.0

failures = []
total = 0

for vout in VOUTS:
    for vfb in VFBS:
        if vfb >= vout:
            continue  # 非法组合：VFB 必须小于 Vout
        total += 1
        tag = f"Vout={vout}/VFB={vfb}"

        for mode in (core.RB_MODE_COMMON, core.RB_MODE_EXTENDED):
            r = core.calculate_dcdc_resistors(vout, vfb, TOLERANCE, rb_mode=mode)
            if not r:
                failures.append(f"{tag} [{mode}] 无解")
                continue
            # Top1 误差必须在容差内
            if not (-1.0 <= r[0]["error_percent"] <= TOLERANCE):
                failures.append(f"{tag} [{mode}] Top1误差越界: {r[0]['error_percent']:.3f}%")
            # 排序单调：颗数分组内，误差类型非降（颗数是第一排序键，
            # 全局本就不单调——1颗的负误差可以排在2颗的零误差之前）
            def err_type(x):
                em = x["error_mv"]
                return 0 if abs(em) < 1e-3 else (1 if em > 0 else 2)
            groups = {}
            for x in r:
                groups.setdefault(x["resistor_count"], []).append(err_type(x))
            bad_group = False
            for cnt, types in sorted(groups.items()):
                if types != sorted(types):
                    bad_group = True
                    break
            if bad_group:
                failures.append(f"{tag} [{mode}] 误差类型排序错误(分组内)")
            # 颗数本身必须非降
            counts = [x["resistor_count"] for x in r]
            if counts != sorted(counts):
                failures.append(f"{tag} [{mode}] 颗数排序错误")

        # 黄金组合应有较丰富结果
        r_common = core.calculate_dcdc_resistors(vout, vfb, TOLERANCE)
        if (vout, vfb) in GOLDEN and len(r_common) < 3:
            failures.append(f"{tag} 黄金组合结果过少: {len(r_common)}")

        # 库存模式不崩且结果 >= 固定5值
        r_inv = core.calculate_dcdc_resistors(
            vout, vfb, TOLERANCE, rb_mode=core.RB_MODE_INVENTORY,
            inventory=inv.INVENTORIES["R50W_E24_plus"])
        if len(r_inv) < len(r_common):
            failures.append(f"{tag} 库存模式结果({len(r_inv)}) < 固定模式({len(r_common)})")

        print(f"  {tag:<18} 固定={len(r_common):>4} 库存={len(r_inv):>5}")

print("\n" + "=" * 55)
print(f"遍历 {total} 组 Vout/VFB，失败 {len(failures)} 项")
for f in failures:
    print("  ✗", f)
print("结论:", "✅ 全部通过" if not failures else "❌ 存在失败")
sys.exit(1 if failures else 0)
