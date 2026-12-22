# -*- coding: utf-8 -*-
"""
DCDC 电阻设计器 —— 统一算法核心 (Python)
==========================================

定位：本文件是全项目【唯一的 Python 算法真源】，逐函数移植自
      miniprogram/utils/calc.js（该实现与网页 V4 mobile 65KB、Flutter
      lib/logic/dcdc_core.dart 三方一致，含 4 处已验证修复）。

四端对照（改算法时四端必须同步，并跑 tests/compare.py 对拍）：
    Web   : web/index.html                     (内联 JS，函数名对应 camelCase)
    Mini  : miniprogram/utils/calc.js          (真源)
    Flutter: flutter_app/lib/logic/dcdc_core.dart  (Dart)
    Python: 本文件 dcdc_core.py                (snake_case)

单位约定（四端统一）：
    - 所有电阻单位 kΩ（ kilo-ohm ）
    - 所有电压单位 V
    - tolerance / precision 为「比例」，如 0.01 表示 1%；UI 层负责 % ↔ 比例换算

刻意设计（务必先读 docs/DESIGN_DECISIONS.md 再改）：
    - DCDC 误差排序为「零误差→正误差(过压)→负误差(欠压)」，欠压优先级最低
    - 负误差筛选下界固定 -1%（即使容差更小也接受轻微欠压）
    - 拆解排序按误差升序（不套用主程序的颗数/符号排序）
    - E6 分压基值不含 1.5，拆解用完整 E6（含 1.5）
"""

from itertools import combinations_with_replacement
from math import isfinite

# ============================================================================
# 一、电阻系列常量
#     命名与 miniprogram/utils/resistor.js 一一对应，便于跨端核对。
# ============================================================================
E6_BASE = [1.0, 2.2, 3.3, 4.7, 6.8]
"""DCDC 分压专用 E6 基值 (1~10)，刻意不含 1.5 —— 与三端一致，非遗漏。"""

E6_BASE_FULL = [1.0, 1.5, 2.2, 3.3, 4.7, 6.8]
"""元器件拆解用完整 E6 基值，含 1.5。"""

E12_BASE = [1.0, 1.2, 1.5, 1.8, 2.2, 2.7, 3.3, 3.9, 4.7, 5.6, 6.8, 8.2]
E24_BASE = [1.0, 1.1, 1.2, 1.3, 1.5, 1.6, 1.8, 2.0, 2.2, 2.4, 2.7, 3.0,
            3.3, 3.6, 3.9, 4.3, 4.7, 5.1, 5.6, 6.2, 6.8, 7.5, 8.2, 9.1]
E96_BASE = [1.0, 1.02, 1.05, 1.07, 1.1, 1.13, 1.15, 1.18, 1.21, 1.24, 1.27, 1.3,
            1.33, 1.37, 1.4, 1.43, 1.47, 1.5, 1.54, 1.58, 1.62, 1.65, 1.69, 1.74,
            1.78, 1.82, 1.87, 1.91, 1.96, 2.0, 2.05, 2.1, 2.15, 2.21, 2.26, 2.32,
            2.37, 2.43, 2.49, 2.55, 2.61, 2.67, 2.74, 2.8, 2.87, 2.94, 3.01, 3.09,
            3.16, 3.24, 3.32, 3.4, 3.48, 3.57, 3.65, 3.74, 3.83, 3.92, 4.02, 4.12,
            4.22, 4.32, 4.42, 4.53, 4.64, 4.75, 4.87, 4.99, 5.11, 5.23, 5.36, 5.49,
            5.62, 5.76, 5.9, 6.04, 6.19, 6.34, 6.49, 6.65, 6.81, 6.98, 7.15, 7.32,
            7.5, 7.68, 7.87, 8.06, 8.25, 8.45, 8.66, 8.87, 9.09, 9.31, 9.53, 9.76]

RB_VALUES = [4.7, 10, 22, 47, 100]
"""DCDC 下偏置 RB 的常用 5 值（默认口径，BOM 最简）。"""
COMMON_RESISTORS = [10, 47, 100]
"""排序时的"常用阻值"加分集合。"""
MULTIPLIERS = [1, 10, 100, 1000]
"""倍率，配合基值生成 1kΩ~1MΩ 电阻库。"""

RT_MIN, RT_MAX = 1.0, 1000.0
"""RT 候选与电阻库的上下限 (kΩ)。上限 1000 是刻意设计(漏电流/噪声)。"""
PARALLEL_MAX_RATIO = 200.0
"""并联两阻比值上限；超过则跳过（主程序口径，逆推小工具用 2000）。"""

# RB 取值模式：默认固定5值；扩展模式借鉴 K 比例工具的 RB 范围设计
RB_MODE_COMMON = "common"
RB_MODE_EXTENDED = "extended"
RB_EXTENDED_MIN, RB_EXTENDED_MAX = 4.0, 100.0
# 库存模式：RB/RT 从用户真实库存库取值（解决"结果少"的正解）
RB_MODE_INVENTORY = "inventory"


