#DCDC电阻计算器集成版 V3.0

"""
================================================================================
集成v02核心计算功能 + GUI关键特性 + 元器件拆解功能
单文件实现所有功能，无需复杂目录结构

功能特点：
1. DCDC分压电阻计算 - 根据Vout和VFB计算RT/RB组合
2. 元器件拆解功能 - 将目标电阻拆解为串联/并联组合
3. 支持多电阻系列 - E6、E12、E24、E96和自定义
4. 命令行界面 - 无需GUI依赖，适合脚本化使用
5. 图形界面(GUI) - 完整的可视化界面
6. 导出功能 - 支持结果导出到TXT文件

使用方法:
  命令行: python dcdc_integrated_v3.py calc 3.3 0.6
  GUI:    python dcdc_integrated_v3.py gui

================================================================================
功能:
  1. DCDC分压电阻计算 - 根据目标Vout和VFB计算合适的RT/RB电阻组合
  2. 元器件拆解功能 - 将目标电阻拆解为可用的串联/并联组合

用法:
  python dcdc_integrated_v3.py [命令] [参数]

命令:
  calc    - DCDC分压计算模式
  dis     - 元器件拆解模式
  gui     - 启动图形界面
  test    - 运行所有预设测试用例
  help    - 显示此帮助信息

DCDC分压计算模式参数:
  python dcdc_integrated_v3.py calc <Vout> <VFB> [自定义E6电阻]

  说明:
    - 使用E6系列基础值 [1.0, 2.2, 3.3, 4.7, 6.8] 生成RT电阻
    - RB使用固定序列 [4.7, 10, 22, 47, 100] kΩ
    - 支持单颗、串联、并联三种RT组合方式

  示例:
    python3 dcdc_integrated_v3.py calc 3.3 0.6
    python3 dcdc_integrated_v3.py calc 5.0 0.8 "10,47,100"

元器件拆解模式参数:
  python dcdc_integrated_v3.py dis <目标电阻值> [精度] [自定义电阻]

  说明:
    - 支持E6、E12、E24、E96多系列组合
    - 可拆解为串联或并联组合

  示例:
    python3 dcdc_integrated_v3.py dis 12.5
    python3 dcdc_integrated_v3.py dis 33.3 0.02
    python3 dcdc_integrated_v3.py dis 15.0 0.01 "10,22,47"

拆解功能系列启用(环境变量):
  ENABLE_E6=1    - 启用E6系列 (默认启用)
  ENABLE_E12=1   - 启用E12系列 (默认禁用)
  ENABLE_E24=1   - 启用E24系列 (默认禁用)
  ENABLE_E96=1   - 启用E96系列 (默认禁用)
  ENABLE_USER=1  - 启用自定义电阻 (默认启用)

  示例:
    ENABLE_E6=1 ENABLE_E12=1 python dcdc_integrated_v3.py dis 12.5 0.01
================================================================================
"""

import itertools
import sys
import os

# 尝试导入tkinter，如果不存在则GUI功能不可用
try:
    import tkinter as tk
    from tkinter import messagebox, END
    from tkinter.ttk import Label, Entry, Button, Checkbutton, LabelFrame, Style, Scrollbar
    TKINTER_AVAILABLE = True
except ImportError:
    TKINTER_AVAILABLE = False

# ========== 配置常量 ==========
# 基础E6值 / Base E6 values - 与v02.py保持一致
E6_BASE = [1.0, 2.2, 3.3, 4.7, 6.8]

# RB固定序列值 (kΩ) / RB fixed sequence values (kΩ) - 与v02.py保持一致
RB_VALUES = [4.7, 10, 22, 47, 100]

# 常用电阻值 (kΩ),优先级较高 / Common resistor values (kΩ) with higher priority
COMMON_RESISTORS = [10, 47, 100]

# ========== GUI扩展系列（用于拆解功能）==========
# 各系列电阻的基础值（10以内）
e6_base_gui = [1.0, 1.5, 2.2, 3.3, 4.7, 6.8]
e12_base = [1.0, 1.2, 1.5, 1.8, 2.2, 2.7, 3.3, 3.9, 4.7, 5.6, 6.8, 8.2]
e24_base = [1.0, 1.1, 1.2, 1.3, 1.5, 1.6, 1.8, 2.0, 2.2, 2.4, 2.7, 3.0, 3.3, 3.6, 3.9, 4.3, 4.7, 5.1, 5.6, 6.2, 6.8, 7.5, 8.2, 9.1]
e96_base = [1.0, 1.02, 1.05, 1.07, 1.1, 1.13, 1.15, 1.18, 1.21, 1.24, 1.27, 1.3, 1.33, 1.37, 1.4, 1.43, 1.47, 1.5, 1.54, 1.58, 1.62,
            1.65, 1.69, 1.74, 1.78, 1.82, 1.87, 1.91, 1.96, 2.0, 2.05, 2.1, 2.15, 2.21, 2.26, 2.32, 2.37, 2.43, 2.49, 2.55, 2.61, 2.67,
            2.74, 2.8, 2.87, 2.94, 3.01, 3.09, 3.16, 3.24, 3.32, 3.4, 3.48, 3.57, 3.65, 3.74, 3.83, 3.92, 4.02, 4.12, 4.22, 4.32, 4.42,
            4.53, 4.64, 4.75, 4.87, 4.99, 5.11, 5.23, 5.36, 5.49, 5.62, 5.76, 5.9, 6.04, 6.19, 6.34, 6.49, 6.65, 6.81, 6.98, 7.15, 7.32,
            7.5, 7.68, 7.87, 8.06, 8.25, 8.45, 8.66, 8.87, 9.09, 9.31, 9.53, 9.76]

# GUI倍率（生成10、100、1000倍的电阻值）
multipliers_gui = [1, 10, 100, 1000]

# ========== 全局系列启用标志 ==========
# DCDC计算模式默认仅使用E6（与v02.py一致）- 通过函数参数控制
# 拆解功能可使用多系列（与GUI一致）- 通过以下全局变量控制
e6_enabled = 1    # 拆解功能默认启用E6
e12_enabled = 0   # 拆解功能默认禁用E12
e24_enabled = 0   # 拆解功能默认禁用E24
e96_enabled = 0   # 拆解功能默认禁用E96
euser_enabled = 1  # 拆解功能默认启用自定义


# ========== v02核心函数 =========
def generate_e6_resistors():
    """
    生成E6系列电阻衍生值,范围1kΩ到1MΩ
    与dcdc_resistor_calculator_v02.py完全一致
    """
    resistors = []
    # 倍率:10^0到10^3,对应1kΩ到1MΩ
    multipliers = [10**i for i in range(4)]  # 0到3,对应1, 10, 100, 1000

    for base in E6_BASE:
        for multiplier in multipliers:
            resistor = base * multiplier
            # 修复浮点数精度问题，四舍五入到合适的小数位
            # 对于整数倍的情况，确保是浮点数格式
            if resistor == int(resistor):
                resistor = float(int(resistor))
            else:
                # 对于非整数，保留一位小数
                resistor = round(resistor, 1)
            # 确保在1kΩ到1MΩ范围内
            if 1 <= resistor <= 1000:
                resistors.append(resistor)

    # 去重并排序
    resistors = sorted(list(set(resistors)))
    return resistors


# ========== GUI扩展函数（用于拆解功能的多系列支持）==========
def generate_res_array(base_values):
    """根据基础值和倍率生成完整的电阻值数组（GUI拆解功能用）"""
    result = []
    for value in base_values:
        for multiplier in multipliers_gui:
            result.append(round(value * multiplier, 2))
    return sorted(list(set(result)))


def series_resistance(r1, r2):
    """计算两个电阻的串联值"""
    return r1 + r2


