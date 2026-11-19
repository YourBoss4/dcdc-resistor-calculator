# -*- coding: utf-8 -*-
# DCDC电阻计算器集成版 V3.0
# 作者: Claude Code
# 日期: 2026-02-12
# 许可证: MIT

"""
================================================================================
DCDC电阻计算器集成版 V3.0 - 全面使用指南
================================================================================

【程序简介】
本程序是一款专业的DCDC电源分压电阻计算工具，集成两种核心功能：
1. DCDC分压电阻计算 - 根据目标输出电压和反馈电压自动计算RT/RB电阻组合
2. 元器件拆解功能 - 将非标准电阻值拆解为可用的串联/并联组合

【核心特性】
- 支持E6、E12、E24、E96多电阻系列
- 支持自定义电阻值
- 提供命令行(CLI)和图形界面(GUI)两种操作模式
- 支持结果导出到TXT文件
- 智能排序：优先推荐零误差、单颗电阻、常用阻值

【DCDC分压计算原理】
分压公式: Vout = VFB × (1 + RT/RB)
- Vout: 目标输出电压（单位: V）
- VFB: 芯片反馈参考电压（单位: V）
- RT: 上偏置电阻，连接Vout和VFB（单位: kΩ）
- RB: 下偏置电阻，连接VFB和GND（单位: kΩ）

【快速开始】
1. 命令行计算DCDC分压电阻:
   python3 dcdc_integrated_v3.py calc 3.3 0.6

2. 命令行拆解电阻:
   python3 dcdc_integrated_v3.py dis 12.5 0.01

3. 启动图形界面:
   python3 dcdc_integrated_v3.py gui

4. 查看帮助:
   python3 dcdc_integrated_v3.py help

【详细命令说明】

▶ calc 命令 - DCDC分压计算
  语法: python3 dcdc_integrated_v3.py calc <Vout> <VFB> [自定义E6电阻]

  参数:
    Vout         - 目标输出电压，单位伏特(V)，如: 3.3, 5.0, 1.2
    VFB          - 反馈参考电压，单位伏特(V)，如: 0.6, 0.8, 1.0
    自定义E6电阻 - 可选，逗号分隔的自定义E6电阻值列表

  示例:
    # 计算3.3V输出，0.6V反馈电压的电阻组合
    python3 dcdc_integrated_v3.py calc 3.3 0.6

    # 使用自定义E6电阻值进行计算
    python3 dcdc_integrated_v3.py calc 5.0 0.8 "10,47,100,220"

  输出说明:
    - 表格形式: 显示序号、实际Vout、误差、RT值、使用电阻、组合方式、RB值
    - 详细形式: 每组结果的完整描述，便于复制使用

▶ dis 命令 - 元器件拆解
  语法: python3 dcdc_integrated_v3.py dis <目标电阻值> [精度] [自定义电阻]

  参数:
    目标电阻值 - 需要拆解的电阻值，单位千欧(kΩ)，如: 12.5, 33.3
    精度       - 可选，允许的误差范围，默认0.01(1%)，如: 0.02(2%), 0.05(5%)
    自定义电阻 - 可选，逗号分隔的自定义电阻值列表

  示例:
    # 拆解12.5kΩ电阻，使用默认1%精度
    python3 dcdc_integrated_v3.py dis 12.5

    # 拆解33.3kΩ电阻，允许2%误差
    python3 dcdc_integrated_v3.py dis 33.3 0.02

    # 使用自定义电阻库进行拆解
    python3 dcdc_integrated_v3.py dis 15.0 0.01 "10,22,47,100"

▶ gui 命令 - 启动图形界面
  语法: python3 dcdc_integrated_v3.py gui

  说明:
    - 提供可视化操作界面
    - 支持快速输入常用电压值(1.2V, 1.8V, 3.3V, 5.0V等)
    - 支持选择启用的电阻系列(E6/E12/E24/E96/自定义)
    - 支持DCDC计算和电阻拆解两种功能

▶ test 命令 - 运行测试用例
  语法: python3 dcdc_integrated_v3.py test

  说明:
    - 自动测试预设的Vout/VFB组合
    - 遍历Vout: [5.0, 3.3, 1.8, 1.2, 1.0, 0.9]
    - 遍历VFB: [0.6, 0.8, 1.0, 1.2]
    - 生成完整的测试报告并导出到文件

▶ help 命令 - 显示帮助信息
  语法: python3 dcdc_integrated_v3.py help
       python3 dcdc_integrated_v3.py -h
       python3 dcdc_integrated_v3.py --help

【环境变量配置】
通过环境变量控制拆解功能启用的电阻系列:

  ENABLE_E6=1    - 启用E6系列 (默认: 启用)
  ENABLE_E12=1   - 启用E12系列 (默认: 禁用)
  ENABLE_E24=1   - 启用E24系列 (默认: 禁用)
  ENABLE_E96=1   - 启用E96系列 (默认: 禁用)
  ENABLE_USER=1  - 启用自定义电阻 (默认: 启用)

  使用示例:
    # 启用E6和E12系列
    ENABLE_E6=1 ENABLE_E12=1 python3 dcdc_integrated_v3.py dis 12.5

    # 启用所有系列
    ENABLE_E6=1 ENABLE_E12=1 ENABLE_E24=1 ENABLE_E96=1 python3 dcdc_integrated_v3.py dis 12.5

【电阻系列说明】
- E6系列: [1.0, 1.5, 2.2, 3.3, 4.7, 6.8] - 最常用，20%精度
- E12系列: [1.0, 1.2, 1.5, 1.8, 2.2, 2.7, 3.3, 3.9, 4.7, 5.6, 6.8, 8.2] - 10%精度
- E24系列: 24个基础值 - 5%精度
- E96系列: 96个基础值 - 1%精度

【结果排序规则】
计算结果按以下优先级排序:
1. Vout零误差 > 正误差 > 负误差
2. RT使用电阻数量少(单颗优先)
3. Vout误差最小
4. RT使用电阻种类少
5. 常用电阻值优先(10kΩ, 47kΩ, 100kΩ)

【文件说明】
- dcdc_integrated_v3.py: 主程序文件(本文件)
- dcdc_results_vout*.txt: 计算结果导出文件(自动生成)
- README.md: 详细说明文档

【依赖要求】
- Python 3.6+
- tkinter (GUI功能需要，通常随Python自带)

【技术支持】
如有问题或建议，请查阅README.md或提交Issue。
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
# 本节定义程序使用的所有常量配置
# 修改这些值可以自定义计算行为和默认参数

# -----------------------------------------------------------------------------
# E6系列基础值 (单位: kΩ)
# -----------------------------------------------------------------------------
# E6系列是电子工业中最常用的电阻系列，包含6个基础值
# 这些值按10的倍数衍生，覆盖1kΩ到1MΩ范围
# 例如: 1.0, 2.2, 3.3, 4.7, 6.8, 10, 22, 33, 47, 68, 100, 220...
# 注意: 1.5和6.8在某些E6定义中可能存在差异，这里使用最通用的定义
E6_BASE = [1.0, 2.2, 3.3, 4.7, 6.8]

# -----------------------------------------------------------------------------
# RB电阻固定序列 (单位: kΩ)
# -----------------------------------------------------------------------------
# RB是下偏置电阻，连接VFB和GND
# 这些值经过精心选择，能与E6系列配合产生常用输出电压
# 使用固定RB序列可以简化设计，减少物料种类
# 典型应用场景:
#   - 4.7kΩ: 用于低功耗设计，减小静态电流
#   - 10kΩ: 最常用的平衡值
#   - 22kΩ: 中等阻值，兼顾功耗和噪声
#   - 47kΩ: 较高阻值，降低功耗
#   - 100kΩ: 超低功耗设计
RB_VALUES = [4.7, 10, 22, 47, 100]

# -----------------------------------------------------------------------------
# 常用电阻值 (单位: kΩ)
# -----------------------------------------------------------------------------
# 这些电阻值在计算结果排序时会获得优先级加分
# 使用常用值可以减少物料库存，降低采购成本
# 10kΩ、47kΩ、100kΩ是最广泛使用的标准值
COMMON_RESISTORS = [10, 47, 100]

# ========== GUI扩展系列（用于拆解功能）==========
# 拆解功能支持更广泛的电阻系列，包括E6、E12、E24、E96
# 每个系列的基础值（1到10之间）定义如下：

# -----------------------------------------------------------------------------
# E6系列完整基础值 (用于拆解功能)
# -----------------------------------------------------------------------------
# 完整的E6系列包含1.5，共6个值: [1.0, 1.5, 2.2, 3.3, 4.7, 6.8]
# 精度: ±20%
e6_base_gui = [1.0, 1.5, 2.2, 3.3, 4.7, 6.8]

# -----------------------------------------------------------------------------
# E12系列基础值
# -----------------------------------------------------------------------------
# E12系列包含12个基础值，精度: ±10%
# 在E6基础上增加了中间值: 1.2, 1.8, 2.7, 3.9, 5.6, 8.2
e12_base = [1.0, 1.2, 1.5, 1.8, 2.2, 2.7, 3.3, 3.9, 4.7, 5.6, 6.8, 8.2]

# -----------------------------------------------------------------------------
# E24系列基础值
# -----------------------------------------------------------------------------
# E24系列包含24个基础值，精度: ±5%
# 提供更精细的阻值选择
e24_base = [1.0, 1.1, 1.2, 1.3, 1.5, 1.6, 1.8, 2.0, 2.2, 2.4, 2.7, 3.0, 3.3, 3.6, 3.9, 4.3, 4.7, 5.1, 5.6, 6.2, 6.8, 7.5, 8.2, 9.1]

# -----------------------------------------------------------------------------
# E96系列基础值
# -----------------------------------------------------------------------------
# E96系列包含96个基础值，精度: ±1%
# 提供最精细的阻值选择，用于高精度应用
e96_base = [1.0, 1.02, 1.05, 1.07, 1.1, 1.13, 1.15, 1.18, 1.21, 1.24, 1.27, 1.3, 1.33, 1.37, 1.4, 1.43, 1.47, 1.5, 1.54, 1.58, 1.62,
            1.65, 1.69, 1.74, 1.78, 1.82, 1.87, 1.91, 1.96, 2.0, 2.05, 2.1, 2.15, 2.21, 2.26, 2.32, 2.37, 2.43, 2.49, 2.55, 2.61, 2.67,
            2.74, 2.8, 2.87, 2.94, 3.01, 3.09, 3.16, 3.24, 3.32, 3.4, 3.48, 3.57, 3.65, 3.74, 3.83, 3.92, 4.02, 4.12, 4.22, 4.32, 4.42,
            4.53, 4.64, 4.75, 4.87, 4.99, 5.11, 5.23, 5.36, 5.49, 5.62, 5.76, 5.9, 6.04, 6.19, 6.34, 6.49, 6.65, 6.81, 6.98, 7.15, 7.32,
            7.5, 7.68, 7.87, 8.06, 8.25, 8.45, 8.66, 8.87, 9.09, 9.31, 9.53, 9.76]

# -----------------------------------------------------------------------------
# 倍率因子 (用于生成完整电阻系列)
# -----------------------------------------------------------------------------
# 基础值乘以这些倍率得到完整系列:
# 1   → 1-9.9 kΩ 范围
# 10  → 10-99 kΩ 范围
# 100 → 100-999 kΩ 范围
# 1000→ 1MΩ 范围
multipliers_gui = [1, 10, 100, 1000]

# ========== 全局系列启用标志 ==========
# 这些全局变量控制拆解功能默认启用的电阻系列
# 可以通过环境变量覆盖这些默认值
# 也可以通过GUI界面动态切换
#
# 使用方式:
#   - 命令行: ENABLE_E6=1 ENABLE_E12=1 python dcdc_integrated_v3.py dis 12.5
#   - GUI: 勾选对应的复选框
#
# 注意: DCDC计算模式(calc命令)始终只使用E6系列，不受这些变量影响

e6_enabled = 1    # E6系列开关: 1=启用, 0=禁用。E6是最常用的基础系列，默认启用
e12_enabled = 0   # E12系列开关: 1=启用, 0=禁用。提供更多中间值，默认禁用
e24_enabled = 0   # E24系列开关: 1=启用, 0=禁用。提供高精度选择，默认禁用
e96_enabled = 0   # E96系列开关: 1=启用, 0=禁用。提供最高精度，默认禁用
euser_enabled = 1  # 自定义电阻开关: 1=启用, 0=禁用。允许用户输入自定义值，默认启用


# ========== v02核心函数 =========
# 本节包含DCDC分压电阻计算的核心函数
# 这些函数与dcdc_resistor_calculator_v02.py保持完全一致
# 确保计算结果的准确性和一致性

def generate_e6_resistors():
    """
    生成完整的E6系列电阻值列表

    根据E6_BASE基础值和倍率生成1kΩ到1MΩ范围内的所有E6电阻值

    生成逻辑:
        1. 取每个基础值(如1.0, 2.2, 3.3, 4.7, 6.8)
        2. 分别乘以1, 10, 100, 1000
        3. 处理浮点数精度问题
        4. 筛选在1-1000(kΩ)范围内的值
        5. 去重并排序

    返回:
        list: 完整的E6电阻值列表，单位kΩ
        例如: [1.0, 2.2, 3.3, 4.7, 6.8, 10.0, 22.0, 33.0, 47.0, 68.0, 100.0, ...]

    使用示例:
        >>> resistors = generate_e6_resistors()
        >>> print(resistors[:10])
        [1.0, 2.2, 3.3, 4.7, 6.8, 10.0, 22.0, 33.0, 47.0, 68.0]

    注意:
        此函数与dcdc_resistor_calculator_v02.py完全一致，确保向后兼容
    """
    resistors = []
    # 倍率:10^0到10^3,对应1kΩ到1MΩ
    # 10**0 = 1    → 1-9.9 kΩ范围
    # 10**1 = 10   → 10-99 kΩ范围
    # 10**2 = 100  → 100-999 kΩ范围
    # 10**3 = 1000 → 1MΩ范围
    multipliers = [10**i for i in range(4)]  # 生成 [1, 10, 100, 1000]

    for base in E6_BASE:
        for multiplier in multipliers:
            resistor = base * multiplier
            # 修复浮点数精度问题
            # Python浮点数运算可能产生 4.699999999 这样的结果
            # 需要根据情况四舍五入到合适的小数位
            if resistor == int(resistor):
                # 整数情况(如10.0, 100.0)转换为float格式
                resistor = float(int(resistor))
            else:
                # 非整数保留一位小数(如2.2, 4.7)
                resistor = round(resistor, 1)
            # 筛选在1kΩ到1MΩ范围内的电阻值
            if 1 <= resistor <= 1000:
                resistors.append(resistor)

    # 去重并排序
    # set()去重: 防止不同基础值×倍率产生相同结果(虽然E6不太可能出现)
    # sorted()排序: 便于后续处理和显示
    resistors = sorted(list(set(resistors)))
    return resistors


# ========== GUI扩展函数（用于拆解功能的多系列支持）==========
# 本节包含拆解功能使用的扩展函数
# 支持E6、E12、E24、E96多电阻系列

def generate_res_array(base_values):
    """
    根据基础值和倍率生成完整的电阻值数组

    用于拆解功能，根据给定的基础值列表生成完整的电阻系列
    基础值(1-10) × 倍率(1,10,100,1000) = 完整系列

    参数:
        base_values (list): 基础电阻值列表，值范围通常在1-10之间
            例如: [1.0, 1.5, 2.2, 3.3, 4.7, 6.8] (E6系列)

    返回:
        list: 完整的电阻值列表，单位kΩ
        例如: [1.0, 1.5, 2.2, 3.3, 4.7, 6.8, 10.0, 15.0, 22.0, ..., 6800.0]

    使用示例:
        >>> e6_full = generate_res_array([1.0, 1.5, 2.2, 3.3, 4.7, 6.8])
        >>> print(len(e6_full))  # 6基础值 × 4倍率 = 24个值
        24

    注意:
        结果保留2位小数，确保精度
        结果已去重排序，可直接使用
    """
    result = []
    for value in base_values:
        for multiplier in multipliers_gui:
            # 计算电阻值并保留2位小数
            # round(..., 2) 确保如 4.7 × 10 = 47.0 不会变成 46.9999999
            result.append(round(value * multiplier, 2))
    # 去重并排序，确保结果唯一且有序
    return sorted(list(set(result)))


def series_resistance(r1, r2):
    """
    计算两个电阻的串联值

    串联公式: R_total = R1 + R2

    参数:
        r1 (float): 第一个电阻值，单位kΩ
        r2 (float): 第二个电阻值，单位kΩ

    返回:
        float: 串联后的总电阻值，单位kΩ

    使用示例:
        >>> series_resistance(10, 22)  # 10kΩ和22kΩ串联
        32.0
        >>> series_resistance(4.7, 6.8)
        11.5

    注意:
        串联是最简单的电阻组合方式，总阻值总是大于任何一个单独电阻
        适合需要较大阻值或特定非标准值的场景
    """
    return r1 + r2


def parallel_resistance(r1, r2, max_ratio=200):
    """
    计算两个电阻的并联值，并检查倍率限制

    并联公式: R_total = (R1 × R2) / (R1 + R2)

    参数:
        r1 (float): 第一个电阻值，单位kΩ
        r2 (float): 第二个电阻值，单位kΩ
        max_ratio (float): 最大倍率限制，默认200
            - 如果两个电阻的倍数比超过此值，返回None
            - 用于避免相差过大的电阻并联(如1kΩ和1MΩ并联，结果接近1kΩ)

    返回:
        float: 并联后的电阻值，单位kΩ
        None: 如果任一电阻为0，或倍率超过max_ratio限制

    使用示例:
        >>> parallel_resistance(10, 10)  # 两个10kΩ并联
        5.0
        >>> parallel_resistance(10, 22)  # 10kΩ和22kΩ并联
        6.875
        >>> parallel_resistance(1, 1000)  # 倍率超过200，返回None
        None

    物理意义:
        并联后的总阻值总是小于其中任何一个电阻
        适合需要较小阻值或特定精度的场景
        两个阻值相近的电阻并联效果最佳

    注意:
        当两个电阻相差过大时，并联结果主要由较小的电阻决定
        max_ratio参数用于过滤这些低效组合
    """
    # 防止除以零错误
    if r1 == 0 or r2 == 0:
        return None

    # 计算倍率比
    # 例如: r1=1, r2=100 → ratio=100
    ratio = max(r1, r2) / min(r1, r2)

    # 如果倍率超过限制，返回None
    # 这避免了选择意义不大的组合(如1kΩ和100kΩ并联，结果≈0.99kΩ)
    if ratio > max_ratio:
        return None

    # 计算并联值: (R1 × R2) / (R1 + R2)
    return (r1 * r2) / (r1 + r2)


def format_number(num, decimal_places=3):
    """
    格式化数字，去掉无效的小数点和末尾的0

    将浮点数格式化为易读的字符串形式，自动去除多余的小数位

    参数:
        num (float): 要格式化的数字
        decimal_places (int): 最大小数位数，默认3位

    返回:
        str: 格式化后的字符串

    使用示例:
        >>> format_number(47.0)       # 整数情况
        '47'
        >>> format_number(3.300)      # 末尾有0
        '3.3'
        >>> format_number(1.234567)   # 超过3位小数
        '1.235'
        >>> format_number(22.938, 1)  # 指定1位小数
        '22.9'

    应用场景:
        - 电阻值显示: 47.0kΩ → 显示为 "47"
        - 电压显示: 3.300V → 显示为 "3.3"
        - 误差显示: +1.500% → 显示为 "+1.5"

    实现说明:
        1. 先用 f-string 格式化为指定位数的小数
        2. 用 rstrip('0') 去掉末尾的0
        3. 用 rstrip('.') 去掉末尾的小数点
    """
    # 第一步: 格式化为指定小数位数的字符串
    # 例如: num=47.0, decimal_places=3 → "47.000"
    formatted = f"{num:.{decimal_places}f}"

    # 第二步: 如果包含小数点，去掉末尾的0
    # "47.000" → "47."
    if '.' in formatted:
        formatted = formatted.rstrip('0')

    # 第三步: 去掉末尾的小数点
    # "47." → "47"
    formatted = formatted.rstrip('.')

    return formatted


# ========== 电阻系列生成（拆解功能用）==========
# 本节包含拆解功能使用的电阻系列管理函数
# 支持根据启用标志动态组合多个电阻系列

def get_enabled_series_arrays():
    """
    获取启用的电阻系列数组（用于拆解功能）

    根据全局启用标志(e6_enabled, e12_enabled等)收集启用的电阻系列
    将所有启用的系列合并成一个完整的电阻值列表

    返回:
        list: 所有启用系列的电阻值合并后的有序列表，单位kΩ
        例如: [1.0, 1.2, 1.5, 2.2, 3.3, 4.7, 6.8, 10.0, ...]

    使用示例:
        >>> # 假设只启用E6系列
        >>> e6_enabled = 1
        >>> e12_enabled = 0
        >>> get_enabled_series_arrays()[:6]
        [1.0, 1.5, 2.2, 3.3, 4.7, 6.8]

        >>> # 启用E6和E12系列
        >>> e6_enabled = 1
        >>> e12_enabled = 1
        >>> len(get_enabled_series_arrays())  # 更多值
        96

    注意:
        如果所有系列都被禁用，自动返回E6系列作为默认
        结果已去重排序，确保唯一性和有序性
    """
    arrays = []
    # 根据全局标志添加对应的电阻系列
    if e6_enabled:
        # 添加E6系列: 6基础值 × 4倍率 = 24个值
        arrays.extend(generate_res_array(e6_base_gui))
    if e12_enabled:
        # 添加E12系列: 12基础值 × 4倍率 = 48个值
        arrays.extend(generate_res_array(e12_base))
    if e24_enabled:
        # 添加E24系列: 24基础值 × 4倍率 = 96个值
        arrays.extend(generate_res_array(e24_base))
    if e96_enabled:
        # 添加E96系列: 96基础值 × 4倍率 = 384个值
        arrays.extend(generate_res_array(e96_base))

    # 安全措施: 如果所有系列都被禁用，返回E6系列作为默认
    # 确保函数始终返回有效的电阻值列表
    if not arrays:
        arrays = generate_res_array(e6_base_gui)

    # 去重并排序
    return sorted(list(set(arrays)))


def calc_res_values(custom_resistors=None):
    """
    根据启用的电阻系列和自定义电阻值计算可用电阻组合

    这是拆解功能的核心函数，计算所有可能的电阻组合:
    1. 单个电阻（来自启用的系列和自定义值）
    2. 串联组合（两个电阻串联）
    3. 并联组合（两个电阻并联）

    参数:
        custom_resistors (str|list|None): 自定义电阻值
            - 字符串格式: "10,47,100"（逗号分隔）
            - 列表格式: [10, 47, 100]
            - None: 不使用自定义电阻

    返回:
        tuple: 包含5个元素的元组
            - custom_array (list): 解析后的自定义电阻值列表
            - input_array (list): 所有可用单个电阻值（系列+自定义）
            - series_array (list): 所有可能的串联组合值
            - parallel_array (list): 所有可能的并联组合值
            - all_array (list): 所有组合值的并集

    使用示例:
        >>> # 使用自定义电阻
        >>> custom, inputs, series, parallel, all_vals = calc_res_values("10,47,100")
        >>> print(f"自定义电阻: {custom}")
        自定义电阻: [10.0, 47.0, 100.0]
        >>> print(f"可用单个电阻数: {len(inputs)}")
        可用单个电阻数: 27

        >>> # 不使用自定义电阻
        >>> _, inputs, _, _, _ = calc_res_values(None)

    计算逻辑:
        1. 解析自定义电阻值（如果启用且提供）
        2. 添加启用的电阻系列（E6/E12/E24/E96）
        3. 计算所有两两串联组合
        4. 计算所有两两并联组合
        5. 合并所有结果并返回

    注意:
        只考虑1kΩ到1000kΩ范围内的电阻值
        使用集合去重，确保结果唯一
    """
    # 初始化变量
    input_array = []
    custom_array = []

    # 处理自定义电阻值
    # 只有当euser_enabled=1且提供了custom_resistors时才处理
    if euser_enabled and custom_resistors is not None:
        try:
            if isinstance(custom_resistors, str):
                # 字符串格式: "10,47,100" → [10.0, 47.0, 100.0]
                custom_array = [float(res.strip()) for res in custom_resistors.split(",")]
            elif isinstance(custom_resistors, (list, tuple)):
                # 列表格式: [10, 47, 100] → [10.0, 47.0, 100.0]
                custom_array = [float(r) for r in custom_resistors]
            # 添加到输入数组
            input_array.extend(custom_array)
        except (ValueError, TypeError):
            # 解析失败时忽略自定义电阻
            custom_array = []

    # 添加启用的电阻系列（E6/E12/E24/E96）
    input_array.extend(get_enabled_series_arrays())

    # 安全措施: 如果输入数组为空，使用E6系列作为默认
    if not input_array:
        input_array = generate_res_array(e6_base_gui)

    # 去重并排序，确保每个电阻值只出现一次
    input_array = sorted(list(set(input_array)))

    # 计算所有可能的串联电阻值组合
    series_array = []
    for i in range(len(input_array)):
        for j in range(i, len(input_array)):
            # 从i开始，确保每对只计算一次（组合而非排列）
            res_series = series_resistance(input_array[i], input_array[j])
            # 只保留在有效范围内且未添加过的值
            if 1 <= res_series <= 1000 and res_series not in series_array:
                series_array.append(res_series)
    series_array.sort()

    # 计算所有可能的并联电阻值组合
    # 只考虑1000kΩ以下的电阻（大于1000kΩ的电阻并联意义不大）
    parallel_array = []
    small_resistors = [res for res in input_array if res <= 1000]
    for i in range(len(small_resistors)):
        for j in range(i, len(small_resistors)):
            res_parallel = parallel_resistance(small_resistors[i], small_resistors[j])
            # parallel_resistance可能返回None（倍率过大时）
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
    """
    计算理想分压比k值

    根据DCDC分压公式推导: Vout = VFB × (1 + RT/RB)
    令 k = RT/RB, 则: Vout = VFB × (1 + k)
    因此: k = (Vout / VFB) - 1

    参数:
        vout (float): 目标输出电压，单位V
        vfb (float): 反馈参考电压，单位V

    返回:
        float: 理想分压比k = RT/RB

    使用示例:
        >>> calculate_ideal_k(3.3, 0.6)  # 3.3V输出，0.6V反馈
        4.5
        >>> calculate_ideal_k(5.0, 0.8)  # 5.0V输出，0.8V反馈
        5.25

    物理意义:
        k值表示RT与RB的比值要求
        例如k=4.5表示RT应该是RB的4.5倍
    """
    return (vout / vfb) - 1


def calculate_actual_vout(vfb, rt, rb):
    """
    计算实际输出电压

    使用DCDC分压公式: Vout = VFB × (1 + RT/RB)

    参数:
        vfb (float): 反馈参考电压，单位V
        rt (float): 上偏置电阻RT值，单位kΩ
        rb (float): 下偏置电阻RB值，单位kΩ

    返回:
        float: 实际输出电压，单位V

    使用示例:
        >>> calculate_actual_vout(0.6, 47, 10)  # VFB=0.6V, RT=47kΩ, RB=10kΩ
        3.42
        >>> calculate_actual_vout(0.8, 100, 22)  # VFB=0.8V, RT=100kΩ, RB=22kΩ
        4.436...
    """
    return vfb * (1 + rt / rb)


def calculate_voltage_error(actual_vout, target_vout):
    """
    计算电压误差

    计算实际输出电压与目标输出电压之间的误差

    参数:
        actual_vout (float): 实际输出电压，单位V
        target_vout (float): 目标输出电压，单位V

    返回:
        tuple: (error_mv, error_percent)
            - error_mv (float): 误差电压，单位mV
            - error_percent (float): 误差百分比，单位%

    使用示例:
        >>> calculate_voltage_error(3.42, 3.3)  # 实际3.42V，目标3.3V
        (120.0, 3.636...)
        >>> calculate_voltage_error(3.288, 3.3)  # 实际3.288V，目标3.3V
        (-12.0, -0.363...)
    """
    error = actual_vout - target_vout  # 电压误差，单位V
    error_mv = error * 1000            # 转换为mV
    error_percent = (error / target_vout) * 100  # 转换为百分比
    return error_mv, error_percent


def is_error_acceptable(error_percent, min_err=-1, max_err=3):
    """
    检查误差是否在允许范围内

    默认误差范围: -1% 到 +3%
    负误差表示实际输出低于目标(欠压)
    正误差表示实际输出高于目标(过压)

    参数:
        error_percent (float): 误差百分比，单位%
        min_err (float): 最小允许误差，默认-1%
        max_err (float): 最大允许误差，默认3%

    返回:
        bool: True表示误差在允许范围内，False表示超出范围

    使用示例:
        >>> is_error_acceptable(0.5)    # +0.5%，在范围内
        True
        >>> is_error_acceptable(-0.5)   # -0.5%，在范围内
        True
        >>> is_error_acceptable(5.0)    # +5%，超出范围
        False
        >>> is_error_acceptable(-2.0)   # -2%，超出范围
        False

    设计说明:
        默认范围-1%~+3%是基于工程实践的保守选择
        允许轻微正偏差，避免欠压导致的系统不稳定
    """
    return min_err <= error_percent <= max_err


def count_resistor_types(resistors):
    """
    计算使用的电阻种类数

    用于排序优先级：使用种类越少越好
    例如 [10, 10] 只有1种，[10, 22] 有2种

    参数:
        resistors (list): 电阻值列表

    返回:
        int: 不同电阻值的数量

    使用示例:
        >>> count_resistor_types([10, 10])     # 单颗电阻
        1
        >>> count_resistor_types([10, 22])     # 两颗不同电阻串联
        2
        >>> count_resistor_types([4.7, 4.7])   # 两颗相同电阻并联
        1
    """
    return len(set(resistors))


def calculate_common_score(resistors):
    """
    计算电阻常用程度得分

    用于排序优先级：常用电阻值(10, 47, 100kΩ)得分高
    每使用一个常用电阻，得分加1

    参数:
        resistors (list): 电阻值列表

    返回:
        int: 常用程度得分

    使用示例:
        >>> calculate_common_score([10, 47])    # 两个都是常用值
        2
        >>> calculate_common_score([10, 22])    # 只有10是常用值
        1
        >>> calculate_common_score([2.2, 4.7])  # 都不是常用值
        0

    设计说明:
        常用电阻定义为 COMMON_RESISTORS = [10, 47, 100]
        这些是业界最常用的阻值，库存充足，成本低
    """
    score = 0
    for r in resistors:
        if r in COMMON_RESISTORS:
            score += 1
    return score


def get_sort_key(result):
    """
    计算结果排序键 - 用于对计算结果进行优先级排序

    排序规则（按优先级从高到低）:
        1. RT使用电阻数量少（单颗优先于两颗）
        2. Vout误差类型：零误差 > 正误差 > 负误差
        3. Vout误差的绝对值（越小越好）
        4. RT使用电阻种类少（种类越少越好）
        5. 常用电阻值得分（得分越高越好）

    参数:
        result (dict): 单个计算结果字典，包含以下键:
            - 'error_mv': 误差电压(mV)
            - 'error_percent': 误差百分比(%)
            - 'rt_resistor_types': 电阻种类数
            - 'rt_common_score': 常用程度得分
            - 'rt_resistors': 使用的电阻列表

    返回:
        tuple: 排序键元组，可直接用于sorted()函数

    排序键说明:
        (resistor_count, error_type, abs(error_percent), resistor_types, -common_score)
        - resistor_count: 电阻数量（越少越优先，所以放在第一位）
        - error_type: 0=零误差, 1=正误差, 2=负误差（数值越小越优先）
        - abs(error_percent): 误差绝对值（越小越优先）
        - resistor_types: 电阻种类数（越少越优先）
        - -common_score: 常用得分的负数（得分越高，负数越小越优先）

    使用示例:
        >>> results = [
        ...     {'error_mv': 0, 'error_percent': 0, 'rt_resistor_types': 1, 'rt_common_score': 1, 'rt_resistors': [47]},
        ...     {'error_mv': -12, 'error_percent': -0.36, 'rt_resistor_types': 2, 'rt_common_score': 0, 'rt_resistors': [2.2, 22]},
        ... ]
        >>> sorted(results, key=get_sort_key)
        # 单颗零误差的结果排在前面

    设计说明:
        这个排序策略综合考虑了工程实用性和精度要求
        单颗电阻优先是因为成本低、可靠性高
        允许轻微正误差是为了避免欠压
    """
    error_mv = result['error_mv']
    error_percent = result['error_percent']
    resistor_types = result['rt_resistor_types']
    common_score = result['rt_common_score']
    resistor_count = len(result['rt_resistors'])

    # 误差类型：0表示零误差，1表示正误差，2表示负误差
    # 数值越小排序越靠前
    if abs(error_mv) < 1e-6:  # 误差小于1微伏视为零误差
        error_type = 0
    elif error_mv > 0:
        error_type = 1  # 正误差（过压）
    else:
        error_type = 2  # 负误差（欠压）

    # 返回排序键元组
    # Python的sorted()会比较元组的每个元素
    # 只有当前元素相等时才会比较下一个元素
    return (resistor_count, error_type, abs(error_percent), resistor_types, -common_score)


def calculate_dcdc_resistors(vout, vfb, custom_e6=None, custom_rb=None):
    """
    计算DCDC电源的分压电阻RT和RB

    这是DCDC分压电阻计算的核心函数，与dcdc_resistor_calculator_v02.py逻辑完全一致

    计算流程:
        1. 根据目标Vout和VFB计算理想分压比k
        2. 遍历所有RB值，计算理想的RT值 (RT = k × RB)
        3. 遍历所有RT候选值，计算实际输出电压
        4. 筛选误差在允许范围内的结果
        5. 按优先级排序返回

    参数:
        vout (float): 目标输出电压，单位V
            例如: 3.3 (3.3V输出), 5.0 (5V输出)
        vfb (float): 反馈参考电压，单位V
            常见值: 0.6, 0.8, 1.0, 1.2 (取决于DCDC芯片)
        custom_e6 (list|None): 自定义E6系列电阻值列表（可选）
            例如: [1.0, 2.2, 4.7, 10] 只使用指定的E6值
        custom_rb (list|None): 自定义RB电阻值列表（可选）
            默认为: [4.7, 10, 22, 47, 100] kΩ

    返回:
        list: 包含所有符合要求的结果，每个元素是一个字典:
            {
                'rt': float,              # RT电阻值，单位kΩ
                'rb': float,              # RB电阻值，单位kΩ
                'actual_vout': float,     # 实际输出电压，单位V
                'error_mv': float,        # 误差电压，单位mV
                'error_percent': float,   # 误差百分比，单位%
                'rt_method': str,         # RT组合方式: '单颗'/'串联'/'并联'
                'rt_resistors': list,     # RT使用的电阻列表
                'rt_resistor_types': int, # 电阻种类数
                'rt_common_score': int    # 常用值得分
            }

    使用示例:
        >>> results = calculate_dcdc_resistors(3.3, 0.6)
        >>> if results:
        ...     best = results[0]  # 最优解
        ...     print(f"RT={best['rt']}kΩ, RB={best['rb']}kΩ")
        ...     print(f"实际输出: {best['actual_vout']}V, 误差: {best['error_percent']:.2f}%")

        >>> # 使用自定义电阻
        >>> custom_results = calculate_dcdc_resistors(5.0, 0.8, custom_e6=[1.0, 2.2, 10])

    设计说明:
        - 只使用E6系列电阻作为RT候选值
        - RB使用固定的5个常用值
        - 误差范围默认为-1%到+3%
        - 结果按get_sort_key规则排序

    注意:
        此函数与dcdc_resistor_calculator_v02.py完全一致，确保向后兼容
    """
    # 使用自定义RB值或默认值
    # RB_VALUES = [4.7, 10, 22, 47, 100] 是业界常用值
    rb_values = custom_rb if custom_rb else RB_VALUES

    # 生成RT候选值
    # 注意：DCDC计算只使用E6系列，不使用多系列（E12/E24/E96）
    # 这是为了保证与v02.py的向后兼容性
    rt_candidates = generate_rt_candidates_v02(custom_e6)

    # 计算理想分压比 k = (Vout/VFB) - 1
    ideal_k = calculate_ideal_k(vout, vfb)

    # 存储所有符合要求的结果
    results = []

    # 遍历所有RB值
    for rb in rb_values:
        # 根据理想k值计算理想的RT值
        # 理想RT = k × RB
        ideal_rt = ideal_k * rb

        # 遍历所有RT候选值，寻找最接近理想RT的组合
        for rt, method, resistors in rt_candidates:
            # 计算实际输出电压
            actual_vout = calculate_actual_vout(vfb, rt, rb)

            # 计算电压误差
            error_mv, error_percent = calculate_voltage_error(actual_vout, vout)

            # 检查误差是否在允许范围内 (-1%到3%)
            if is_error_acceptable(error_percent):
                # 计算电阻种类数（用于排序）
                resistor_types = count_resistor_types(resistors)

                # 计算常用值得分（用于排序）
                common_score = calculate_common_score(resistors)

                # 构建结果字典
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

    # 按优先级排序结果
    # 排序规则: 单颗优先 > 零误差 > 正误差 > 误差小 > 种类少 > 常用值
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

    此函数用于将非标准电阻值拆解为标准电阻的串联或并联组合。
    适用于以下场景：
    - 需要特定阻值但库存中没有
    - 降低物料成本（用常见电阻组合替代昂贵精密电阻）
    - BOM优化（减少物料种类）

    参数:
        target (float): 目标电阻值，单位kΩ
            例如: 12.5 (需要12.5kΩ), 33.3 (需要33.3kΩ)
        precision (float): 允许的误差范围，默认0.01 (1%)
            例如: 0.01=1%, 0.02=2%, 0.05=5%
            精度越高，可能找到的替代方案越少
        custom_resistors (str|None): 自定义电阻值
            例如: "10,47,100" 或 "10, 22, 47, 100"

    使用示例:
        # 命令行模式拆解12.5kΩ电阻，默认1%精度
        >>> disassemble_resistor(12.5)

        # 拆解33.3kΩ电阻，允许2%误差
        >>> disassemble_resistor(33.3, 0.02)

        # 使用自定义电阻库进行拆解
        >>> disassemble_resistor(15.0, 0.01, "10,22,47")

    输出说明:
        函数会直接打印结果到控制台，包括：
        - 目标电阻值和允许的误差范围
        - 启用的电阻系列
        - 找到的替代方案列表
        - 每组的电阻值、组合方式和误差

    计算逻辑:
        1. 检查目标值是否已在标准库中（是则直接提示使用）
        2. 遍历单个电阻，寻找误差在范围内的值
        3. 遍历所有串联组合，计算总阻值
        4. 遍历所有并联组合，计算总阻值
        5. 筛选误差在范围内的结果，按误差排序

    注意:
        结果会自动去重（相同电阻组合的不同顺序视为同一方案）
        可以通过环境变量控制启用的电阻系列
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
# 本节包含结果的格式化输出函数
# 支持终端表格输出和文件导出

def format_results(results, vout, vfb):
    """
    格式化输出DCDC计算结果到终端

    以表格形式和详细列表形式两种格式显示计算结果：
    1. 表格形式：精简展示，适合快速浏览
    2. 详细形式：完整信息，便于复制使用

    参数:
        results (list): calculate_dcdc_resistors()返回的结果列表
        vout (float): 目标输出电压，用于显示
        vfb (float): 反馈参考电压，用于显示

    使用示例:
        >>> results = calculate_dcdc_resistors(3.3, 0.6)
        >>> format_results(results, 3.3, 0.6)
        # 显示格式化的结果表格

    输出格式说明:
        表格形式列:
            - 序号: 结果编号
            - 实际Vout: 实际输出电压(V)
            - 误差mV: 误差电压(mV)
            - RT(kΩ): RT电阻值
            - 使用电阻: RT使用的电阻值
            - 组合: 组合方式(单颗/串联/并联)
            - 误差%: 误差百分比
            - RB: RB电阻值

        详细形式:
            "第[ 1]组: 输出 3.300V, 精度 0.0%, RT= 47kΩ, RT由 47kΩ单颗得到, RB= 10kΩ"

    注意:
        此函数直接打印到标准输出，不返回任何值
    """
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
# 本节包含结果导出到文件的功能

def export_results_to_txt(results, vout, vfb):
    """
    导出DCDC计算结果到TXT文件

    将计算结果以表格形式导出到文本文件，便于保存和分享。
    文件名格式: dcdc_results_vout{Vout}_vfb{VFB}.txt

    参数:
        results (list): calculate_dcdc_resistors()返回的结果列表
        vout (float): 目标输出电压，用于文件名和文件内容
        vfb (float): 反馈参考电压，用于文件名和文件内容

    使用示例:
        >>> results = calculate_dcdc_resistors(3.3, 0.6)
        >>> export_results_to_txt(results, 3.3, 0.6)
        # 生成文件: dcdc_results_vout3.3_vfb0.6.txt

    输出文件格式:
        - 文件头部：计算参数和排序规则说明
        - 表格部分：对齐的列显示所有结果
        - 详细部分：每组结果的完整描述

    文件编码: UTF-8

    注意:
        如果文件已存在，会被覆盖
        文件保存在当前工作目录
    """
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
# 本节包含测试用例和示例演示功能
# 用于验证程序正确性和展示使用方式

def example_usage():
    """
    批量测试所有预设的Vout/VFB组合

    测试用例设计:
        Vout值: [5.0, 3.3, 1.8, 1.2, 1.0, 0.9] V
            - 覆盖常见DCDC输出电压
            - 包括常见的3.3V、5V标准电压
            - 包括低电压1.0V、0.9V（适用于核心供电）
        VFB值: [0.6, 0.8, 1.0, 1.2] V
            - 覆盖常见DCDC芯片的反馈电压
        总组合数: 6 × 4 = 24组测试用例

    输出:
        - 每个测试用例的计算结果
        - 结果导出到对应的txt文件

    使用方式:
        命令行: python dcdc_integrated_v3.py test

    注意:
        此函数会生成24个txt文件，请确保有写入权限
    """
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
    """
    从环境变量解析电阻系列启用设置

    支持的环境变量:
        ENABLE_E6    - 启用E6系列 (默认值: '1')
        ENABLE_E12   - 启用E12系列 (默认值: '1')
        ENABLE_E24   - 启用E24系列 (默认值: '0')
        ENABLE_E96   - 启用E96系列 (默认值: '0')
        ENABLE_USER  - 启用自定义电阻 (默认值: '1')

    使用方法:
        # Linux/macOS:
        ENABLE_E6=1 ENABLE_E12=1 python dcdc_integrated_v3.py dis 12.5

        # Windows CMD:
        set ENABLE_E6=1 && set ENABLE_E12=1 && python dcdc_integrated_v3.py dis 12.5

        # Windows PowerShell:
        $env:ENABLE_E6=1; $env:ENABLE_E12=1; python dcdc_integrated_v3.py dis 12.5

    注意:
        这些环境变量只影响拆解功能(dis命令)
        DCDC计算(calc命令)始终只使用E6系列
    """
    import os
    global e6_enabled, e12_enabled, e24_enabled, e96_enabled, euser_enabled

    # 从环境变量读取设置，如果不存在则使用默认值
    # int()将字符串转换为整数: '1' → 1, '0' → 0
    e6_enabled = int(os.environ.get('ENABLE_E6', '1'))
    e12_enabled = int(os.environ.get('ENABLE_E12', '1'))
    e24_enabled = int(os.environ.get('ENABLE_E24', '0'))
    e96_enabled = int(os.environ.get('ENABLE_E96', '0'))
    euser_enabled = int(os.environ.get('ENABLE_USER', '1'))


def main():
    """
    主函数 - 命令行入口点

    解析命令行参数并执行相应的功能：
    - help: 显示使用帮助
    - calc: DCDC分压电阻计算
    - dis: 元器件拆解
    - gui: 启动图形界面
    - test: 运行测试用例

    命令行语法:
        python dcdc_integrated_v3.py [命令] [参数...]

    使用示例:
        # 显示帮助
        python dcdc_integrated_v3.py help

        # DCDC计算: 3.3V输出, 0.6V反馈
        python dcdc_integrated_v3.py calc 3.3 0.6

        # 拆解电阻: 12.5kΩ, 1%精度
        python dcdc_integrated_v3.py dis 12.5 0.01

        # 启动GUI
        python dcdc_integrated_v3.py gui

        # 运行测试
        python dcdc_integrated_v3.py test

    注意:
        此函数在脚本直接运行时执行
        作为模块导入时不会自动执行
    """
    # 从环境变量解析系列启用设置
    # 这允许用户通过环境变量控制拆解功能的行为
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
# 本节包含图形用户界面(GUI)的实现
# 使用Python内置的tkinter库，无需额外安装
#
# GUI架构说明:
#   - WinGUI类: 负责界面布局和控件创建
#   - DCDCDesignerGUI类: 负责业务逻辑和事件处理
#   - Win类: 继承上述两个类，组合成完整窗口
#
# 功能区域:
#   1. 元器件设置区: 选择启用的电阻系列和自定义值
#   2. 计算参数设置区: 输入Vout、VFB、误差精度
#   3. 参数示意区: 显示RT/RB连接示意图
#   4. 拆解功能区: 元器件拆解计算
#
# 启动方式:
#   命令行: python dcdc_integrated_v3.py gui
#
# 注意:
#   需要tkinter支持。如果提示不可用，请安装Python的tk支持:
#   - Ubuntu/Debian: sudo apt-get install python3-tk
#   - Fedora: sudo dnf install python3-tkinter
#   - macOS: 通常随Python自带
#   - Windows: 通常随Python自带

class DCDCDesignerGUI:
    """
    DCDC设计工具GUI类 - 业务逻辑和事件处理

    此类负责处理用户交互和业务逻辑：
    - 快速输入按钮的功能实现
    - 计算触发和结果处理
    - 系列选择状态的读取
    - 错误处理和提示

    与WinGUI类的关系:
        WinGUI负责"长什么样"（界面布局）
        DCDCDesignerGUI负责"做什么"（业务逻辑）

    使用方式:
        不直接使用，通过Win类间接使用
    """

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
    """
    窗口布局类 - 负责GUI界面控件的创建和布局

    此类使用tkinter创建所有界面元素：
    - 标签框架(LabelFrame): 分组区域
    - 标签(Label): 文字说明
    - 输入框(Entry): 用户输入
    - 按钮(Button): 触发操作
    - 复选框(Checkbutton): 选项开关
    - 画布(Canvas): 绘制示意图

    界面布局说明:
        主窗口(800x600)
        ├── 元器件设置区 (左上角)
        │   ├── 启用系列复选框 (E6/E12/E24/E96/自定义)
        │   └── 自定义电阻输入框
        ├── 计算参数设置区 (左侧)
        │   ├── VOUT输入 + 快速按钮 (1.2/1.8/3.3/5.0V)
        │   ├── VFB输入 + 快速按钮 (0.6/0.8/1.0V)
        │   └── 误差精度输入 + 快速按钮 (0.1%/1%/2%)
        ├── 参数示意区 (右上)
        │   └── RT/RB连接示意图
        ├── 拆解功能区 (右下)
        │   ├── 目标电阻值输入
        │   ├── 精度选择 (1%/2%/5%)
        │   └── 计算按钮
        └── 主按钮区 (底部)
            ├── 开始计算按钮
            └── 关于按钮

    与DCDCDesignerGUI类的关系:
        WinGUI负责"长什么样"（界面布局）
        DCDCDesignerGUI负责"做什么"（业务逻辑）

    注意:
        控件创建顺序很重要，后创建的控件会覆盖先创建的
        所有控件方法以双下划线开头(__tk_label_xxx)表示私有方法
    """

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
        
    def __tk_button_开始拆解计算(self, parent):
        btn = Button(parent, text="替代方案", takefocus=False)
        btn.place(x=130, y=175, width=130, height=50)
        return btn

class Win(WinGUI, DCDCDesignerGUI):
    """
    主窗口类 - 组合界面布局和业务逻辑

    此类通过多重继承组合WinGUI和DCDCDesignerGUI的功能:
    - WinGUI提供界面布局和控件
    - DCDCDesignerGUI提供业务逻辑和事件处理

    Python的MRO(方法解析顺序)确保正确调用父类方法。

    使用方式:
        win = Win()      # 创建窗口实例
        win.mainloop()   # 进入事件循环

    典型应用场景:
        这是GUI模式的入口类，通过run_gui()函数间接使用

    继承关系:
        Win(WinGUI, DCDCDesignerGUI)
        ├── WinGUI(tk.Tk)           # 界面布局
        └── DCDCDesignerGUI         # 业务逻辑

    注意:
        多重继承顺序很重要，WinGUI在前确保界面先创建
        这样DCDCDesignerGUI的__init__才能绑定事件到已存在的控件
    """
    def __init__(self):
        # 先初始化WinGUI，创建所有界面控件
        WinGUI.__init__(self)
        # 再初始化DCDCDesignerGUI，绑定事件处理
        DCDCDesignerGUI.__init__(self, self)


def run_gui():
    """
    启动GUI程序

    这是GUI模式的入口函数，创建主窗口并进入事件循环。