# ============================================================================
# 二、基础工具函数
# ============================================================================

def generate_res_array(base_values, max_k=RT_MAX):
    """按 基数 × 倍率 生成电阻序列并去重排序（等价 calc.js generateResArray）。

    Args:
        base_values: 1~10 区间的基础阻值列表
        max_k: 生成上限 (kΩ)，默认 RT_MAX
    Returns:
        升序去重的 float 列表
    """
    generated = set()
    for base_value in base_values:
        for multiplier in MULTIPLIERS:
            resistance_kohm = base_value * multiplier
            if 1.0 <= resistance_kohm <= max_k:
                generated.add(round(resistance_kohm * 100) / 100)
    return sorted(generated)


def generate_e6_resistors():
    """生成 DCDC 分压用 E6 候选（5 基值，不含 1.5）。"""
    return generate_res_array(E6_BASE)


def series_resistance(resistance_1, resistance_2):
    """两电阻串联值：R = R1 + R2。"""
    return resistance_1 + resistance_2


def parallel_resistance(resistance_1, resistance_2,
                        max_ratio=PARALLEL_MAX_RATIO):
    """两电阻并联值：R = R1·R2 / (R1+R2)。

    Returns:
        并联值 (kΩ)；任一阻为 0/非有限、或比值 > max_ratio 时返回 None。
    """
    if not resistance_1 or not resistance_2:
        return None
    if not (isfinite(resistance_1) and isfinite(resistance_2)):
        return None
    ratio = max(resistance_1, resistance_2) / min(resistance_1, resistance_2)
    if ratio > max_ratio:
        return None
    return (resistance_1 * resistance_2) / (resistance_1 + resistance_2)


def _round3(value):
    """四舍五入到 3 位小数，等价 JS parseFloat(x.toFixed(3))。"""
    return round(value + 1e-12, 3)


def parse_custom_resistors(text):
    """严格解析"自定义电阻"输入字符串（规格 3.4 确定性单位解析状态机）。

    支持：
      - 纯数字（无后缀）：直接作为 kΩ，如 "10" -> 10.0 kΩ
      - 单位后缀（换算至 kΩ）：
          'm'/'mΩ'  -> ×1e-6（毫欧），如 "500m" -> 0.0005
          'R'/'r'/'Ω' -> ×1e-3（欧），如 "470R"/"470Ω" -> 0.47
          'k'/'K'/'kΩ'/'KΩ' -> ×1（千欧），如 "10k" -> 10.0
          'M'/'MΩ'  -> ×1e3（兆欧），如 "1M" -> 1000.0
      - 丝印简写（单位字母置于小数点位置）：
          "4R7" -> 0.0047， "2K2" -> 2.2， "1M5" -> 1500.0

    仅接受正数、有限值；0 / 负数 / NaN / Infinity / 非法混合字符一律丢弃。
    重复输入去重但保留首次出现顺序。
    """
    import re
    if not text:
        return []

    SUFFIX = {
        "m": 1e-6, "mΩ": 1e-6,
        "r": 1e-3, "R": 1e-3, "Ω": 1e-3,
        "k": 1.0, "K": 1.0, "kΩ": 1.0, "KΩ": 1.0,
        "M": 1e3, "MΩ": 1e3,
    }
    SILK = {"R": 1e-3, "K": 1.0, "M": 1e3}

    def _parse_token(token):
        token = token.strip()
        if not token:
            return None
        # 丝印简写：数字+单位字母+数字，如 4R7 / 2K2 / 1M5
        silk = re.fullmatch(r'(\d+)([RKM])(\d+)', token)
        if silk:
            return float(silk.group(1) + '.' + silk.group(3)) * SILK[silk.group(2)]
        # 纯数字（无后缀）→ kΩ
        num = re.fullmatch(r'\d+(\.\d+)?', token)
        if num:
            return float(token)
        # 数字 + 单位后缀
        suf = re.fullmatch(r'(\d+(?:\.\d+)?)(mΩ|kΩ|MΩ|Ω|m|r|R|k|K|M)', token)
        if suf:
            return float(suf.group(1)) * SUFFIX[suf.group(2)]
        return None

    parsed = []
    seen = set()
    for token in str(text).split(','):
        value = _parse_token(token)
        if value is None:
            continue
        if value <= 0 or not isfinite(value):
            continue
        # round 到 6 位消除浮点噪声（470R 与 470Ω 都应归一为 0.47），再去重保留首现顺序
        value = round(value, 6)
        if value not in seen:
            seen.add(value)
            parsed.append(value)
    return parsed


# ============================================================================
# 三、DCDC 分压计算
# ============================================================================