def parallel_resistance(r1, r2, max_ratio=200):
    """
    计算两个电阻的并联值，并检查倍率限制

    Args:
        r1: 第一个电阻值 (kΩ)
        r2: 第二个电阻值 (kΩ)
        max_ratio: 最大倍率限制，超过则返回None

    Returns:
        float: 并联后的电阻值 (kΩ), 如果倍率超过限制则返回None
    """
    if r1 == 0 or r2 == 0:
        return None

    ratio = max(r1, r2) / min(r1, r2)
    if ratio > max_ratio:
        return None

    return (r1 * r2) / (r1 + r2)


def format_number(num, decimal_places=3):
    """格式化数字，去掉无效的小数点和末尾的0"""
    formatted = f"{num:.{decimal_places}f}"
    if '.' in formatted:
        formatted = formatted.rstrip('0').rstrip('.')
    return formatted


# ========== 电阻系列生成（拆解功能用）==========
def get_enabled_series_arrays():
    """获取启用的电阻系列数组（用于拆解功能）"""
    arrays = []
    if e6_enabled:
        arrays.extend(generate_res_array(e6_base_gui))
    if e12_enabled:
        arrays.extend(generate_res_array(e12_base))
    if e24_enabled:
        arrays.extend(generate_res_array(e24_base))
    if e96_enabled:
        arrays.extend(generate_res_array(e96_base))

    # 确保至少返回E6系列
    if not arrays:
        arrays = generate_res_array(e6_base_gui)

    return sorted(list(set(arrays)))


def calc_res_values(custom_resistors=None):
    """
    根据启用的电阻系列和自定义电阻值计算可用电阻组合

    Args:
        custom_resistors: 自定义电阻值列表或逗号分隔的字符串

    Returns:
        tuple: (自定义电阻列表, 输入电阻列表, 串联电阻列表, 并联电阻列表, 所有电阻组合列表)
    """
    # 初始化变量
    input_array = []
    custom_array = []

    # 处理自定义电阻值
    if euser_enabled and custom_resistors is not None:
        try:
            if isinstance(custom_resistors, str):
                custom_array = [float(res.strip()) for res in custom_resistors.split(",")]
            elif isinstance(custom_resistors, (list, tuple)):
                custom_array = [float(r) for r in custom_resistors]
            input_array.extend(custom_array)
        except (ValueError, TypeError):
            custom_array = []

    # 添加启用的电阻系列
    input_array.extend(get_enabled_series_arrays())

    # 确保输入电阻列表不为空
    if not input_array:
        input_array = generate_res_array(e6_base)

    # 去重并排序
    input_array = sorted(list(set(input_array)))

    # 计算所有可能的串联电阻值组合
    series_array = []
    for i in range(len(input_array)):
        for j in range(i, len(input_array)):
            res_series = series_resistance(input_array[i], input_array[j])
            if 1 <= res_series <= 1000 and res_series not in series_array:
                series_array.append(res_series)
    series_array.sort()

    # 计算所有可能的并联电阻值组合（只考虑1000以下的电阻）
    parallel_array = []
    small_resistors = [res for res in input_array if res <= 1000]
    for i in range(len(small_resistors)):
        for j in range(i, len(small_resistors)):
            res_parallel = parallel_resistance(small_resistors[i], small_resistors[j])
            if res_parallel is not None and res_parallel not in parallel_array:
                parallel_array.append(res_parallel)
    parallel_array.sort()

    # 合并所有电阻组合（串联 + 并联 + 单个电阻）
    all_array = sorted(list(set(series_array + parallel_array + input_array)))

    return custom_array, input_array, series_array, parallel_array, all_array


# ========== DCDC分压电阻计算（与v02.py逻辑一致）==========
def generate_rt_candidates_v02(custom_e6=None):
    """
    生成RT候选值，包括单颗电阻、串联和并联组合
    与dcdc_resistor_calculator_v02.py逻辑完全一致

    Args:
        custom_e6: 自定义E6电阻列表（可选）

    Returns:
        list: RT候选值列表，每个元素为 (rt_value, method, resistors)
    """
    # 使用自定义E6值或默认值
    if custom_e6 is not None:
        e6_resistors = sorted(list(set(custom_e6)))
    else:
        e6_resistors = generate_e6_resistors()

    candidates = []

    # 添加单颗电阻
    for r in e6_resistors:
        if 1 <= r <= 1000:  # 确保在1kΩ到1MΩ范围内
            candidates.append((r, "单颗", [r]))

    # 生成所有可能的电阻对
    for r1, r2 in itertools.combinations_with_replacement(e6_resistors, 2):
        # 计算串联值
        series_val = series_resistance(r1, r2)
        if 1 <= series_val <= 1000:  # 确保在1kΩ到1MΩ范围内
            candidates.append((series_val, "串联", [r1, r2]))

        # 计算并联值
        parallel_val = parallel_resistance(r1, r2)
        if parallel_val is not None and 1 <= parallel_val <= 1000:
            candidates.append((parallel_val, "并联", [r1, r2]))

    # 去重，保留唯一的RT值和组合方式
    unique_candidates = []
    seen = set()
    for candidate in candidates:
        rt_val, method, resistors = candidate
        # 对电阻值排序，确保相同电阻组合的不同顺序被视为同一组合
        sorted_resistors = tuple(sorted(resistors))
        key = (round(rt_val, 3), method, sorted_resistors)
        if key not in seen:
            seen.add(key)
            unique_candidates.append(candidate)

    return unique_candidates


def calculate_ideal_k(vout, vfb):
    """计算理想k值，k = RT/RB"""
    return (vout / vfb) - 1


def calculate_actual_vout(vfb, rt, rb):
    """计算实际输出电压"""
    return vfb * (1 + rt / rb)


def calculate_voltage_error(actual_vout, target_vout):
    """计算电压误差"""
    error = actual_vout - target_vout
    error_mv = error * 1000
    error_percent = (error / target_vout) * 100
    return error_mv, error_percent


def is_error_acceptable(error_percent, min_err=-1, max_err=3):
    """检查误差是否在允许范围内 (默认-1%到3%)"""
    return min_err <= error_percent <= max_err


def count_resistor_types(resistors):
    """计算使用的电阻种类数"""
    return len(set(resistors))


def calculate_common_score(resistors):
    """计算电阻常用程度得分"""
    score = 0
    for r in resistors:
        if r in COMMON_RESISTORS:
            score += 1
    return score


def get_sort_key(result):
    """
    计算结果排序键
    排序规则：Vout零误差 > 正误差 > 负误差
    优先标准：RT使用电阻数量少 > Vout误差最小 > RT使用电阻种类少 > 常用电阻值
    """
    error_mv = result['error_mv']
    error_percent = result['error_percent']
    resistor_types = result['rt_resistor_types']
    common_score = result['rt_common_score']
    resistor_count = len(result['rt_resistors'])

    # 误差类型：0表示零误差，1表示正误差，2表示负误差
    if abs(error_mv) < 1e-6:
        error_type = 0
    elif error_mv > 0:
        error_type = 1
    else:
        error_type = 2

    return (resistor_count, error_type, abs(error_percent), resistor_types, -common_score)


