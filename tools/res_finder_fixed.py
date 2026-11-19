# -*- coding: utf-8 -*-
"""
Python Finders —— 对齐 V4_mobile.html 权威算法的拆解入口
=========================================================
本文件不再自造算法，直接委托 `core.dcdc_core.disassemble_resistor()`：
该函数是 DCDC2_Designer_calculator_V4_mobile.html 中
`disassembleResistorCalc()`（约 896 行）的逐函数 Python 移植，
与 Web / 小程序 / Flutter 四端一致。详见同目录「电阻拆解Finder修复-HANDOFF.md」。

为什么以 V4 为准（而非旧 Python Finders）：
  - 旧代码用 round() 后再比较，round(12.5)==12（银行家舍入），吞掉并联解；
  - 旧代码用【绝对容差 tol】，V4 用【相对精度 precision】，口径不同；
  - 旧代码只有两颗组合的串联/并联，V4 还有单颗、E 系列勾选、并联比值上限 200、
    仅 <=1000 子集参与并联、toFixed(3) 对齐、按误差升序等完整逻辑。

用法：
  python3 tools/res_finder_fixed.py
  或 import find_res / disassemble 后调用。
"""

import os
import sys

# 让本文件既可从项目根目录、也可从 tools/ 目录直接运行
_PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if _PROJECT_ROOT not in sys.path:
    sys.path.insert(0, _PROJECT_ROOT)

from core.dcdc_core import disassemble_resistor  # noqa: E402

# 旧 Python Finders 的 arrayinput（用户自定义库）
ARRAY_INPUT = [5, 6, 15, 22, 25, 41.25, 75]


def find_res(res, precision=0.01, custom=None, use_custom=True,
             e6=False, e12=False, e24=False, e96=False, verbose=True):
    """V4 口径的拆解入口（替代旧脚本 find_res）。

    Args:
        res:        目标阻值 (kΩ)，>0
        precision:  相对精度，0.01=±1%，0=精确匹配（注意：不是旧的绝对 tol）
        custom:     自定义电阻列表；None 时用 ARRAY_INPUT
        use_custom: 是否把 custom/ARRAY_INPUT 纳入候选（对应 V4 的 dis-user 勾选）
        e6/e12/e24/e96: 是否启用对应标准系列（对应 V4 的四个系列勾选）
        verbose:    是否打印
    Returns:
        [{resistors, total, method, error}, ...] 按相对误差升序（V4 口径）
    """
    pool = (list(custom) if custom is not None else list(ARRAY_INPUT)) if use_custom else None
    results = disassemble_resistor(res, precision,
                                   e6=e6, e12=e12, e24=e24, e96=e96, custom=pool)
    if verbose:
        print(f"目标 = {res} kΩ, 相对精度 = {precision:.4%}, "
              f"候选 = {'自定义' if use_custom else '标准系列'}")
        if not results:
            print("  无解")
        else:
            print(f"  找到 {len(results)} 组（按误差升序）：")
            for idx, r in enumerate(results, 1):
                parts = " 与 ".join(str(v) for v in r["resistors"])
                print(f"  {idx:2d}. {r['method']:6s} {parts} = {r['total']:.4f} kΩ, "
                      f"相对误差 {r['error']:.4%}")
    return results


if __name__ == "__main__":
    print("=" * 60)
    print("V4 权威口径：纯自定义库 ARRAY_INPUT =", ARRAY_INPUT)
    print("=" * 60)
    for target in (12.5, 11.1):
        find_res(target, precision=0)
        find_res(target, precision=0.01)
        print("-" * 60)

    print("\n叠加 E24 标准系列（更贴近 V4 页面默认勾选 E24 的场景）：")
    for target in (12.5, 11.1):
        find_res(target, precision=0, e24=True)
        print("-" * 60)