def get_rt_candidates(custom_e6=None, inventory=None):
    """生成上偏置 RT 的候选集合：单颗 + 两颗串联 + 两颗并联。

    关键行为（已验证修复，勿回退）：
      - E6 始终参与，自定义值作为补充（旧 bug：自定义替换掉整个 E6）
      - 组合循环要求两阻均为正（杜绝 0/负值泄漏成伪解）
      - 每个候选限制在 [RT_MIN, RT_MAX] 区间

    Args:
        custom_e6: 自定义上偏置电阻列表 (kΩ)
        inventory: 库存库电阻列表 (kΩ)；给定时与 E6 合并作为单颗候选池，
                   使 100||82、27+82 等方案可命中（注意 82 在库存库里）
    """
    custom_e6 = custom_e6 or []
    resistor_pool = generate_e6_resistors() + [
        value for value in custom_e6 if value > 0 and isfinite(value)]
    if inventory:
        resistor_pool = resistor_pool + [
            value for value in inventory if 0 < value <= RT_MAX and isfinite(value)]

    candidates = []
    # 单颗
    for resistance in resistor_pool:
        if RT_MIN <= resistance <= RT_MAX:
            candidates.append({"rt": resistance, "method": "单颗",
                               "resistors": [resistance]})
    # 两颗组合（串联 + 并联）
    for resistance_1, resistance_2 in combinations_with_replacement(resistor_pool, 2):
        if resistance_1 <= 0 or resistance_2 <= 0:
            continue
        series_value = series_resistance(resistance_1, resistance_2)
        if RT_MIN <= series_value <= RT_MAX:
            candidates.append({"rt": series_value, "method": "串联",
                               "resistors": [resistance_1, resistance_2]})
        parallel_value = parallel_resistance(resistance_1, resistance_2)
        if parallel_value is not None and RT_MIN <= parallel_value <= RT_MAX:
            candidates.append({"rt": parallel_value, "method": "并联",
                               "resistors": [resistance_1, resistance_2]})

    # 去重：相同阻值 + 相同方式 + 相同用料 视为同一方案
    seen_keys = set()
    unique_candidates = []
    for candidate in candidates:
        key = (_round3(candidate["rt"]), candidate["method"],
               tuple(sorted(candidate["resistors"])))
        if key not in seen_keys:
            seen_keys.add(key)
            unique_candidates.append(candidate)
    return unique_candidates


def get_rb_values(mode=RB_MODE_COMMON, custom_rb=None, inventory=None):
    """返回下偏置 RB 的取值列表。

    mode:
        common    —— 固定 5 个常用值（默认，验证过的口径，BOM 最简）
        extended  —— E6 完整系列中落在 [4,100] 的值（候选更多）
        inventory —— 从用户真实库存库取值（解决"RB 范围限制导致结果少"的正解）
    custom_rb 显式给定时优先（仅保留正有限值）。
    """
    if custom_rb:
        return sorted({value for value in custom_rb if value > 0 and isfinite(value)})
    if mode == RB_MODE_INVENTORY and inventory:
        return sorted({value for value in inventory
                       if 0 < value <= RT_MAX and isfinite(value)})
    if mode == RB_MODE_EXTENDED:
        return sorted({value for value in generate_res_array(E6_BASE_FULL)
                       if RB_EXTENDED_MIN <= value <= RB_EXTENDED_MAX})
    return list(RB_VALUES)


def _dcdc_sort_key(result, prefer_parallel=False):
    """DCDC 结果排序键。

    默认（prefer_parallel=False，与三端 calc.js 一致，用于对拍）：
      颗数少 → 误差类型 → 误差绝对值 → 种类少 → 常用值

    prefer_parallel=True（GUI/CLI 默认，2024 历史需求 + 无伤优化工程逻辑）：
      颗数少 → 【并联组优先于串联组】→ 误差类型 → 误差绝对值 → 种类少 → 常用值

    【颗数为什么第一】一颗 RT + 一颗 RB 物理上用料最少，原理图/PCB 都不用改，
    元器件管理最方便——"减少工程改动成本"是整条排序链的主线（见 DESIGN_DECISIONS.md 第九节）。

    为什么并联优先：PCB 在 RT 上预留了并联小电容位，特殊情况下把电容
    换成第二颗电阻即可实现 RT 并联，**不改 PCB、无伤完成电路/BOM 优化**；
    串联通常要改板，成本高。故两颗方案中并联整体排在串联之前。

    误差类型：0=零误差，1=正误差(过压)，2=负误差(欠压)，欠压优先级最低。
    用户偏好：完全准确 > 轻微过压 > 较高过压 > 欠压。
    """
    error_mv = result["error_mv"]
    if abs(error_mv) < 0.001:
        error_type = 0
    elif error_mv > 0:
        error_type = 1
    else:
        error_type = 2
    # 强优先：并联/三并组(method_rank=0)整体排在串联组(=1)之前
    method_rank = 0 if (prefer_parallel and result["method"] in ("并联", "三并")) else 1
    return (result["resistor_count"],
            method_rank if prefer_parallel else 0,
            error_type,
            abs(result["error_percent"]), result["resistor_types"],
            -result["common_score"])