def calculate_dcdc_resistors(vout, vfb, custom_e6=None, custom_rb=None):
    """
    计算DCDC电源的分压电阻RT和RB
    与dcdc_resistor_calculator_v02.py逻辑完全一致

    Args:
        vout: 目标输出电压 (V)
        vfb: 反馈参考电压 (V)
        custom_e6: 自定义E6系列电阻值列表(可选)
        custom_rb: 自定义RB电阻值列表(可选)

    Returns:
        list: 包含RT、RB、实际Vout、误差、电阻组合方式等信息的字典列表
    """
    # 使用自定义RB值或默认值 - 与v02.py一致，固定使用[4.7, 10, 22, 47, 100]
    rb_values = custom_rb if custom_rb else RB_VALUES

    # 生成RT候选值 - 严格使用v02的E6逻辑
    # 注意：DCDC计算只使用E6系列，不使用多系列
    rt_candidates = generate_rt_candidates_v02(custom_e6)

    # 计算理想k值
    ideal_k = calculate_ideal_k(vout, vfb)

    # 存储所有符合要求的结果
    results = []

    # 遍历所有RB值
    for rb in rb_values:
        ideal_rt = ideal_k * rb

        # 遍历所有RT候选值
        for rt, method, resistors in rt_candidates:
            actual_vout = calculate_actual_vout(vfb, rt, rb)
            error_mv, error_percent = calculate_voltage_error(actual_vout, vout)

            # 检查误差是否在允许范围内 (-1%到3%)
            if is_error_acceptable(error_percent):
                resistor_types = count_resistor_types(resistors)
                common_score = calculate_common_score(resistors)

                result = {
                    'rt': rt,
                    'rb': rb,
                    'actual_vout': actual_vout,
                    'error_mv': error_mv,
                    'error_percent': error_percent,
                    'rt_method': method,
                    'rt_resistors': resistors,
                    'rt_resistor_types': resistor_types,
                    'rt_common_score': common_score
                }
                results.append(result)

    # 排序结果
    results.sort(key=get_sort_key)

    return results


# ========== 元器件拆解功能 ==========
def calculate_resistor_combinations(target, precision, custom_resistors=None):
    """
    查找符合要求的电阻组合，用于替代目标电阻值

    Args:
        target: 目标电阻值（kΩ）
        precision: 允许的误差范围（如0.01表示1%）
        custom_resistors: 自定义电阻值，以逗号分隔的字符串或列表

    Returns:
        list: 符合要求的电阻组合列表，每个元素为 (resistors, total_value, method, error)
    """
    results = []

    if target <= 0:
        print("无效的电阻值")
        return results

    # 获取电阻组合数据
    custom_array, input_array, _, _, _ = calc_res_values(custom_resistors)

    # 检查是否已在可用电阻库中
    if e6_enabled and round(target, 2) in [round(x, 2) for x in generate_res_array(e6_base_gui)]:
        print(f"该值 {target}kΩ 已在E6库中，请直接使用。")
        return results
    if e12_enabled and round(target, 2) in [round(x, 2) for x in generate_res_array(e12_base)]:
        print(f"该值 {target}kΩ 已在E12库中，请直接使用。")
        return results
    if e24_enabled and round(target, 2) in [round(x, 2) for x in generate_res_array(e24_base)]:
        print(f"该值 {target}kΩ 已在E24库中，请直接使用。")
        return results
    if e96_enabled and round(target, 2) in [round(x, 2) for x in generate_res_array(e96_base)]:
        print(f"该值 {target}kΩ 已在E96库中，请直接使用。")
        return results
    if euser_enabled and custom_array and any(abs(target - x) < 1e-6 for x in custom_array):
        print(f"该值 {target}kΩ 已在用户自定义库中，请直接使用。")
        return results

    # 计算所有可能的电阻组合
    seen_combinations = set()

    # 检查单个电阻
    for resistor in input_array:
        rounded_resistor = round(resistor, 3)
        if rounded_resistor > 0:
            error = abs(rounded_resistor - target) / target
            if error <= precision:
                comp_key = (rounded_resistor, "单个电阻")
                if comp_key not in seen_combinations:
                    seen_combinations.add(comp_key)
                    results.append(([rounded_resistor], rounded_resistor, "单个电阻", error))

    # 检查串联组合
    for i in range(len(input_array)):
        for j in range(i, len(input_array)):
            r1 = round(input_array[i], 3)
            r2 = round(input_array[j], 3)
            series_val = round(series_resistance(r1, r2), 3)
            if series_val > 0 and target > 0:
                error = abs(series_val - target) / target
                if error <= precision:
                    comp_key = tuple(sorted([r1, r2])) + ("串联",)
                    if comp_key not in seen_combinations:
                        seen_combinations.add(comp_key)
                        results.append(([r1, r2], series_val, "串联", error))

    # 检查并联组合（只考虑1000以下的电阻）
    small_resistors = [res for res in input_array if res <= 1000]
    for i in range(len(small_resistors)):
        for j in range(i, len(small_resistors)):
            r1 = round(small_resistors[i], 3)
            r2 = round(small_resistors[j], 3)
            if r1 != 0 and r2 != 0:
                parallel_val = parallel_resistance(r1, r2)
                if parallel_val is not None and target > 0:
                    parallel_val = round(parallel_val, 3)
                    error = abs(parallel_val - target) / target
                    if error <= precision:
                        comp_key = tuple(sorted([r1, r2])) + ("并联",)
                        if comp_key not in seen_combinations:
                            seen_combinations.add(comp_key)
                            results.append(([r1, r2], parallel_val, "并联", error))

    # 排序结果：误差小的在前
    results.sort(key=lambda x: x[3])

    return results


def disassemble_resistor(target, precision=0.01, custom_resistors=None):
    """
    元器件拆解功能：将目标电阻拆解为串联或并联组合

    Args:
        target: 目标电阻值（kΩ）
        precision: 允许的误差范围（默认0.01 = 1%）
        custom_resistors: 自定义电阻值，以逗号分隔的字符串或列表
    """
    print(f"\n{'='*80}")
    print("元器件拆解计算")
    print(f"{'='*80}")
    print(f"目标电阻值: {target} kΩ")
    print(f"允许误差: ±{precision*100:.1f}%")
    print(f"启用的系列: E6={e6_enabled}, E12={e12_enabled}, E24={e24_enabled}, E96={e96_enabled}, 自定义={euser_enabled}")
    if custom_resistors:
        print(f"自定义电阻: {custom_resistors}")
    print(f"{'-'*80}")

    results = calculate_resistor_combinations(target, precision, custom_resistors)

    if not results:
        print("没有找到符合条件的电阻组合。")
        print(f"{'='*80}\n")
        return

    print(f"共找到 {len(results)} 组替代方案：")
    print(f"{'-'*80}")

    for i, (resistors, total_value, method, error) in enumerate(results, 1):
        # 格式化电阻值
        formatted_resistors = [format_number(r, 1) for r in resistors]
        resistor_str = " 和 ".join(formatted_resistors)

        print(f"方案 {i:2d}: 总阻值 {total_value:8.3f} kΩ，由 {resistor_str:>12} kΩ {method}得到，误差 {error:+.2%}")

    print(f"{'='*80}\n")


# ========== 输出格式化 ==========
def format_results(results, vout, vfb):
    """格式化输出DCDC计算结果"""
    print(f"\n{'='*100}")
    print(f"DCDC分压电阻计算结果 (Vout={vout}V, VFB={vfb}V)")
    print(f"{'='*100}")
    print("排序规则：Vout零误差 > 正误差 > 负误差")
    print("优先标准：RT使用电阻数量少(单颗优先) > Vout误差最小 > RT使用电阻种类少 > 常用电阻值")
    print(f"{'-'*100}")

    # 输出精简版制表格式 - 使用左对齐，固定列宽
    # 列宽定义: 
    header = f"{'序号':<3} {'实际Vout':<6} {'误差mV':<8} {'RT(kΩ)':<8} {'使用电阻':<12} {'组合':<2} {'误差%':<4} {'RB':<6}"
    print(header)
    print(f"{'-'*78}")

    for i, result in enumerate(results, 1):
        rt = result['rt']
        rb = result['rb']
        actual_vout = result['actual_vout']
        error_mv = result['error_mv']
        error_percent = result['error_percent']
        method = result['rt_method']
        resistors = result['rt_resistors']

        formatted_resistors = ", ".join([format_number(r, 1) for r in resistors])
        formatted_rt = format_number(rt, 3)
        formatted_vout = format_number(actual_vout, 3)
        formatted_rb = format_number(rb, 1)

        # 限制使用电阻列长度
        if len(formatted_resistors) > 16:
            formatted_resistors = formatted_resistors[:13] + "..."

        # 使用左对齐，手动控制每个字段的宽度
        row = f" {i:<4} {formatted_vout:<6} {error_mv:>+6.1f}  {formatted_rt:<8} {formatted_resistors:<12} {method:<4} {error_percent:>+4.2f}  {formatted_rb:<6}"
        print(row)

    print(f"{'-'*100}")
    print(f"共找到 {len(results)} 组符合要求的结果")
    print()

    # 输出详细格式
    print(f"{'='*100}")
    for i, result in enumerate(results, 1):
        rt = result['rt']
        rb = result['rb']
        actual_vout = result['actual_vout']
        error_percent = result['error_percent']
        method = result['rt_method']
        resistors = result['rt_resistors']

        formatted_vout = format_number(actual_vout, 3)
        formatted_rt = format_number(rt, 3)
        formatted_rb = format_number(rb, 1)
        formatted_resistors = " 和 ".join([format_number(r, 1) for r in resistors])

        print(f"第[{i:>2}]组: 输出{formatted_vout:>6}V, 精度{abs(error_percent):>5.1f}%, RT={formatted_rt:>8}kΩ, RT由{formatted_resistors:>12}kΩ{method}得到, RB={formatted_rb:>6}kΩ")

    print(f"{'='*100}\n")


