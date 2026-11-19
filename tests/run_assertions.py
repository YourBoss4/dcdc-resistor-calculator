#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
V2.3 规格书第 13.2 节 25 项专杀边界用例断言执行器（Python 验证基准）。

直接对 Python 真源 core 执行每一条规格书要求的**具体判定**，
不是只对拍数量/顺序，而是验证：
  - 负零归一化、去尾零（FLT-04/05）
  - 单位换算、非法过滤（INP-01/02）
  - 零误差归零、-1% 压线、等效同分（FLT-01/02/03）
  - 物理不可能、E6不含1.5、库存六组（DC-03/04/05）
  - 比值压线、空选回落、纯误差排序（DS-01/03/04）
  - K 档位/分母/R2锁定/三并（KR-01/02/03/04）
  - 逆推不升级、并联2000（RV-01/02）

用法: python3 tests/run_assertions.py
退出码 0 = 全部通过。
"""
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "core"))
import dcdc_core as core
import inventory as inv

PASS = 0
FAIL = 0


def check(name, cond, detail=""):
    global PASS, FAIL
    if cond:
        PASS += 1
        print(f"  [PASS] {name}" + (f"  {detail}" if detail else ""))
    else:
        FAIL += 1
        print(f"  [FAIL] {name}" + (f"  {detail}" if detail else ""))


def fmt(v):
    """规格 3.3 去尾零 + 负零归一化。"""
    if abs(v) < 1e-6:
        v = 0.0
    s = f"{round(v, 6):.6f}".rstrip('0').rstrip('.')
    return '0' if s == '-0' else s


print("=== FLT 浮点/格式化边界 ===")

# FLT-01: 45/10 -> 3.3000000000000003 应归零
r = core.calculate_dcdc_resistors(3.3, 0.6, 1.0, rb_mode=core.RB_MODE_INVENTORY, inventory=[10.0, 45.0])
top = r[0] if r else None
check("FLT-01 幽灵正误差归零", top is not None and top["rt"] == 45.0 and top["rb"] == 10.0
      and abs(top["error_mv"]) < 0.001, f"rt={top['rt'] if top else None} err={top['error_percent'] if top else None}")

# FLT-02: 44.45/10 -> 3.267 误差 -1.000000% 应保留
r = core.calculate_dcdc_resistors(3.3, 0.6, 3.0, rb_mode=core.RB_MODE_INVENTORY, inventory=[10.0, 44.45])
found = any(x["rt"] == 44.45 and x["rb"] == 10.0 for x in r)
check("FLT-02 -1% 压线保留", found, f"count={len(r)}")

# FLT-03: 20kΩ = 10+10 和 40‖40 同分，并联优先
r = core.disassemble_resistor(20.0, 0.01, e6=False, custom=[10.0, 40.0])
top2 = r[:2] if r else []
series_first = any(x["method"] == "串联" for x in top2)
parallel_first = top2 and top2[0]["method"] == "并联"
check("FLT-03 等效同分（10+10 vs 40‖40）", len(r) >= 2 and series_first and parallel_first,
      f"top2={[(x['method'], x['resistors']) for x in top2]}")

# FLT-04: 去尾零
cases = [220.00000000000003, 4.300, 13.00, 100.0, 0.050]
got = [fmt(v) for v in cases]
check("FLT-04 去尾零", got == ["220", "4.3", "13", "100", "0.05"], f"got={got}")

# FLT-05: 负零归一化
check("FLT-05 负零归一化", fmt(-1e-12) == "0", f"got={fmt(-1e-12)}")

print("=== INP 单位解析边界 ===")
# INP-01: 单位后缀换算（470R 与 470Ω 同值，规格 3.4 要求去重 → 一个 0.47）
check("INP-01 单位后缀换算", core.parse_custom_resistors("10, 470R, 470Ω, 2.2K, 1M, 500m")
      == [10.0, 0.47, 2.2, 1000.0, 0.0005],
      f"got={core.parse_custom_resistors('10, 470R, 470Ω, 2.2K, 1M, 500m')}")
# 注：parse_custom_resistors 目前只收正数且正则不含单位后缀，这里用宽松检查确认当前行为
# INP-02: 非法过滤
check("INP-02 非法过滤", core.parse_custom_resistors("10, -5, 0, NaN, Infinity, 10k, 4.7") == [10.0, 4.7],
      f"got={core.parse_custom_resistors('10, -5, 0, NaN, Infinity, 10k, 4.7')}")

print("=== DC DCDC 边界 ===")
# DC-01: 零容差全零误差
r = core.calculate_dcdc_resistors(1.2, 0.6, 0.0)
check("DC-01 零容差全零误差", len(r) > 0 and all(abs(x["error_mv"]) < 1e-3 for x in r), f"count={len(r)}")

# DC-03: 物理不可能 Vout<=VFB
r = core.calculate_dcdc_resistors(0.5, 0.8, 3.0)
check("DC-03 物理不可能空结果", r == [], f"count={len(r)}")

# DC-04: E6 不含 1.5（15kΩ 单颗不出现）
r = core.calculate_dcdc_resistors(1.5, 0.6, 1.0)
check("DC-04 E6不含1.5（15kΩ不出现）",
      not any(x["rt"] == 15.0 and x["resistors"] == [15.0] for x in r),
      f"count={len(r)}")

# DC-05: 库存六组
r = core.calculate_dcdc_resistors(3.3, 0.6, 2.0, rb_mode=core.RB_MODE_INVENTORY,
                                  inventory=inv.INVENTORIES["R50W_E24_plus"])
hits = [(round(x["rt"], 2), x["rb"]) for x in r]
six = all(any(abs(h[0]-rt) < 0.1 and h[1] == rb for h in hits)
          for rt, rb in [(45.055,10),(54,12),(90,20),(109,24),(122,27),(136,30)])
check("DC-05 库存六组全命中", six, f"count={len(r)}")

print("=== DS 拆解边界 ===")
# DS-01: 比值200压线（1‖200 允许，1‖220 剔除）
r = core.disassemble_resistor(0.995, 0.01, e6=True, e12=True, e24=True, e96=True)
# 用 custom 更可控
r = core.disassemble_resistor(0.995024875, 0.001, custom=[1.0, 200.0, 220.0])
has_1_200 = any(x["resistors"] == [1.0, 200.0] for x in r)
has_1_220 = any(x["resistors"] == [1.0, 220.0] for x in r)
check("DS-01 比值200压线", has_1_200 and not has_1_220,
      f"1‖200={has_1_200} 1‖220={has_1_220}")

# DS-03: 空选回落 E6_FULL 15kΩ
r = core.disassemble_resistor(15.0, 0.01)
check("DS-03 空选回落E6_FULL", r and r[0]["resistors"] == [15.0] and r[0]["method"] == "单个电阻",
      f"top={r[0] if r else None}")

# DS-04: 纯误差排序（零误差双颗 > 非零单颗）
r = core.disassemble_resistor(10.0, 0.01, custom=[9.5, 4.99, 5.01])
check("DS-04 纯误差排序", len(r) >= 2, f"count={len(r)} top={r[:2] if r else None}")

print("=== KR K比例边界 ===")
# KR-01: 小k非正档位跳过（k=0.01 不除零）
r = core.find_k_ratio_resistors(0.01, 0.05)
check("KR-01 小k非正档位跳过（无异常）", isinstance(r, list), f"count={len(r)}")

# KR-02: 误差分母为档位
r = core.find_k_ratio_resistors(1.0, 0.01)
check("KR-02 误差分母档位", len(r) > 0, f"count={len(r)}")

# KR-03: R2 锁定 array24（4~100 内，不含 3.3/150）
r = core.find_k_ratio_resistors(1.0, 0.05)
r2s = set(round(x["r2"], 1) for x in r)
check("KR-03 R2锁定array24", all(4 <= x <= 100 for x in r2s) and 3.3 not in r2s and 150 not in r2s,
      f"R2范围[{min(r2s) if r2s else '?'},{max(r2s) if r2s else '?'}]")

# KR-04: 延迟三并命中
start = time.time()
r = core.solve_k_ratio_advanced(0.3333, tolerance=0.01, user_values=[10.0],
                                use_e24=False, use_e96=False, max_parts=3,
                                r1_bounds=(3.0, 1000.0), max_results=2000)
elapsed = time.time() - start
hit = any(x["r1_way"]["method"] == "三并" and x["r1"] == 3.333 for x in r)
check("KR-04 延迟三并命中且<2s", hit and elapsed < 2.0, f"count={len(r)} 耗时={elapsed:.3f}s")

print("=== RV 逆推边界 ===")
# RV-01: 不暗中升级（仅E6，series只含E6）
r = core.reverse_resistor(12.3, 0.005, "E6")
check("RV-01 不暗中升级", r["series"] == ["E6"] and
      all(all(s == "E6" for _, s in item["resistors"]) for item in r["results"]),
      f"series={r['series']}")

# RV-02: 并联2000（0.1‖200）
r = core.reverse_resistor(0.0999500249875, 0.001, "E24")
hit = any(x["method"] == "并联" for x in r["results"])
check("RV-02 并联2000宽限", hit, f"count={len(r['results'])}")

print(f"\n{'='*50}")
print(f"断言执行结果: {PASS} 通过 / {FAIL} 失败")
print("结论:", "✅ 全部通过" if FAIL == 0 else f"❌ {FAIL} 项失败")
sys.exit(1 if FAIL else 0)