def calculate_dcdc_resistors(vout, vfb, tolerance=3.0, custom_e6=None,
                             rb_mode=RB_MODE_COMMON, custom_rb=None,
                             inventory=None, prefer_parallel=False):
    """DCDC 分压主入口（等价 calc.js calculateDCDCResistors）。

    公式：Vout = VFB × (1 + RT/RB)  →  k = Vout/VFB − 1  →  RT = k·RB

    Args:
        vout: 目标输出电压 (V)
        vfb:  芯片反馈参考电压 (V)，要求 0 < vfb < vout
        tolerance: 容差百分比上限；0 表示精确相等。
                   负误差筛选下界固定 -1%（刻意设计，见 DESIGN_DECISIONS）
        custom_e6: 自定义上偏置电阻列表 (kΩ)，与 E6 合并参与
        rb_mode:   RB 取值模式（get_rb_values）；inventory 模式下从库存库取 RB
        custom_rb: 自定义 RB 列表 (kΩ)，显式给定时优先
        inventory: 库存电阻库 (kΩ)（见 core/inventory.py）。
                   rb_mode='inventory' 时同时用于 RB 与 RT 候选，
                   可命中 100||82 / 27+82 等库存组合。
        prefer_parallel: True 时在误差相近处让并联优先（2024历史需求）；
                         默认 False 与三端 calc.js 完全一致（对拍用）。
    Returns:
        结果字典列表，已按 _dcdc_sort_key 排序；每项含：
        rt, rb, actual_vout, error_mv, error_percent, method,
        resistors, resistor_types, common_score, resistor_count
    """
    if vout <= 0 or vfb <= 0 or vfb >= vout:
        # 规格 3.4 / DC-03：物理不可达直接返回空结果，严禁抛异常或生成负阻值/NaN
        return []
    if tolerance < 0 or not isfinite(tolerance):
        raise ValueError("tolerance 必须为非负有限数")

    rt_candidates = get_rt_candidates(custom_e6, inventory=inventory)
    ideal_ratio = (vout / vfb) - 1
    rb_values = get_rb_values(rb_mode, custom_rb, inventory=inventory)
    # bug#6（2026-11-20 四端同步修复）：容差边界浮点噪声会把精确解拒之门外。
    # 例：0.6*(1+10/20)=0.8999999999999999 → ep=-1.2e-14 < 0，K=0.5 的教科书解
    # （10k 单颗）在 tolerance=0 时静默消失；ep=1.0000000000000195 > 1 同理。
    # EPS=1e-9 个百分点（1e-11 相对值）比网格相邻解的最小间隔小 8 个数量级，
    # 只吸收浮点噪声，绝不会引入伪解。四端（py/js/web/dart）必须同步此修复。
    _EP_EPS = 1e-9
    lower_bound = (0.0 if tolerance == 0 else -1.0) - _EP_EPS
    results = []

    for rb in rb_values:
        for candidate in rt_candidates:
            rt = candidate["rt"]
            actual_vout = vfb * (1.0 + rt / rb)
            error_mv = (actual_vout - vout) * 1000
            error_percent = ((actual_vout - vout) / vout) * 100
            if lower_bound <= error_percent <= tolerance + _EP_EPS:
                resistors = candidate["resistors"]
                results.append({
                    "rt": rt, "rb": rb, "actual_vout": actual_vout,
                    "error_mv": error_mv, "error_percent": error_percent,
                    "method": candidate["method"],
                    "resistors": list(resistors),
                    "resistor_types": len(set(resistors)),
                    "common_score": sum(1 for r in resistors if r in COMMON_RESISTORS),
                    "resistor_count": len(resistors),
                })
    results.sort(key=lambda r: _dcdc_sort_key(r, prefer_parallel))
    return results


# ============================================================================
# 四、元器件拆解
# ============================================================================