# ========== 导出功能 ==========
def export_results_to_txt(results, vout, vfb):
    """导出结果到txt文件 - 优化对齐格式"""
    filename = f"dcdc_results_vout{vout}_vfb{vfb}.txt"

    # 计算每列的最大宽度
    max_rt_width = 8
    max_rb_width = 8
    max_vout_width = 8
    max_resistor_width = 10

    for result in results:
        rt_str = format_number(result['rt'], 3)
        rb_str = format_number(result['rb'], 1)
        vout_str = format_number(result['actual_vout'], 3)
        resistor_str = ", ".join([format_number(r, 1) for r in result['rt_resistors']])

        max_rt_width = max(max_rt_width, len(rt_str))
        max_rb_width = max(max_rb_width, len(rb_str))
        max_vout_width = max(max_vout_width, len(vout_str))
        max_resistor_width = max(max_resistor_width, min(len(resistor_str), 20))

    with open(filename, 'w', encoding='utf-8') as f:
        f.write(f"=== DCDC分压电阻计算结果 (Vout={vout}V, VFB={vfb}V) ===\n")
        f.write("=" * 100 + "\n")
        f.write("排序规则：Vout零误差 > 正误差 > 负误差\n")
        f.write("优先标准：RT使用电阻数量少(单颗优先) > Vout误差最小 > RT使用电阻种类少 > 常用电阻值\n")
        f.write("-" * 100 + "\n")

        # 表头
        header = f"{'序号':>3} │ {'实际Vout':>{max_vout_width}} │ {'误差(mV)':>6} │ {'RT(kΩ)':>{max_rt_width}} │ {'使用电阻':>{max_resistor_width}} │ {'组合':>3} │ {'误差(%)':>6} │ {'RB(kΩ)':>{max_rb_width}} │"
        f.write(header + "\n")
        f.write("-" * 100 + "\n")

        for i, result in enumerate(results, 1):
            rt = result['rt']
            rb = result['rb']
            actual_vout = result['actual_vout']
            error_mv = result['error_mv']
            error_percent = result['error_percent']
            method = result['rt_method']
            resistors = result['rt_resistors']

            formatted_resistors = ", ".join([format_number(r, 1) for r in resistors])
            if len(formatted_resistors) > max_resistor_width:
                formatted_resistors = formatted_resistors[:max_resistor_width-3] + "..."

            formatted_rt = format_number(rt, 3)
            formatted_vout = format_number(actual_vout, 3)
            formatted_rb = format_number(rb, 1)

            row = f" {i:>2} │ {formatted_vout:>{max_vout_width}} │ {error_mv:>+4.1f} │ {formatted_rt:>{max_rt_width}} │ {formatted_resistors:>{max_resistor_width}} │ {method:>4} │ {error_percent:>+6.2f} │ {formatted_rb:>{max_rb_width}} │"
            f.write(row + "\n")

        f.write("-" * 100 + "\n")
        f.write(f"共找到 {len(results)} 组符合要求的结果\n\n")

        f.write("=" * 100 + "\n")
        f.write("详细结果:\n")
        f.write("-" * 100 + "\n")

        for i, result in enumerate(results, 1):
            rt = result['rt']
            rb = result['rb']
            actual_vout = result['actual_vout']
            error_percent = result['error_percent']
            method = result['rt_method']
            resistors = result['rt_resistors']

            formatted_vout = format_number(actual_vout, 3)
            formatted_rt = format_number(rt, 3)
            formatted_rb = format_number(rb, 1)
            formatted_resistors = " 和 ".join([format_number(r, 1) for r in resistors])

            f.write(f"第[{i:>2}]组: 输出{formatted_vout:>6}V, 精度{abs(error_percent):>5.1f}%, RT={formatted_rt:>6}kΩ, RT由{formatted_resistors:>8}kΩ{method} 得到, RB={formatted_rb:>4}kΩ\n")

        f.write("=" * 100 + "\n")

    print(f"结果已导出到文件: {filename}\n")


# ========== 示例和测试功能 ==========
def example_usage():
    """示例调用 - 测试所有预设的Vout/VFB组合"""
    # 定义Vout和VFB的取值范围
    vout_values = [5.0, 3.3, 1.8, 1.2, 1.0, 0.9]
    vfb_values = [0.6, 0.8, 1.0, 1.2]

    # 生成所有可能的Vout和VFB组合
    test_cases = [(vout, vfb) for vout in vout_values for vfb in vfb_values]

    print("\n" + "="*80)
    print("DCDC电源分压电阻计算器 - 批量测试模式")
    print("="*80)
    print(f"测试用例: {len(test_cases)} 组")
    print(f"启用的电阻系列: E6={e6_enabled}, E12={e12_enabled}, E24={e24_enabled}, E96={e96_enabled}")
    print("="*80)

    # 遍历所有测试用例
    for vout, vfb in test_cases:
        print(f"\n测试: Vout={vout}V, VFB={vfb}V")
        results = calculate_dcdc_resistors(vout, vfb)
        if results:
            format_results(results, vout, vfb)
            export_results_to_txt(results, vout, vfb)
        else:
            print("未找到符合要求的结果。\n")


def example_disassemble():
    """元器件拆解功能示例"""
    print("\n" + "="*80)
    print("元器件拆解功能示例")
    print("="*80)

    # 示例1: 拆解一个非标准电阻值
    disassemble_resistor(12.5, precision=0.02)

    # 示例2: 拆解另一个值
    disassemble_resistor(33.3, precision=0.01)


# ========== 主函数 ==========
def print_usage():
    """打印使用说明"""
    usage = """
================================================================================
DCDC电阻计算器集成版 V3.0
================================================================================
功能:
  1. DCDC分压电阻计算 - 根据目标Vout和VFB计算合适的RT/RB电阻组合
  2. 元器件拆解功能 - 将目标电阻拆解为可用的串联/并联组合

用法:
  python dcdc_integrated_v3.py [命令] [参数]

命令:
  calc    - DCDC分压计算模式
  dis     - 元器件拆解模式
  gui     - 启动图形界面
  test    - 运行所有预设测试用例
  help    - 显示此帮助信息

DCDC分压计算模式参数:
  python dcdc_integrated_v3.py calc <Vout> <VFB> [自定义E6电阻]

  说明:
    - 使用E6系列基础值 [1.0, 2.2, 3.3, 4.7, 6.8] 生成RT电阻
    - RB使用固定序列 [4.7, 10, 22, 47, 100] kΩ
    - 支持单颗、串联、并联三种RT组合方式

  示例:
    python dcdc_integrated_v3.py calc 3.3 0.6
    python dcdc_integrated_v3.py calc 5.0 0.8 "10,47,100"

元器件拆解模式参数:
  python dcdc_integrated_v3.py dis <目标电阻值> [精度] [自定义电阻]

  说明:
    - 支持E6、E12、E24、E96多系列组合
    - 可拆解为串联或并联组合

  示例:
    python dcdc_integrated_v3.py dis 12.5
    python dcdc_integrated_v3.py dis 33.3 0.02
    python dcdc_integrated_v3.py dis 15.0 0.01 "10,22,47"

拆解功能系列启用(环境变量):
  ENABLE_E6=1    - 启用E6系列 (默认启用)
  ENABLE_E12=1   - 启用E12系列 (默认禁用)
  ENABLE_E24=1   - 启用E24系列 (默认禁用)
  ENABLE_E96=1   - 启用E96系列 (默认禁用)
  ENABLE_USER=1  - 启用自定义电阻 (默认启用)

  示例:
    ENABLE_E6=1 ENABLE_E12=1 python dcdc_integrated_v3.py dis 12.5 0.01
================================================================================
"""
    print(usage)