n    调用方式:
        命令行: python dcdc_integrated_v3.py gui
        代码: run_gui()

    使用示例:
        if __name__ == "__main__":
            run_gui()

    程序流程:
        1. 创建Win实例（初始化界面和逻辑）
        2. 调用mainloop()进入tkinter事件循环
        3. 等待用户交互（点击、输入等）
        4. 用户关闭窗口时退出

    依赖要求:
        需要tkinter支持。如果不可用会报错。

    注意:
        此函数会阻塞直到窗口关闭
        在交互式环境中可能需要使用多线程
    """
    win = Win()
    win.mainloop()


# ==============================================================================
# 程序入口点
# ==============================================================================
# 当脚本直接运行时执行main()函数
# 当作为模块导入时不执行（便于其他脚本调用本模块的函数）
#
# 使用方式:
#   直接运行: python dcdc_integrated_v3.py [命令]
#   作为模块: import dcdc_integrated_v3
#
# 典型应用场景:
#   1. 命令行工具: python dcdc_integrated_v3.py calc 3.3 0.6
#   2. 图形界面: python dcdc_integrated_v3.py gui
#   3. 脚本调用:
#      import dcdc_integrated_v3
#      results = dcdc_integrated_v3.calculate_dcdc_resistors(3.3, 0.6)
#
# ==============================================================================
if __name__ == "__main__":
    main()