def disassemble_resistor(target, precision, e6=False, e12=False, e24=False,
                         e96=False, custom=None):
    """元器件拆解：把目标阻值拆成 单颗 / 串联 / 并联 组合。

    等价 calc.js disassembleResistorCalc（已把 DOM 勾选状态改为显式布尔参数）。

    Args:
        target: 目标阻值 (kΩ)，必须 > 0
        precision: 相对精度，0.01 = ±1%
        e6/e12/e24/e96: 是否启用对应系列；全 False 时回落完整 E6
        custom: 自定义阻值列表 (kΩ)，仅接受正有限值
    Returns:
        结果列表，按误差升序（刻意设计，不用主程序排序）；每项：
        resistors, total, method, error
    """
    if target <= 0 or not isfinite(target):
        raise ValueError("target 必须为正有限数")
    if precision < 0 or not isfinite(precision):
        raise ValueError("precision 必须为非负有限数")

    resistor_pool = set()
    if e6:
        resistor_pool.update(generate_res_array(E6_BASE_FULL))
    if e12:
        resistor_pool.update(generate_res_array(E12_BASE))
    if e24:
        resistor_pool.update(generate_res_array(E24_BASE))
    if e96:
        resistor_pool.update(generate_res_array(E96_BASE))
    if custom:
        resistor_pool.update(r for r in custom if r > 0 and isfinite(r))
    if not resistor_pool:
        resistor_pool.update(generate_res_array(E6_BASE_FULL))

    unique_resistors = sorted(resistor_pool)
    results = []
    seen_keys = set()

    # 单颗
    for resistance in unique_resistors:
        rounded = _round3(resistance)
        if rounded > 0:
            error = abs(rounded - target) / target
            if error <= precision:
                key = (rounded, "单个电阻")
                if key not in seen_keys:
                    seen_keys.add(key)
                    results.append({"resistors": [rounded], "total": rounded,
                                    "method": "单个电阻", "error": error})

    # 串联
    for resistance_1, resistance_2 in combinations_with_replacement(unique_resistors, 2):
        first, second = _round3(resistance_1), _round3(resistance_2)
        series_value = _round3(first + second)
        error = abs(series_value - target) / target
        if error <= precision:
            key = (min(first, second), max(first, second), "串联")
            if key not in seen_keys:
                seen_keys.add(key)
                results.append({"resistors": [first, second], "total": series_value,
                                "method": "串联", "error": error})

    # 并联（仅用 <=1000 的子集，避免大阻值并联失去意义）
    small_resistors = [r for r in unique_resistors if r <= RT_MAX]
    for resistance_1, resistance_2 in combinations_with_replacement(small_resistors, 2):
        if not resistance_1 or not resistance_2:
            continue
        parallel_value = parallel_resistance(resistance_1, resistance_2)
        if parallel_value is not None:
            rounded_parallel = _round3(parallel_value)
            error = abs(rounded_parallel - target) / target
            if error <= precision:
                key = (min(resistance_1, resistance_2),
                       max(resistance_1, resistance_2), "并联")
                if key not in seen_keys:
                    seen_keys.add(key)
                    results.append({"resistors": [resistance_1, resistance_2],
                                    "total": rounded_parallel,
                                    "method": "并联", "error": error})

    # 排序（规格 5.3 / QUIRK-012 + 同分决胜）：主序按误差升序；
    # 同分（误差差 < EPS_SORT_TIE_RELATIVE）时按 颗数 > 拓扑(单颗<并联<串联) > 归一化阻值 决胜，
    # 保证跨端顺序一致，且同分时并联优先于串联（FLT-03）。
    EPS_SORT_TIE_RELATIVE = 1e-8
    topo_rank = {"单个电阻": 0, "并联": 1, "串联": 2}
    def _dis_key(item):
        return (item["error"],
                len(item["resistors"]),
                topo_rank[item["method"]],
                tuple(sorted(item["resistors"])))
    results.sort(key=_dis_key)
    return results


# ============================================================================
# 五、K 比例设计 / 电阻逆推降本（整合自两个 HTML 小工具）
# ============================================================================

def find_k_ratio_resistors(k, precision=0.001, r2_min=RB_EXTENDED_MIN,
                           r2_max=RB_EXTENDED_MAX, r1_min=5.0, r1_max=1500.0,
                           multi_offset=True, strict_k=False,
                           r2_grid=None, r1_grid=None):
    """K 比例设计：给定 k = R1/R2，反推满足比例的电阻对。

    移植自 tools/k_ratio_calculator.html（原"分压比例计算工具.html"）。

    刻意设计（勿擅自"修正"）：原工具用不对称档位
        [k-0.01, k, k+0.01, k+0.02, k+0.03]
    并对每个档位判误差、输出实际达到的 k，意在给工程师多个接近目标的档位可选。
    默认 multi_offset=True 原样复刻；strict_k=True 为可选严格模式（非默认）。

    系列收紧（2026-11-20，可选增强，默认不影响跨端口径）：
        r2_grid: R2 候选网格（None = ARRAY24 默认口径）；
        r1_grid: R1 允许网格（None = 任意计算值默认口径；给定则 R1 必须命中网格，
                 实现"R1/R2 都只能用大宗料"的收紧——如传 E6 展开表）。
        单颗口径收紧统计：E24@1% 100% → E12@1% 57% → E6@1% 26%（需高级模式
        两颗串/并联组合兜底，见 solve_k_ratio_advanced 的 use_e6）。

    Args:
        k: 目标比例 (R1/R2)，必须 > 0
        precision: 相对精度，0.001 = 0.1%
        r2_min/r2_max: R2 (RB) 取值范围 (kΩ)，默认 4~100，从 E24 全集取值
        r1_min/r1_max: R1 (RA) 允许范围 (kΩ)
    Returns:
        列表，每项：r1, r2, k_actual, k_target, error, direct(能否单颗直接实现)
    """
    if k <= 0 or not isfinite(k):
        raise ValueError("k 必须为正有限数")
    try:
        from .inventory import ARRAY24
    except ImportError:
        from inventory import ARRAY24
    # 严格对齐用户原始"分压比例计算工具.html"的 find_k_resistors：
    # R2 从原始 array24 展开表取值（不是 E24_BASE 自行展开，避免多出 11/13/16 等值）
    full_e24 = list(ARRAY24)
    r2_source = list(r2_grid) if r2_grid else list(ARRAY24)
    r2_candidates = [r for r in r2_source if r2_min <= r <= r2_max]
    r1_grid_set = set(r1_grid) if r1_grid else None

    def _hit_grid(value):
        """网格命中判定（相对容差 1e-9，只吸收浮点噪声）。"""
        return any(abs(value - g) <= 1e-9 * max(1.0, abs(g)) for g in r1_grid_set)

    # 原工具的不对称多档位（负向 1 档，正向 3 档）
    k_targets = ([round(k - 0.01, 6), k, round(k + 0.01, 6),
                  round(k + 0.02, 6), round(k + 0.03, 6)]
                 if multi_offset else [k])

    results = []
    seen_keys = set()
    for target_k in k_targets:
        if target_k <= 0:
            continue
        for r2 in r2_candidates:
            r1 = round(r2 * target_k * 1000) / 1000
            if not (r1_min <= r1 <= r1_max):
                continue
            if r1_grid_set is not None and not _hit_grid(r1):
                continue
            actual_k = r1 / r2
            denominator = k if strict_k else target_k
            error = abs(actual_k - denominator) / denominator
            if error <= precision:
                key = (r1, r2, round(target_k, 6))
                if key in seen_keys:
                    continue
                seen_keys.add(key)
                results.append({"r1": r1, "r2": r2, "k_actual": actual_k,
                                "k_target": target_k, "error": error,
                                "direct": r1 in full_e24})
    results.sort(key=lambda item: (item["error"], item["r1"]))
    return results


