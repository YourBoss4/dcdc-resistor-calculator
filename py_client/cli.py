#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
DCDC 电阻设计器 · 命令行入口
============================

与 py_client/gui.py 共享 core/dcdc_core.py（唯一算法真源）。

用法：
  python3 py_client/cli.py calc 3.3 0.6 [容差%] [--rb common|extended|inventory] [--inv 库存名]
  python3 py_client/cli.py dis  33 1% [--series e6,e12,e24,e96]
  python3 py_client/cli.py k    4.5 [容差] [--user 10,47] [--ban 1] [--advanced]
  python3 py_client/cli.py inventory          # 列出库存库
  python3 py_client/cli.py verify             # 跑用户 6 个验证方案
  python3 py_client/cli.py help
"""

import argparse
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "core"))
import dcdc_core as core
import inventory as inv


def cmd_calc(args):
    inventory_lib = None
    if args.rb == core.RB_MODE_INVENTORY:
        inventory_lib = inv.INVENTORIES.get(args.inv)
        if inventory_lib is None:
            print(f"未知库存名 {args.inv}，可选: {', '.join(inv.INVENTORIES)}", file=sys.stderr)
            return 2
    results = core.calculate_dcdc_resistors(
        args.vout, args.vfb, args.tolerance,
        rb_mode=args.rb, inventory=inventory_lib,
        prefer_parallel=args.parallel)
    print(f"Vout={args.vout}V VFB={args.vfb}V 容差={args.tolerance}% RB模式={args.rb}"
          + (f" 库存={args.inv}" if inventory_lib else ""))
    print(f"共 {len(results)} 条结果，显示前 {min(len(results), args.limit)}：")
    print(f"{'#':>3} {'RT(kΩ)':>9} {'RB(kΩ)':>8} {'实际Vout':>9} {'误差%':>9} {'方式':<4} 用料")
    for i, r in enumerate(results[:args.limit]):
        rs = ("||" if r["method"] == "并联" else "+").join(str(v) for v in r["resistors"])
        print(f"{i+1:>3} {r['rt']:>9.3f} {r['rb']:>8.3f} {r['actual_vout']:>9.4f} "
              f"{r['error_percent']:>+8.3f} {r['method']:<4} {rs}")
    return 0


def cmd_dis(args):
    precision = args.precision / 100
    series_flags = {s: (s in args.series) for s in ("e6", "e12", "e24", "e96")}
    results = core.disassemble_resistor(args.target, precision, **series_flags)
    print(f"目标={args.target}kΩ 精度=±{args.precision}% 系列={','.join(args.series)}")
    print(f"共 {len(results)} 条，显示前 {min(len(results), args.limit)}：")
    for i, r in enumerate(results[:args.limit]):
        print(f"{i+1:>3} {('||' if r['method'] == '并联' else '+').join(str(v) for v in r['resistors']):<18} "
              f"={r['total']:>9.3f}kΩ {r['method']:<6} 误差{r['error']*100:+.4f}%")
    return 0


def cmd_k(args):
    if args.advanced:
        user = core.parse_custom_resistors(args.user) if args.user else None
        banned = core.parse_custom_resistors(args.ban) if args.ban else None
        results = core.solve_k_ratio_advanced(
            args.k, args.tolerance, user_values=user, forbidden=banned,
            use_e24=not args.no_e24, use_e96=args.e96,
            r1_bounds=(5, 1500), r2_bounds=(4, 100),
            max_parts=args.max_parts,
            r1_allow_series=not args.no_r1_series,
            r1_allow_parallel=not args.no_r1_parallel,
            r2_allow_series=not args.no_r2_series,
            r2_allow_parallel=not args.no_r2_parallel)
        print(f"K={args.k} 高级求解（R1/R2可组合）共 {len(results)} 条：")
        for i, x in enumerate(results[:args.limit]):
            r1s = ("||" if "并" in x["r1_way"]["method"] else "+").join(str(v) for v in x["r1_way"]["parts"])
            r2s = ("||" if "并" in x["r2_way"]["method"] else "+").join(str(v) for v in x["r2_way"]["parts"])
            print(f"{i+1:>3} R1={x['r1']:>8.3f}({r1s} {x['r1_way']['method']}) "
                  f"R2={x['r2']:>8.3f}({r2s} {x['r2_way']['method']}) "
                  f"实际k={x['k_actual']:.4f}")
    else:
        results = core.find_k_ratio_resistors(args.k, args.tolerance, strict_k=args.strict)
        print(f"K={args.k} 基础模式共 {len(results)} 条：")
        for i, x in enumerate(results[:args.limit]):
            print(f"{i+1:>3} R1={x['r1']:>8.3f} R2={x['r2']:>8.3f} "
                  f"实际k={x['k_actual']:.4f} 档位={x['k_target']:.3f}")
    return 0


def cmd_rev(args):
    result = core.reverse_resistor(args.target, args.precision / 100, args.series)
    series_display = ",".join(result["series"]) if result["series"] else "无"
    print(f"逆推 {args.target}kΩ ±{args.precision}% 勾选[{args.series}] → 命中 [{series_display}]")
    for i, x in enumerate(result["results"][:args.limit]):
        parts = ("||" if x["method"] == "并联" else "+").join(f"{v}[{s}]" for v, s in x["resistors"])
        print(f"{i+1:>3} {parts:<20} ={x['value']:>9.3f}kΩ {x['method']}")
    if not result["results"]:
        print("当前勾选系列无匹配方案，可尝试勾选更多系列（如 E12 / E24）")
    return 0


def cmd_inventory(args):
    print("库存电阻库（kΩ）：")
    for name, values in inv.INVENTORIES.items():
        print(f"  {name:<16} {len(values)} 个: {values[:8]}{' ...' if len(values)>8 else ''}")
    print("\n精度快捷档位:", ", ".join(f"{n}({v})" for n, v in inv.PRESET_PRECISIONS))
    return 0


def cmd_verify(args):
    """跑用户 6 个验证方案（3.3V/0.6VFB，库存模式）"""
    print("用户验证方案：3.3V / 0.6VFB，库存模式 R50W_E24_plus")
    lib = inv.INVENTORIES["R50W_E24_plus"]
    results = core.calculate_dcdc_resistors(
        3.3, 0.6, 1.0, rb_mode=core.RB_MODE_INVENTORY, inventory=lib)
    hits = {(round(x["rt"], 2), x["rb"]) for x in results}
    all_ok = True
    for name, rt, rb, expected in inv.VERIFY_CASES_3V3_0V6:
        ok = any(abs(h_rt - rt) < 0.1 and h_rb == rb for h_rt, h_rb in hits)
        all_ok &= ok
        actual = 0.6 * (1 + rt / rb)
        print(f"  {'✓' if ok else '✗'} {name:<12} RT={rt:>8.3f} RB={rb:>3} "
              f"→ {actual:.3f}V (标称{expected}V)")
    print("\n结论:", "✅ 6/6 全部命中" if all_ok else "❌ 存在未命中")
    return 0 if all_ok else 1


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="DCDC 电阻设计器 CLI",
        formatter_class=argparse.RawDescriptionHelpFormatter, epilog=__doc__)
    sub = parser.add_subparsers(dest="cmd")

    p = sub.add_parser("calc", help="DCDC 分压计算")
    p.add_argument("vout", type=float); p.add_argument("vfb", type=float)
    p.add_argument("tolerance", type=float, nargs="?", default=3.0)
    p.add_argument("--rb", default=core.RB_MODE_COMMON,
                   choices=[core.RB_MODE_COMMON, core.RB_MODE_EXTENDED, core.RB_MODE_INVENTORY])
    p.add_argument("--inv", default="R50W_E24_plus")
    p.add_argument("--parallel", action="store_true",
                   help="并联方案优先（2024历史需求；默认误差优先）")
    p.add_argument("--limit", type=int, default=20)
    p.set_defaults(func=cmd_calc)

    p = sub.add_parser("dis", help="元器件拆解")
    p.add_argument("target", type=float)
    p.add_argument("precision", type=float, help="精度百分数，如 1 表示 ±1%%")
    p.add_argument("--series", default="e6", help="逗号分隔，如 e6,e12,e24")
    p.add_argument("--limit", type=int, default=20)
    p.set_defaults(func=cmd_dis)

    p = sub.add_parser("k", help="K 比例设计")
    p.add_argument("k", type=float)
    p.add_argument("tolerance", type=float, nargs="?", default=0.001)
    p.add_argument("--strict", action="store_true")
    p.add_argument("--advanced", action="store_true", help="R1/R2 可多颗组合")
    p.add_argument("--user", help="用户数组(逗号分隔,优先)")
    p.add_argument("--ban", help="禁止元件(逗号分隔)")
    p.add_argument("--e96", action="store_true")
    p.add_argument("--no-e24", action="store_true", help="禁用 E24")
    p.add_argument("--max-parts", type=int, default=2, choices=[1, 2, 3],
                   help="元件数量上限：1单颗/2串并联/3含三并 (默认2)")
    p.add_argument("--no-r1-series", action="store_true", help="R1 禁用串联")
    p.add_argument("--no-r1-parallel", action="store_true", help="R1 禁用并联")
    p.add_argument("--no-r2-series", action="store_true", help="R2 禁用串联")
    p.add_argument("--no-r2-parallel", action="store_true", help="R2 禁用并联")
    p.add_argument("--limit", type=int, default=20)
    p.set_defaults(func=cmd_k)

    p = sub.add_parser("inventory", help="列出库存库"); p.set_defaults(func=cmd_inventory)
    p = sub.add_parser("verify", help="跑用户 6 个验证方案"); p.set_defaults(func=cmd_verify)

    args = parser.parse_args(argv)
    if not hasattr(args, "func"):
        parser.print_help()
        return 0
    # dis 的 --series 转列表
    if args.cmd == "dis":
        args.series = [s.strip().lower() for s in args.series.split(",")]
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