def parse_series_from_env():
    """从环境变量解析系列启用设置"""
    import os
    global e6_enabled, e12_enabled, e24_enabled, e96_enabled, euser_enabled

    e6_enabled = int(os.environ.get('ENABLE_E6', '1'))
    e12_enabled = int(os.environ.get('ENABLE_E12', '1'))
    e24_enabled = int(os.environ.get('ENABLE_E24', '0'))
    e96_enabled = int(os.environ.get('ENABLE_E96', '0'))
    euser_enabled = int(os.environ.get('ENABLE_USER', '1'))


def main():
    """主函数 - 命令行入口"""
    # 从环境变量解析系列启用设置
    parse_series_from_env()

    # 解析命令行参数
    args = sys.argv[1:]

    if not args or args[0] in ['help', '-h', '--help', '/?']:
        print_usage()
        return

    command = args[0].lower()

    if command == 'test':
        # 运行所有预设测试
        example_usage()
        return

    elif command == 'gui':
        # 启动图形界面
        if not TKINTER_AVAILABLE:
            print("错误: 无法启动GUI，tkinter模块不可用")
            print("请确保Python安装了tkinter支持")
            return
        run_gui()
        return

    elif command == 'dis' or command == 'disassemble':
        # 元器件拆解模式
        if len(args) < 2:
            print("错误: 请提供目标电阻值")
            print("用法: python dcdc_integrated_v3.py dis <目标电阻值> [精度] [自定义电阻]")
            return

        try:
            target = float(args[1])
            precision = float(args[2]) if len(args) > 2 else 0.01
            custom_resistors = args[3] if len(args) > 3 else None

            disassemble_resistor(target, precision, custom_resistors)
        except ValueError as e:
            print(f"错误: 无效的参数 - {e}")
        return

    elif command == 'calc' or command == 'calculate':
        # DCDC分压计算模式
        if len(args) < 3:
            print("错误: 请提供Vout和VFB参数")
            print("用法: python dcdc_integrated_v3.py calc <Vout> <VFB> [自定义电阻]")
            return

        try:
            vout = float(args[1])
            vfb = float(args[2])
            custom_resistors = args[3] if len(args) > 3 else None

            if vout <= 0 or vfb <= 0:
                print("错误: Vout和VFB必须大于0")
                return

            print(f"\n{'='*80}")
            print(f"DCDC分压电阻计算")
            print(f"{'='*80}")
            print(f"输入参数: Vout={vout}V, VFB={vfb}V")
            # DCDC计算模式使用固定RB和E6系列（与v02.py一致）
            print(f"RB序列: {RB_VALUES} kΩ (固定)")
            print(f"RT系列: E6基础值 {E6_BASE}")
            if custom_resistors:
                print(f"自定义E6电阻: {custom_resistors}")
            print(f"{'='*80}")

            # 解析自定义电阻 - 如果是逗号分隔的字符串，转换为列表
            custom_e6_list = None
            if custom_resistors:
                try:
                    custom_e6_list = [float(r.strip()) for r in custom_resistors.split(",")]
                except ValueError:
                    print(f"警告: 无法解析自定义电阻 '{custom_resistors}'，将使用默认E6系列")
                    custom_e6_list = None

            results = calculate_dcdc_resistors(vout, vfb, custom_e6_list)

            if results:
                format_results(results, vout, vfb)
                export_results_to_txt(results, vout, vfb)
            else:
                print("未找到符合要求的结果。请尝试调整参数或启用更多电阻系列。")

        except ValueError as e:
            print(f"错误: 无效的参数 - {e}")
        return

    else:
        print(f"错误: 未知的命令 '{command}'")
        print_usage()
        return