def reverse_resistor(target, precision=0.01, series="E6"):
    """电阻逆推降本（QUIRK-015 已实施）：手动勾选系列，**不自动升级**。

    移植自 tools/resistor_calculator.html（原"Resistor_calculator3.html"）。
    已补齐同值两颗组合（原 HTML 的 j=i+1 会漏 10‖10=5 这类方案：
    电阻降本场景同值两颗极常见，判为 bug 而非刻意，故在 Python 实现补上）。

    QUIRK-015 / 规格 7.2：废除 series_order 自动回退；只用用户手动勾选的系列。
    series 支持多选，逗号分隔：'E6' / 'E6,E12' / 'E6,E12,E24'。
    并联比值上限 2000（逆推工具口径，QUIRK-009）。

    Args:
        target: 目标阻值 (kΩ)，必须 > 0
        precision: 相对精度，0.01 = ±1%
        series: 逗号分隔的系列字符串，如 'E6,E12,E24'，只用勾选项
    Returns:
        {"series": 命中的系列集合(列表) 或 None,
         "results": [ {resistors:[(value, series),...], value, method, series_tags}, ... ]}
        每颗电阻带 series 标签；无解时 series=None、results=[]。
    """
    if target <= 0 or not isfinite(target):
        raise ValueError("target 必须为正有限数")
    if precision < 0 or not isfinite(precision):
        raise ValueError("precision 必须为非负有限数")

    # 手动勾选系列解析（QUIRK-015：不自动升级）
    series_bases = {"E6": E6_BASE_FULL, "E12": E12_BASE, "E24": E24_BASE}
    requested = [s.strip().upper() for s in str(series).split(",") if s.strip()]
    if not requested:
        raise ValueError("请至少勾选一个系列（E6/E12/E24）")
    unknown = [s for s in requested if s not in series_bases]
    if unknown:
        raise ValueError(f"未知系列: {','.join(unknown)}")

    # 合并勾选系列生成候选池（每颗带来源标签）。
    # 用宽倍率（含 0.1，对齐原始 Resistor_calculator3.html 的 multipliers 含 0.1）
    # 以覆盖 0.1kΩ~1000kΩ 的降本场景（RV-02）；单颗上限仍 1000kΩ（QUIRK-010）。
    pool = []  # (阻值, series)
    seen = set()
    WIDE_MULTIPLIERS = [0.1, 1, 10, 100, 1000]
    for label in requested:
        for base in series_bases[label]:
            for m in WIDE_MULTIPLIERS:
                value = round(base * m, 3)
                if not (0.1 <= value <= 1000.0):
                    continue
                if value not in seen:
                    seen.add(value)
                    pool.append((value, label))

    found = []
    # 单颗
    for value, series_label in pool:
        rounded = _round3(value)
        if abs(rounded - target) / target <= precision:
            found.append({"resistors": [(rounded, series_label)],
                          "value": rounded, "method": "单个电阻",
                          "series_tags": [series_label]})
    # 两颗组合（同值允许；并联比值 2000）
    for i, (r1, s1) in enumerate(pool):
        for r2, s2 in pool[i:]:
            first, second = _round3(r1), _round3(r2)
            series_value = _round3(first + second)
            if abs(series_value - target) / target <= precision:
                found.append({"resistors": [(first, s1), (second, s2)],
                              "value": series_value, "method": "串联",
                              "series_tags": [s1, s2]})
            # QUIRK-009：逆推并联比值上限 2000（区别于主程序 200）
            parallel_value = parallel_resistance(first, second, max_ratio=2000.0)
            if parallel_value is not None and abs(_round3(parallel_value) - target) / target <= precision:
                found.append({"resistors": [(first, s1), (second, s2)],
                              "value": _round3(parallel_value), "method": "并联",
                              "series_tags": [s1, s2]})

    if not found:
        return {"series": None, "results": []}

    # 去重（按归一化阻值 + 方法）
    seen_keys = set()
    unique_found = []
    for item in found:
        key = (tuple(sorted(r for r, _ in item["resistors"])), item["method"])
        if key not in seen_keys:
            seen_keys.add(key)
            unique_found.append(item)

    # 排序（规格 7.3）：系列通用等级(全E6>含E12>含E24) > 颗数 > 误差 > 拓扑字典序
    series_rank = {"E6": 0, "E12": 1, "E24": 2}
    def max_series_rank(item):
        return max(series_rank[s] for s in item["series_tags"])
    def topo_rank(item):
        return {"单个电阻": 0, "并联": 1, "串联": 2}[item["method"]]
    unique_found.sort(key=lambda x: (
        max_series_rank(x),
        len(x["resistors"]),
        abs(x["value"] - target),
        topo_rank(x),
        tuple(sorted(r for r, _ in x["resistors"])),
    ))
    return {"series": requested, "results": unique_found}