# ========== GUI功能（参考DCDC2_Designer_RTresistor_calc_GUI.py）==========
class DCDCDesignerGUI:
    """DCDC设计工具GUI类 - 参考原版GUI实现"""

    def __init__(self, root):
        self.root = root
        self.root.title("DCDC设计&元件替代计算工具_V3.0")

        # 设置窗口大小和居中
        width = 800
        height = 600
        screenwidth = self.root.winfo_screenwidth()
        screenheight = self.root.winfo_screenheight()
        geometry = '%dx%d+%d+%d' % (width, height, (screenwidth - width) / 2, (screenheight - height) / 2)
        self.root.geometry(geometry)
        self.root.resizable(width=False, height=False)

        # 绑定事件
        self._bind_events()

    def _bind_events(self):
        """绑定控件事件"""
        # 快速输入按钮事件
        if hasattr(self, 'tk_button_快速输入VOUT_1_2'):
            self.tk_button_快速输入VOUT_1_2.config(command=lambda: self.set_vout("1.2"))
            self.tk_button_快速输入VOUT_1_8.config(command=lambda: self.set_vout("1.8"))
            self.tk_button_快速输入VOUT_3_3.config(command=lambda: self.set_vout("3.3"))
            self.tk_button_快速输入VOUT_5_0.config(command=lambda: self.set_vout("5.0"))

        if hasattr(self, 'tk_button_快速输入VFB_0_6'):
            self.tk_button_快速输入VFB_0_6.config(command=lambda: self.set_vfb("0.6"))
            self.tk_button_快速输入VFB_0_8.config(command=lambda: self.set_vfb("0.8"))
            self.tk_button_快速输入VFB_1_0.config(command=lambda: self.set_vfb("1.0"))

        if hasattr(self, 'tk_button_误差输入0_1'):
            self.tk_button_误差输入0_1.config(command=lambda: self.set_tolerance("0.001"))
            self.tk_button_误差输入1.config(command=lambda: self.set_tolerance("0.01"))
            self.tk_button_误差输入2.config(command=lambda: self.set_tolerance("0.02"))

        if hasattr(self, 'tk_button_开始计算'):
            self.tk_button_开始计算.config(command=self.start_calculation)

        if hasattr(self, 'tk_button_程序说明'):
            self.tk_button_程序说明.config(command=self.show_about_info)

        if hasattr(self, 'tk_button_拆解计算精度1'):
            self.tk_button_拆解计算精度1.config(command=lambda: self.set_disassemble_tolerance("0.01"))
            self.tk_button_拆解计算精度2.config(command=lambda: self.set_disassemble_tolerance("0.02"))
            self.tk_button_拆解计算精度5.config(command=lambda: self.set_disassemble_tolerance("0.05"))
            self.tk_button_开始拆解计算.config(command=self.start_disassemble_calculation)

    def set_vout(self, value):
        """设置VOUT输入值"""
        self.tk_input_VOUT电压输入设置.delete(0, END)
        self.tk_input_VOUT电压输入设置.insert(0, value)

    def set_vfb(self, value):
        """设置VFB输入值"""
        self.tk_input_VFB电压输入.delete(0, END)
        self.tk_input_VFB电压输入.insert(0, value)

    def set_tolerance(self, value):
        """设置误差精度值"""
        self.tk_input_精度误差输入.delete(0, END)
        self.tk_input_精度误差输入.insert(0, value)

    def set_disassemble_tolerance(self, value):
        """设置拆解精度值"""
        if hasattr(self, 'tk_input_待拆解元件精度输入'):
            self.tk_input_待拆解元件精度输入.delete(0, END)
            self.tk_input_待拆解元件精度输入.insert(0, value)

    def get_custom_resistors(self):
        """获取自定义电阻值"""
        return self.tk_input_自定义元件值输入框.get().strip()

    def get_series_selection(self):
        """获取系列选择状态"""
        e6 = self.tk_check_button_是否启用E6.var.get()
        e12 = self.tk_check_button_是否启用E12.var.get()
        e24 = self.tk_check_button_是否启用E24.var.get()
        e96 = self.tk_check_button_是否启用E96.var.get()
        euser = self.tk_check_button_是否启用自定义.var.get()
        return e6, e12, e24, e96, euser

    def add_output(self, text):
        """向终端输出内容"""
        print(text)

    def start_calculation(self):
        """开始DCDC计算"""
        try:
            vout = float(self.tk_input_VOUT电压输入设置.get())
            if vout <= 0:
                messagebox.showerror("错误", "输出电压必须大于0")
                return

            vfb = float(self.tk_input_VFB电压输入.get())
            if vfb <= 0:
                messagebox.showerror("错误", "反馈电压必须大于0")
                return

            tolerance = float(self.tk_input_精度误差输入.get())
            if tolerance < 0:
                messagebox.showerror("错误", "电压精度不能为负数")
                return

            # 获取系列选择状态
            e6_val, e12_val, e24_val, e96_val, euser_val = self.get_series_selection()

            # 更新全局变量
            global e6_enabled, e12_enabled, e24_enabled, e96_enabled, euser_enabled
            e6_enabled = e6_val
            e12_enabled = e12_val
            e24_enabled = e24_val
            e96_enabled = e96_val
            euser_enabled = euser_val

            custom_resistors = self.get_custom_resistors()

            self.add_output(f"\n{'='*80}")
            self.add_output(f"DCDC计算开始 - Vout={vout}V, VFB={vfb}V")
            self.add_output(f"启用的系列: E6={e6_val}, E12={e12_val}, E24={e24_val}, E96={e96_val}, 自定义={euser_val}")
            if custom_resistors:
                self.add_output(f"自定义电阻: {custom_resistors}")
            self.add_output(f"{'='*80}")

            # 执行计算
            results = calculate_dcdc_resistors(vout, vfb)

            if results:
                format_results(results, vout, vfb)
                export_results_to_txt(results, vout, vfb)
                messagebox.showinfo("成功", f"计算完成！\n共找到 {len(results)} 组结果\n结果已导出到文件")
            else:
                messagebox.showwarning("提示", "未找到符合要求的结果")

        except ValueError as e:
            messagebox.showerror("错误", f"请输入有效的数字: {e}")

    def start_disassemble_calculation(self):
        """开始元器件拆解计算"""
        try:
            target_str = self.tk_input_待拆解元件值输入.get().strip()
            if not target_str:
                messagebox.showerror("错误", "请输入电阻值")
                return

            target = float(target_str)
            if target <= 0:
                messagebox.showerror("错误", "电阻值必须大于0")
                return

            precision_str = self.tk_input_待拆解元件精度输入.get().strip()
            if not precision_str:
                precision = 0.01
            else:
                precision = float(precision_str)

            if precision < 0:
                messagebox.showerror("错误", "精度不能为负数")
                return

            # 获取系列选择状态
            e6, e12, e24, e96, euser = self.get_series_selection()

            # 更新全局变量
            global e6_enabled, e12_enabled, e24_enabled, e96_enabled, euser_enabled
            e6_enabled = e6
            e12_enabled = e12
            e24_enabled = e24
            e96_enabled = e96
            euser_enabled = euser

            custom_resistors = self.get_custom_resistors()

            # 重定向输出到字符串
            import io
            old_stdout = sys.stdout
            sys.stdout = buffer = io.StringIO()

            disassemble_resistor(target, precision, custom_resistors)

            sys.stdout = old_stdout
            output = buffer.getvalue()

            # 显示结果
            self.add_output(output)

            # 提取找到的替代方案数量
            if "共找到" in output:
                import re
                match = re.search(r'共找到 (\d+) 组替代方案', output)
                if match:
                    count = int(match.group(1))
                    messagebox.showinfo("成功", f"已找到 {count} 组替代方案")

        except ValueError as e:
            messagebox.showerror("错误", f"请输入有效的数字: {e}")

    def show_about_info(self):
        """显示程序相关信息"""
        about_info = """DCDC电压输出设计+元件替代降本工具
版本: 3.0
作者: 集成版

DCDC分压电路计算功能：
- 根据输出电压和反馈电压计算所需的电阻组合
- 自带E6、E12、E24、E96电阻系列
- 支持自定义电阻值
- RB电阻优选固定值序列
- 动态误差调整
- 替代元器件反推功能

使用说明：
1. 设置输出电压和反馈电压
2. 选择要使用的电阻系列
3. 设置允许的误差范围
4. 点击开始计算获取结果

元器件拆解功能：
1. 在元件拆解功能区输入目标电阻值
2. 设置允许的误差范围
3. 点击计算替代方案获取结果
"""
        messagebox.showinfo("关于", about_info)