# ============================================================================
# 六、K 比例高级求解（完整需求，见 docs/K_RATIO_REQUIREMENTS.md）
#     R1 与 R2 各自可由 1 颗 / 2 串 / 2 并 / 3 并 实现，按优先级渐进求解。
# ============================================================================

def build_resistor_combinations(available_values, forbidden=None,
                                allow_single=True, allow_series=True,
                                allow_parallel2=True, allow_parallel3=True):
    """由元件库生成阻值组合表：阻值 → [(实现方式, 用料列表, 颗数), ...]。

    组合类型（用户需求的元件数量约束）：
        单颗、两串、两并、三并（三并最多 3 颗）
    禁止元件在生成阶段过滤；用料按 available_values 顺序带优先级。
    """
    forbidden = set(forbidden or [])
    values = [v for v in dict.fromkeys(available_values)
              if v > 0 and isfinite(v) and v not in forbidden]
    table = {}

    def add(resistance_kohm, method, parts):
        # bug#7（2026-11-24）：必须用 _round3（四舍五入，+1e-12 偏置），
        # 与 JS Math.round 和 Dart (x*1000).round()/1000 对齐。裸 round(x,3)
        # 是银行家舍入（half-even），对 33‖47=19.3875 会得 19.387，与 JS 的
        # 19.388 分歧，导致 K 高级求解跨端结果集合不同。
        rounded = _round3(resistance_kohm)
        if rounded <= 0:
            return
        table.setdefault(rounded, []).append(
            {"method": method, "parts": list(parts), "count": len(parts)})

    if allow_single:
        for value in values:
            add(value, "单颗", [value])

    if allow_series:
        for i, first in enumerate(values):
            for second in values[i:]:
                add(first + second, "串联", [first, second])

    if allow_parallel2:
        for i, first in enumerate(values):
            for second in values[i:]:
                pv = parallel_resistance(first, second)
                if pv is not None:
                    add(pv, "并联", [first, second])

    if allow_parallel3:
        for i, first in enumerate(values):
            for j in range(i, len(values)):
                second = values[j]
                for k in range(j, len(values)):
                    third = values[k]
                    # 三并：1/(1/R1+1/R2+1/R3)
                    if first and second and third:
                        pv = 1.0 / (1.0 / first + 1.0 / second + 1.0 / third)
                        add(pv, "三并", [first, second, third])

    return table


def solve_k_ratio_advanced(target_k, tolerance=0.0,
                           user_values=None, forbidden=None,
                           use_e24=True, use_e96=False, use_e6=False,
                           r1_bounds=(5.0, 1500.0), r2_bounds=(4.0, 100.0),
                           max_parts=2,
                           r1_allow_series=True, r1_allow_parallel=True,
                           r2_allow_series=True, r2_allow_parallel=True,
                           max_results=200):
    """K 比例高级求解（对照 tools/k_ratio_calculator.html 原工具完整需求）。

    计算 k = R1/R2，R1、R2 各自可由 单颗/串联/并联/三并 实现。
    优先级（分越小越优先）：颗数少 > 用户数组位次 > E24 > E96 > 误差小。

    Args:
        target_k: 目标 k 值
        tolerance: 相对误差（0 = 精确匹配）
        user_values: 用户数组（前面的优先）；有值时自动启用
        forbidden: 禁止使用的元件清单（候选生成阶段过滤）
        use_e24/use_e96: 是否启用标准 E24 / E96 数组
        use_e6: 是否启用 E6 大宗料展开（2026-11-20 收紧需求：只用大宗料时
                关闭 use_e24/use_e96、仅开此项）
        r1_bounds/r2_bounds: R1/R2 取值上下限 (kΩ)
        max_parts: 元件数量约束（对应需求下拉，默认 2）：
                   1 = 只用单颗；2 = 单颗+两串+两并；3 = 再加三并
        r1_allow_series/parallel: R1 是否允许串联/并联（需求"R1计算方式"勾选）
        r2_allow_series/parallel: R2 是否允许串联/并联（需求"R2计算方式"勾选）
        max_results: 最多返回组数
    Returns:
        结果列表，每项含 r1/r2 的实现方式、实际 k、误差、综合优先级分。

    注：REQUEST 里"串联最多 1-2 颗、并联最多 2-3 颗"由 max_parts 控制：
        max_parts=2 时并联 2 颗；max_parts=3 时并联可达 3 颗。
        r*_allow_* 全 False 时等价于只允许单颗。
    """
    if target_k <= 0 or not isfinite(target_k):
        raise ValueError("target_k 必须为正有限数")
    if tolerance < 0 or not isfinite(tolerance):
        raise ValueError("tolerance 必须为非负有限数")
    if max_parts not in (1, 2, 3):
        raise ValueError("max_parts 只能是 1/2/3")

    try:
        from .inventory import ARRAY24, ARRAY96
    except ImportError:  # 直接把 core/ 加入 sys.path 的场景
        from inventory import ARRAY24, ARRAY96

    # 元件优先级序列：用户数组（最优先）→ E24 → E96
    forbidden_set = set(forbidden or [])
    user_values = [v for v in (user_values or []) if v > 0 and isfinite(v)
                   and v not in forbidden_set]
    e6_grid = generate_res_array(E6_BASE) if use_e6 else []
    pool = list(dict.fromkeys(user_values +
                              (ARRAY24 if use_e24 else []) +
                              (ARRAY96 if use_e96 else []) +
                              e6_grid))

    def priority(value):
        if value in user_values:
            return (0, user_values.index(value))
        if value in ARRAY24:
            return (1, ARRAY24.index(value))
        return (2, ARRAY96.index(value) if value in ARRAY96 else 999)

    # 依据 max_parts 与各自的 串/并 勾选，分别构建 R1 / R2 组合表。
    # 【延迟三并 / 渐进求解（规格 6.2、9.4，性能硬门槛 <2s）】
    #   先构建"单颗 + 两串 + 两并"求解；若已有解则直接返回，绝不展开三并。
    #   仅当该层级无解且 max_parts==3 时才追加三并重算，避免 O(N^3) 组合爆炸。
    allow_series = max_parts >= 2
    allow_parallel2 = max_parts >= 2

    def build_tables(with_parallel3):
        r1 = build_resistor_combinations(
            pool, forbidden_set,
            allow_single=True,
            allow_series=allow_series and r1_allow_series,
            allow_parallel2=allow_parallel2 and r1_allow_parallel,
            allow_parallel3=with_parallel3 and r1_allow_parallel)
        r2 = build_resistor_combinations(
            pool, forbidden_set,
            allow_single=True,
            allow_series=allow_series and r2_allow_series,
            allow_parallel2=allow_parallel2 and r2_allow_parallel,
            allow_parallel3=with_parallel3 and r2_allow_parallel)
        return r1, r2

    def solve(r1_table, r2_table):
        import bisect
        r1_values = sorted(r1_table.keys())
        found = []
        # bug#7（2026-11-24）：r2 遍历顺序必须显式数值升序，与 JS 端
        # Object.keys().map(Number) 的整数键强制升序行为对齐。否则 Python
        # dict 插入序（整数/非整数键分段）与 JS 数值升序不一致，导致并列项
        # 截断位置偏移（max_results=200 时结果集合都不同）。
        for r2_value in sorted(r2_table.keys()):
            if not (r2_bounds[0] <= r2_value <= r2_bounds[1]):
                continue
            r2_ways = r2_table[r2_value]
            target_r1 = target_k * r2_value
            lo = target_r1 * (1 - tolerance)
            hi = target_r1 * (1 + tolerance)
            start = bisect.bisect_left(r1_values, max(lo, r1_bounds[0]))
            end = bisect.bisect_right(r1_values, min(hi, r1_bounds[1]))
            for idx in range(start, end):
                r1_value = r1_values[idx]
                actual_k = r1_value / r2_value
                error = abs(actual_k - target_k) / target_k
                if error > tolerance:
                    continue
                for r1_way in r1_table[r1_value]:
                    for r2_way in r2_ways:
                        count = r1_way["count"] + r2_way["count"]
                        prio = (count,
                                min(priority(p) for p in r1_way["parts"]),
                                min(priority(p) for p in r2_way["parts"]),
                                error)
                        found.append({
                            "r1": r1_value, "r1_way": r1_way,
                            "r2": r2_value, "r2_way": r2_way,
                            "k_actual": actual_k, "error": error,
                            "priority": prio,
                        })
        return found

    # 第一层：不含三并（覆盖绝大多数场景，性能快）
    r1_table, r2_table = build_tables(with_parallel3=False)
    results = solve(r1_table, r2_table)
    # 渐进：仅当无解且允许三并时，才展开三并重算（延迟三并）
    if not results and max_parts >= 3:
        r1_table, r2_table = build_tables(with_parallel3=True)
        results = solve(r1_table, r2_table)

    results.sort(key=lambda x: x["priority"])
    return results[:max_results]