class WinGUI(tk.Tk):
    """窗口布局类 - 参考原版WinGUI"""

    def __init__(self):
        super().__init__()
        self.__win()
        self.tk_label_frame_元器件设置区 = self.__tk_label_frame_元器件设置区(self)
        self.tk_input_自定义元件值输入框 = self.__tk_input_自定义元件值输入框(self.tk_label_frame_元器件设置区)
        self.tk_label_启用哪些库 = self.__tk_label_启用哪些库(self.tk_label_frame_元器件设置区)
        self.tk_check_button_是否启用E6 = self.__tk_check_button_是否启用E6(self.tk_label_frame_元器件设置区)
        self.tk_check_button_是否启用E12 = self.__tk_check_button_是否启用E12(self.tk_label_frame_元器件设置区)
        self.tk_check_button_是否启用E24 = self.__tk_check_button_是否启用E24(self.tk_label_frame_元器件设置区)
        self.tk_check_button_是否启用E96 = self.__tk_check_button_是否启用E96(self.tk_label_frame_元器件设置区)
        self.tk_check_button_是否启用自定义 = self.__tk_check_button_是否启用自定义(self.tk_label_frame_元器件设置区)

        self.tk_label_frame_计算参数设置区 = self.__tk_label_frame_计算参数设置区(self)
        self.tk_label_输出电压 = self.__tk_label_输出电压(self.tk_label_frame_计算参数设置区)
        self.tk_input_VOUT电压输入设置 = self.__tk_input_VOUT电压输入设置(self.tk_label_frame_计算参数设置区)
        self.tk_button_快速输入VOUT_1_2 = self.__tk_button_快速输入VOUT_1_2(self.tk_label_frame_计算参数设置区)
        self.tk_button_快速输入VOUT_1_8 = self.__tk_button_快速输入VOUT_1_8(self.tk_label_frame_计算参数设置区)
        self.tk_button_快速输入VOUT_3_3 = self.__tk_button_快速输入VOUT_3_3(self.tk_label_frame_计算参数设置区)
        self.tk_button_快速输入VOUT_5_0 = self.__tk_button_快速输入VOUT_5_0(self.tk_label_frame_计算参数设置区)

        self.tk_label_基准VFB = self.__tk_label_基准VFB(self.tk_label_frame_计算参数设置区)
        self.tk_input_VFB电压输入 = self.__tk_input_VFB电压输入(self.tk_label_frame_计算参数设置区)
        self.tk_button_快速输入VFB_0_6 = self.__tk_button_快速输入VFB_0_6(self.tk_label_frame_计算参数设置区)
        self.tk_button_快速输入VFB_0_8 = self.__tk_button_快速输入VFB_0_8(self.tk_label_frame_计算参数设置区)
        self.tk_button_快速输入VFB_1_0 = self.__tk_button_快速输入VFB_1_0(self.tk_label_frame_计算参数设置区)

        self.tk_label_输出误差 = self.__tk_label_输出误差(self.tk_label_frame_计算参数设置区)
        self.tk_input_精度误差输入 = self.__tk_input_精度误差输入(self.tk_label_frame_计算参数设置区)
        self.tk_button_误差输入0_1 = self.__tk_button_误差输入0_1(self.tk_label_frame_计算参数设置区)
        self.tk_button_误差输入1 = self.__tk_button_误差输入1(self.tk_label_frame_计算参数设置区)
        self.tk_button_误差输入2 = self.__tk_button_误差输入2(self.tk_label_frame_计算参数设置区)

        self.tk_button_开始计算 = self.__tk_button_开始计算(self)
        self.tk_button_程序说明 = self.__tk_button_程序说明(self)

        self.tk_label_frame_参数示意区 = self.__tk_label_frame_参数示意区(self)
        self.tk_label_RT示意图 = self.__tk_label_RT示意图(self.tk_label_frame_参数示意区)
        self.tk_canvas_RT = self.__tk_canvas_RT(self.tk_label_frame_参数示意区)
        self.tk_canvas_RB = self.__tk_canvas_RB(self.tk_label_frame_参数示意区)
        self.tk_label_RB示意图 = self.__tk_label_RB示意图(self.tk_label_frame_参数示意区)
        self.tk_label_输出电压示意图 = self.__tk_label_输出电压示意图(self.tk_label_frame_参数示意区)
        self.tk_label_GND示意图 = self.__tk_label_GND示意图(self.tk_label_frame_参数示意区)
        self.tk_label_VFB示意图 = self.__tk_label_VFB示意图(self.tk_label_frame_参数示意区)
        self.tk_canvas_横线 = self.__tk_canvas_横线(self.tk_label_frame_参数示意区)
        self.tk_canvas_竖线 = self.__tk_canvas_竖线(self.tk_label_frame_参数示意区)

        self.tk_label_frame_拆解单个元件值功能区 = self.__tk_label_frame_拆解单个元件值功能区(self)
        self.tk_label_待分解的单个阻值 = self.__tk_label_待分解的单个阻值(self.tk_label_frame_拆解单个元件值功能区)
        self.tk_input_待拆解元件值输入 = self.__tk_input_待拆解元件值输入(self.tk_label_frame_拆解单个元件值功能区)
        self.tk_label_电阻单位 = self.__tk_label_电阻单位(self.tk_label_frame_拆解单个元件值功能区)
        self.tk_label_拆解精度 = self.__tk_label_拆解精度(self.tk_label_frame_拆解单个元件值功能区)
        self.tk_input_待拆解元件精度输入 = self.__tk_input_待拆解元件精度输入(self.tk_label_frame_拆解单个元件值功能区)
        self.tk_button_拆解计算精度1 = self.__tk_button_拆解计算精度1(self.tk_label_frame_拆解单个元件值功能区)
        self.tk_button_开始拆解计算 = self.__tk_button_开始拆解计算(self.tk_label_frame_拆解单个元件值功能区)
        self.tk_button_拆解计算精度2 = self.__tk_button_拆解计算精度2(self.tk_label_frame_拆解单个元件值功能区)
        self.tk_button_拆解计算精度5 = self.__tk_button_拆解计算精度5(self.tk_label_frame_拆解单个元件值功能区)
        self.tk_label_精度单位 = self.__tk_label_精度单位(self.tk_label_frame_拆解单个元件值功能区)

    def __win(self):
        """设置窗口属性"""
        self.title("DCDC设计&元件替代计算工具_V3.0")
        width = 800
        height = 600
        screenwidth = self.winfo_screenwidth()
        screenheight = self.winfo_screenheight()
        geometry = '%dx%d+%d+%d' % (width, height, (screenwidth - width) / 2, (screenheight - height) / 2)
        self.geometry(geometry)
        self.resizable(width=False, height=False)

    def scrollbar_autohide(self, vbar, hbar, widget):
        """自动隐藏滚动条"""
        def show():
            if vbar:
                vbar.lift(widget)
            if hbar:
                hbar.lift(widget)
        def hide():
            if vbar:
                vbar.lower(widget)
            if hbar:
                hbar.lower(widget)
        hide()
        widget.bind("<Enter>", lambda e: show())
        if vbar:
            vbar.bind("<Enter>", lambda e: show())
        if vbar:
            vbar.bind("<Leave>", lambda e: hide())
        if hbar:
            hbar.bind("<Enter>", lambda e: show())
        if hbar:
            hbar.bind("<Leave>", lambda e: hide())
        widget.bind("<Leave>", lambda e: hide())

    def v_scrollbar(self, vbar, widget, x, y, w, h, pw, ph):
        widget.configure(yscrollcommand=vbar.set)
        vbar.config(command=widget.yview)
        vbar.place(relx=(w + x) / pw, rely=y / ph, relheight=h / ph, anchor='ne')

    def h_scrollbar(self, hbar, widget, x, y, w, h, pw, ph):
        widget.configure(xscrollcommand=hbar.set)
        hbar.config(command=widget.xview)
        hbar.place(relx=x / pw, rely=(y + h) / ph, relwidth=w / pw, anchor='sw')

    def create_bar(self, master, widget, is_vbar, is_hbar, x, y, w, h, pw, ph):
        vbar, hbar = None, None
        if is_vbar:
            vbar = Scrollbar(master)
            self.v_scrollbar(vbar, widget, x, y, w, h, pw, ph)
        if is_hbar:
            hbar = Scrollbar(master, orient="horizontal")
            self.h_scrollbar(hbar, widget, x, y, w, h, pw, ph)
        self.scrollbar_autohide(vbar, hbar, widget)

    # ========== 元器件设置区 ==========
    def __tk_label_frame_元器件设置区(self, parent):
        frame = LabelFrame(parent, text="元器件范围")
        frame.place(x=20, y=30, width=475, height=120)
        return frame

    def __tk_input_自定义元件值输入框(self, parent):
        ipt = Entry(parent)
        ipt.insert(0, "10,47,100")
        ipt.place(x=114, y=10, width=340, height=30)
        return ipt

    def __tk_label_启用哪些库(self, parent):
        label = Label(parent, text="启用系列: ", anchor="center")
        label.place(x=44, y=55, width=62, height=30)
        return label

    def __tk_check_button_是否启用E6(self, parent):
        var = tk.IntVar(value=1)
        cb = Checkbutton(parent, text="E6系列", variable=var)
        cb.place(x=111, y=55, width=61, height=30)
        cb.var = var
        return cb

    def __tk_check_button_是否启用E12(self, parent):
        var = tk.IntVar(value=0)
        cb = Checkbutton(parent, text="E12系列", variable=var)
        cb.place(x=195, y=55, width=70, height=30)
        cb.var = var
        return cb

    def __tk_check_button_是否启用E24(self, parent):
        var = tk.IntVar(value=0)
        cb = Checkbutton(parent, text="E24系列", variable=var)
        cb.place(x=290, y=55, width=70, height=30)
        cb.var = var
        return cb

    def __tk_check_button_是否启用E96(self, parent):
        var = tk.IntVar(value=0)
        cb = Checkbutton(parent, text="E96系列", variable=var)
        cb.place(x=384, y=55, width=70, height=30)
        cb.var = var
        return cb

    def __tk_check_button_是否启用自定义(self, parent):
        var = tk.IntVar(value=1)
        cb = Checkbutton(parent, text="自定义元件值: ", variable=var)
        cb.place(x=2, y=10, width=110, height=30)
        cb.var = var
        return cb

    # ========== 计算参数设置区 ==========
    def __tk_label_frame_计算参数设置区(self, parent):
        frame = LabelFrame(parent, text="设定条件")
        frame.place(x=20, y=158, width=400, height=325)
        return frame

    def __tk_label_输出电压(self, parent):
        label = Label(parent, text="VOUT(V):", anchor="center")
        label.place(x=15, y=20, width=75, height=30)
        return label

    def __tk_input_VOUT电压输入设置(self, parent):
        ipt = Entry(parent)
        ipt.place(x=80, y=20, width=290, height=30)
        return ipt

    def __tk_button_快速输入VOUT_1_2(self, parent):
        btn = Button(parent, text="1.2", takefocus=False)
        btn.place(x=90, y=60, width=60, height=30)
        return btn

    def __tk_button_快速输入VOUT_1_8(self, parent):
        btn = Button(parent, text="1.8", takefocus=False)
        btn.place(x=160, y=60, width=60, height=30)
        return btn

    def __tk_button_快速输入VOUT_3_3(self, parent):
        btn = Button(parent, text="3.3", takefocus=False)
        btn.place(x=230, y=60, width=60, height=30)
        return btn

    def __tk_button_快速输入VOUT_5_0(self, parent):
        btn = Button(parent, text="5.0", takefocus=False)
        btn.place(x=300, y=60, width=60, height=30)
        return btn

    def __tk_label_基准VFB(self, parent):
        label = Label(parent, text="VFB(V):", anchor="center")
        label.place(x=20, y=110, width=70, height=30)
        return label

    def __tk_input_VFB电压输入(self, parent):
        ipt = Entry(parent)
        ipt.place(x=80, y=110, width=195, height=30)
        return ipt

    def __tk_button_快速输入VFB_0_6(self, parent):
        btn = Button(parent, text="0.6", takefocus=False)
        btn.place(x=80, y=150, width=60, height=30)
        return btn

    def __tk_button_快速输入VFB_0_8(self, parent):
        btn = Button(parent, text="0.8", takefocus=False)
        btn.place(x=145, y=150, width=60, height=30)
        return btn

    def __tk_button_快速输入VFB_1_0(self, parent):
        btn = Button(parent, text="1.0", takefocus=False)
        btn.place(x=210, y=150, width=60, height=30)
        return btn

    def __tk_label_输出误差(self, parent):
        label = Label(parent, text="误差(%):", anchor="center")
        label.place(x=20, y=210, width=70, height=30)
        return label

    def __tk_input_精度误差输入(self, parent):
        ipt = Entry(parent)
        ipt.insert(0, "0.01")
        ipt.place(x=80, y=210, width=195, height=30)
        return ipt

    def __tk_button_误差输入0_1(self, parent):
        btn = Button(parent, text="0.1%", takefocus=False)
        btn.place(x=80, y=250, width=70, height=30)
        return btn

    def __tk_button_误差输入1(self, parent):
        btn = Button(parent, text="1%", takefocus=False)
        btn.place(x=155, y=250, width=60, height=30)
        return btn

    def __tk_button_误差输入2(self, parent):
        btn = Button(parent, text="2%", takefocus=False)
        btn.place(x=220, y=250, width=60, height=30)
        return btn

    def __tk_button_开始计算(self, parent):
        btn = Button(parent, text="==开始计算==", takefocus=False)
        btn.place(x=115, y=495, width=160, height=55)
        return btn

    def __tk_button_程序说明(self, parent):
        btn = Button(parent, text="关于", takefocus=False)
        btn.place(x=25, y=550, width=80, height=30)
        return btn

    # ========== 参数示意区 ==========
    def __tk_label_frame_参数示意区(self, parent):
        frame = LabelFrame(parent, text="参数示意区")
        frame.place(x=520, y=19, width=250, height=260)
        return frame

    def __tk_label_RT示意图(self, parent):
        label = Label(parent, text="<-RT", anchor="center")
        label.place(x=130, y=35, width=50, height=30)
        return label

    def __tk_canvas_RT(self, parent):
        canvas = tk.Canvas(parent, bg="#aaa")
        canvas.place(x=82, y=0, width=48, height=100)
        return canvas

    def __tk_canvas_RB(self, parent):
        canvas = tk.Canvas(parent, bg="#aaa")
        canvas.place(x=82, y=118, width=48, height=100)
        return canvas

    def __tk_label_RB示意图(self, parent):
        label = Label(parent, text="<-RB", anchor="center")
        label.place(x=130, y=150, width=50, height=30)
        return label

    def __tk_label_输出电压示意图(self, parent):
        label = Label(parent, text="--Vout电压", anchor="center")
        label.place(x=130, y=0, width=80, height=30)
        return label

    def __tk_label_GND示意图(self, parent):
        label = Label(parent, text="--GND", anchor="center")
        label.place(x=130, y=200, width=70, height=30)
        return label

    def __tk_label_VFB示意图(self, parent):
        label = Label(parent, text="VFB电压--", anchor="center")
        label.place(x=14, y=86, width=60, height=30)
        return label

    def __tk_canvas_横线(self, parent):
        canvas = tk.Canvas(parent, bg="#aaa")
        canvas.place(x=8, y=108, width=100, height=5)
        return canvas

    def __tk_canvas_竖线(self, parent):
        canvas = tk.Canvas(parent, bg="#aaa")
        canvas.place(x=104, y=98, width=5, height=22)
        return canvas

    # ========== 拆解功能区 ==========
    def __tk_label_frame_拆解单个元件值功能区(self, parent):
        frame = LabelFrame(parent, text="替代电阻计算功能")
        frame.place(x=430, y=299, width=340, height=280)
        return frame

    def __tk_label_待分解的单个阻值(self, parent):
        label = Label(parent, text="电阻值:", anchor="center")
        label.place(x=30, y=19, width=50, height=30)
        return label

    def __tk_input_待拆解元件值输入(self, parent):
        ipt = Entry(parent)
        ipt.place(x=112, y=18, width=150, height=30)
        return ipt

    def __tk_label_电阻单位(self, parent):
        label = Label(parent, text="kΩ", anchor="center")
        label.place(x=275, y=20, width=50, height=30)
        return label

    def __tk_label_拆解精度(self, parent):
        label = Label(parent, text="精度:", anchor="center")
        label.place(x=29, y=86, width=50, height=30)
        return label

    def __tk_input_待拆解元件精度输入(self, parent):
        ipt = Entry(parent)
        ipt.insert(0, "0.01")
        ipt.place(x=112, y=87, width=150, height=30)
        return ipt

    def __tk_button_拆解计算精度1(self, parent):
        btn = Button(parent, text="1%", takefocus=False)
        btn.place(x=110, y=135, width=60, height=30)
        return btn

    def __tk_button_开始拆解计算(self, parent):
        btn = Button(parent, text="替代方案", takefocus=False)
        btn.place(x=130, y=170, width=130, height=100)
        return btn

    def __tk_button_拆解计算精度2(self, parent):
        btn = Button(parent, text="2%", takefocus=False)
        btn.place(x=180, y=135, width=60, height=30)
        return btn

    def __tk_button_拆解计算精度5(self, parent):
        btn = Button(parent, text="5%", takefocus=False)
        btn.place(x=250, y=135, width=60, height=30)
        return btn

    def __tk_label_精度单位(self, parent):
        label = Label(parent, text="%", anchor="center")
        label.place(x=275, y=89, width=50, height=30)
        return label


class Win(WinGUI, DCDCDesignerGUI):
    """主窗口类 - 继承布局和控制器"""
    def __init__(self):
        WinGUI.__init__(self)
        DCDCDesignerGUI.__init__(self, self)


def run_gui():
    """启动GUI程序"""
    win = Win()
    win.mainloop()


if __name__ == "__main__":
    main()
