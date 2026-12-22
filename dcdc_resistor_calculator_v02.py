"""
DCDC电源分压电阻计算函数 (V0.2) 硬件工程师
DCDC Power Supply Voltage Divider Resistor Calculator (V0.2)

设计思路/Design Concept:
- 电阻生成策略：基于E6系列基础值[1.0, 2.2, 3.3, 4.7, 6.8]，通过不同倍率生成完整电阻系列
- 组合计算：支持单颗电阻、串联和并联三种方式，满足不同场景需求
- 误差评估：精确计算输出电压误差，确保在允许范围内(-1%到3%)
- 智能排序：多维度排序策略，优先选择单颗电阻、误差小的组合
- 双语支持：提供中英文双语输出和导出功能

功能/Features:
- 计算DCDC电源的分压电阻RT组合 / Calculate voltage divider resistor RT combinations for DCDC power supplies
- RB使用固定序列值:[4.7, 10, 22, 47, 100]kΩ / RB uses fixed sequence values: [4.7, 10, 22, 47, 100]kΩ
- 支持多种目标输出电压(Vout):5V、3.3V、1.8V、1.2V、1.0V、0.9V / Support multiple target output voltages (Vout): 5V, 3.3V, 1.8V, 1.2V, 1.0V, 0.9V
- 支持多种反馈参考电压(VFB):0.6V、0.8V、1.0V、1.2V / Support multiple feedback reference voltages (VFB): 0.6V, 0.8V, 1.0V, 1.2V
- RT电阻:支持单颗电阻、串联和并联组合,范围1kΩ到1MΩ / RT resistors: support single resistor, series and parallel combinations, range 1kΩ to 1MΩ
- 电压输出允许误差:-1%到3% / Allowable output voltage error: -1% to 3%
- 排序规则:Vout零误差 > 正误差 > 负误差 / Sorting rules: Vout zero error > positive error > negative error
- 优先标准:RT使用电阻数量少(单颗优先) > Vout误差最小 > RT使用电阻种类少 > 常用电阻值 / Priority criteria: fewer RT resistors (single resistor priority) > minimum Vout error > fewer RT resistor types > common resistor values

使用指南/Usage Guide:
1. 直接运行脚本：自动测试所有预设的Vout/VFB组合
2. 函数调用：使用calculate_dcdc_resistors()计算电阻组合
3. 格式化输出：使用format_results()展示计算结果
4. 导出功能：使用export_results_to_txt()导出结果到TXT文件
5. 自定义电阻：通过custom_e6和custom_rb参数传入自定义电阻列表
"""


import itertools
import os
import unicodedata

# DCDC 分压专用 E6 基值（刻意不含 1.5，详见 docs/DESIGN_DECISIONS.md）/ DCDC E6 base (intentionally omits 1.5)
E6_BASE = [1.0, 2.2, 3.3, 4.7, 6.8]

# RB固定序列值 (kΩ) / RB fixed sequence values (kΩ)
RB_VALUES = [4.7, 10, 22, 47, 100]

# 常用电阻值 (kΩ),优先级较高 / Common resistor values (kΩ) with higher priority
COMMON_RESISTORS = [10, 47, 100]

# 组合方式双语映射 / Bilingual mapping for combination methods
METHOD_EN = {
    "单颗": "Single",
    "串联": "Series",
    "并联": "Parallel",
}

def _display_width(text):
    """计算字符串在等宽终端中的显示宽度（中文字符占2列）"""
    return sum(2 if unicodedata.east_asian_width(ch) in ("W", "F") else 1 for ch in str(text))

def _pad(text, width):
    """按终端显示宽度右补空格"""
    s = str(text)
    return s + " " * max(0, width - _display_width(s))

def format_number(num, decimal_places=3):
    """格式化数字，去掉无效小数点和末尾的0"""
    formatted = f"{num:.{decimal_places}f}"
    if '.' in formatted:
        formatted = formatted.rstrip('0').rstrip('.')
    return formatted if formatted != "-0" else "0"

# 生成E6系列电阻衍生值 (kΩ) / Generate E6 series resistor derivatives (kΩ)
def generate_e6_resistors(custom_e6=None):
    """
    生成E6系列电阻衍生值,范围1kΩ到1MΩ
    Generate E6 series resistor derivatives, range 1kΩ to 1MΩ
    
    参数/Parameters:
        custom_e6: 可选的自定义电阻值列表 (kΩ) / Optional custom resistor values list (kΩ)
    
    返回/Return:
        list: E6系列电阻衍生值列表 (kΩ) / E6 series resistor derivatives list (kΩ)
    """
    if custom_e6 is not None:
        return sorted(list(set(round(float(r), 3) for r in custom_e6 if r > 0)))

    resistors = []
    # 倍率:10^0到10^3,对应1kΩ到1MΩ / Multipliers: 10^0 to 10^3, corresponding to 1kΩ to 1MΩ
    multipliers = [10**i for i in range(4)]  # 0到3,对应1, 10, 100, 1000 / 0 to 3, corresponding to 1, 10, 100, 1000
    
    for base in E6_BASE:
        for multiplier in multipliers:
            resistor = base * multiplier
            # 修复浮点数精度问题，四舍五入到合适的小数位 / Fix floating-point precision issues, round to appropriate decimal places
            # 对于整数倍的情况，确保是浮点数格式 / For integer multiples, ensure float format
            if resistor == int(resistor):
                resistor = float(int(resistor))
            else:
                # 对于非整数，保留一位小数 / For non-integers, keep one decimal place
                resistor = round(resistor, 1)
            # 确保在1kΩ到1MΩ范围内 / Ensure within 1kΩ to 1MΩ range
            if 1 <= resistor <= 1000:
                resistors.append(resistor)
    
    # 去重并排序 / Remove duplicates and sort
    resistors = sorted(list(set(resistors)))
    return resistors

# 计算两个电阻的串联值 / Calculate series resistance of two resistors
def series_resistance(r1, r2):
    """
    计算两个电阻的串联值
    Calculate series resistance of two resistors
    
    参数/Parameters:
        r1: 第一个电阻值 (kΩ) / First resistor value (kΩ)
        r2: 第二个电阻值 (kΩ) / Second resistor value (kΩ)
    
    返回/Return:
        float: 串联后的电阻值 (kΩ) / Series resistance value (kΩ)
    """
    return r1 + r2

# 计算两个电阻的并联值 / Calculate parallel resistance of two resistors
def parallel_resistance(r1, r2):
    """
    计算两个电阻的并联值,并检查倍率限制
    Calculate parallel resistance of two resistors and check ratio limit
    
    参数/Parameters:
        r1: 第一个电阻值 (kΩ) / First resistor value (kΩ)
        r2: 第二个电阻值 (kΩ) / Second resistor value (kΩ)
    
    返回/Return:
        float: 并联后的电阻值 (kΩ),如果倍率超过200倍则返回None
               Parallel resistance value (kΩ), returns None if ratio exceeds 200x
    """
    # 检查有效性和倍率限制 / Check validity and ratio limit
    if r1 <= 0 or r2 <= 0:
        return None
    
    ratio = max(r1, r2) / min(r1, r2)
    if ratio > 200:
        return None
    
    return (r1 * r2) / (r1 + r2)

# 生成RT候选值 / Generate RT candidate values
def generate_rt_candidates(custom_e6=None):
    """
    生成RT候选值,包括单颗电阻、串联和并联组合
    Generate RT candidate values, including single resistor, series and parallel combinations
    
    参数/Parameters:
        custom_e6: 可选的自定义电阻值列表 (kΩ) / Optional custom resistor values list (kΩ)
    
    返回/Return:
        list: RT候选值列表,每个元素为 (rt_value, method, resistors)
              其中method为"单颗"、"串联"或"并联",resistors为使用的原始电阻值列表
              RT candidate values list, each element is (rt_value, method, resistors)
              where method is "单颗", "串联" or "并联", resistors is the list of original resistor values used
    """
    e6_resistors = generate_e6_resistors(custom_e6)
    candidates = []
    
    # 添加单颗电阻 / Add single resistors
    for r in e6_resistors:
        if 1 <= r <= 1000:  # 确保在1kΩ到1MΩ范围内 / Ensure within 1kΩ to 1MΩ range
            candidates.append((r, "单颗", [r]))
    
    # 生成所有可能的电阻对 / Generate all possible resistor pairs
    for r1, r2 in itertools.combinations_with_replacement(e6_resistors, 2):
        # 计算串联值 / Calculate series value
        series_val = series_resistance(r1, r2)
        if 1 <= series_val <= 1000:  # 确保在1kΩ到1MΩ范围内 / Ensure within 1kΩ to 1MΩ range
            candidates.append((series_val, "串联", [r1, r2]))
        
        # 计算并联值 / Calculate parallel value
        parallel_val = parallel_resistance(r1, r2)
        if parallel_val is not None and 1 <= parallel_val <= 1000:
            candidates.append((parallel_val, "并联", [r1, r2]))
    
    # 去重,保留唯一的RT值和组合方式 / Remove duplicates, keep unique RT values and combination methods
    unique_candidates = []
    seen = set()
    for candidate in candidates:
        rt_val, method, resistors = candidate
        # 对电阻值排序,确保相同电阻组合的不同顺序被视为同一组合 / Sort resistor values to ensure different orders of the same combination are considered the same
        sorted_resistors = sorted(resistors)
        key = (round(rt_val, 3), method, tuple(sorted_resistors))
        if key not in seen:
            seen.add(key)
            unique_candidates.append(candidate)
    
    return unique_candidates

# 计算理想k值 / Calculate ideal k value
def calculate_ideal_k(vout, vfb):
    """
    计算理想k值,k = RT/RB
    Calculate ideal k value, k = RT/RB
    
    参数/Parameters:
        vout: 目标输出电压 (V) / Target output voltage (V)
        vfb: 反馈参考电压 (V) / Feedback reference voltage (V)
    
    返回/Return:
        float: 理想k值 / Ideal k value
    """
    if vfb <= 0:
        raise ValueError("反馈参考电压 VFB 必须大于 0 / VFB must be greater than 0")
    if vout <= 0:
        raise ValueError("目标输出电压 Vout 必须大于 0 / Vout must be greater than 0")
    return (vout / vfb) - 1

# 计算实际输出电压 / Calculate actual output voltage
def calculate_actual_vout(vfb, rt, rb):
    """
    计算实际输出电压
    Calculate actual output voltage
    
    参数/Parameters:
        vfb: 反馈参考电压 (V) / Feedback reference voltage (V)
        rt: RT电阻值 (kΩ) / RT resistor value (kΩ)
        rb: RB电阻值 (kΩ) / RB resistor value (kΩ)
    
    返回/Return:
        float: 实际输出电压 (V) / Actual output voltage (V)
    """
    if rb <= 0:
        raise ValueError("RB 电阻值必须大于 0 / RB must be greater than 0")
    return vfb * (1 + rt / rb)

# 计算电压误差 / Calculate voltage error
def calculate_voltage_error(actual_vout, target_vout):
    """
    计算电压误差
    Calculate voltage error
    
    参数/Parameters:
        actual_vout: 实际输出电压 (V) / Actual output voltage (V)
        target_vout: 目标输出电压 (V) / Target output voltage (V)
    
    返回/Return:
        tuple: (误差值 (mV), 误差百分比 (%)) / (Error value (mV), Error percentage (%))
    """
    if target_vout <= 0:
        raise ValueError("目标输出电压 Vout 必须大于 0 / Vout must be greater than 0")
    error = actual_vout - target_vout
    error_mv = error * 1000
    error_percent = (error / target_vout) * 100
    return error_mv, error_percent

# 检查误差是否在允许范围内 / Check if error is within acceptable range
def is_error_acceptable(error_percent):
    """
    检查误差是否在允许范围内 (-1%到3%)
    Check if error is within acceptable range (-1% to 3%)
    
    参数/Parameters:
        error_percent: 误差百分比 (%) / Error percentage (%)
    
    返回/Return:
        bool: 是否在允许范围内 / Whether it is within acceptable range
    """
    return -1 <= error_percent <= 3

# 计算电阻种类数 / Calculate number of resistor types
def count_resistor_types(resistors):
    """
    计算使用的电阻种类数
    Calculate number of resistor types used
    
    参数/Parameters:
        resistors: 电阻值列表 / List of resistor values
    
    返回/Return:
        int: 电阻种类数 / Number of resistor types
    """
    return len(set(resistors))

# 计算电阻常用程度得分 / Calculate resistor commonness score
def calculate_common_score(resistors):
    """
    计算电阻常用程度得分,常用电阻值得分更高
    Calculate resistor commonness score, common resistor values get higher scores
    
    参数/Parameters:
        resistors: 电阻值列表 / List of resistor values
    
    返回/Return:
        int: 常用程度得分 / Commonness score
    """
    score = 0
    for r in resistors:
        if r in COMMON_RESISTORS:
            score += 1
    return score

# 排序键函数 / Sort key function
def get_sort_key(result):
    """
    计算结果排序键
    排序规则:Vout零误差 > 正误差 > 负误差
    优先标准:RT使用电阻数量少(单颗优先) > Vout误差最小 > RT使用电阻种类少 > 常用电阻值
    Calculate result sort key
    Sorting rules: Vout zero error > positive error > negative error
    Priority criteria: fewer RT resistors (single resistor priority) > minimum Vout error > fewer RT resistor types > common resistor values
    
    参数/Parameters:
        result: 结果字典 / Result dictionary
    
    返回/Return:
        tuple: 排序键 / Sort key
    """
    error_mv = result['error_mv']
    error_percent = result['error_percent']
    resistor_types = result['rt_resistor_types']
    common_score = result['rt_common_score']
    
    # 计算电阻数量 / Calculate number of resistors
    resistor_count = len(result['rt_resistors'])
    
    # 误差类型:0表示零误差,1表示正误差,2表示负误差 / Error type: 0 for zero error, 1 for positive error, 2 for negative error
    if abs(error_mv) < 1e-6:
        error_type = 0
    elif error_mv > 0:
        error_type = 1
    else:
        error_type = 2
    
    # 排序键:(电阻数量, 误差类型, 误差绝对值(消除浮点噪声), 电阻种类数, -常用程度得分)
    # Sort key: (number of resistors, error type, rounded abs error, number of resistor types, -commonness score)
    return (resistor_count, error_type, round(abs(error_percent), 9), resistor_types, -common_score)

# 主计算函数 / Main calculation function
def calculate_dcdc_resistors(vout, vfb, custom_e6=None, custom_rb=None):
    """
    计算DCDC电源的分压电阻RT和RB
    Calculate voltage divider resistors RT and RB for DCDC power supply
    
    参数/Parameters:
        vout: 目标输出电压 (V) / Target output voltage (V)
        vfb: 反馈参考电压 (V) / Feedback reference voltage (V)
        custom_e6: 自定义E6系列电阻值列表(可选) / Custom E6 series resistor values list (optional)
        custom_rb: 自定义RB电阻值列表(可选) / Custom RB resistor values list (optional)
    
    返回/Return:
        list: 包含RT、RB、实际Vout、误差、电阻组合方式等信息的字典列表
              List of dictionaries containing RT, RB, actual Vout, error, resistor combination method, etc.
    """
    # 参数校验 / Input validation
    calculate_ideal_k(vout, vfb)
    if vout < vfb:
        return []

    # 使用自定义RB值或默认值 / Use custom RB values or default values
    rb_values = [r for r in (custom_rb if custom_rb else RB_VALUES) if r > 0]
    if not rb_values:
        return []
    
    # 生成RT候选值 / Generate RT candidate values
    rt_candidates = generate_rt_candidates(custom_e6)
    
    # 存储所有符合要求的结果 / Store all qualified results
    results = []
    
    # 遍历所有RB值 / Iterate through all RB values
    for rb in rb_values:
        # 遍历所有RT候选值 / Iterate through all RT candidate values
        for rt, method, resistors in rt_candidates:
            # 计算实际输出电压 / Calculate actual output voltage
            actual_vout = calculate_actual_vout(vfb, rt, rb)
            
            # 计算误差 / Calculate error
            error_mv, error_percent = calculate_voltage_error(actual_vout, vout)
            
            # 检查误差是否在允许范围内 / Check if error is within acceptable range
            if is_error_acceptable(error_percent):
                # 计算电阻种类数 / Calculate number of resistor types
                resistor_types = count_resistor_types(resistors)
                
                # 计算常用程度得分 / Calculate commonness score
                common_score = calculate_common_score(resistors)
                
                # 添加结果 / Add result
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
    
    # 排序结果 / Sort results
    results.sort(key=get_sort_key)
    
    return results

# 格式化输出结果 / Format output results
def format_results(results, vout, vfb):
    """
    格式化输出结果（中英文双语）
    Format output results (bilingual Chinese/English)
    
    参数/Parameters:
        results: 结果列表 / List of results
        vout: 目标输出电压 (V) / Target output voltage (V)
        vfb: 反馈参考电压 (V) / Feedback reference voltage (V)
    """
    print(f"\n=== DCDC分压电阻计算结果 (Vout={vout}V, VFB={vfb}V) ===")
    print(f"=== DCDC Voltage Divider Resistor Calculation Results (Vout={vout}V, VFB={vfb}V) ===")
    print("排序规则：Vout零误差 > 正误差 > 负误差")
    print("Sorting rules: Vout zero error > positive error > negative error")
    print("优先标准：RT使用电阻数量少(单颗优先) > Vout误差最小 > RT使用电阻种类少 > 常用电阻值")
    print("Priority criteria: fewer RT resistors (single resistor priority) > minimum Vout error > fewer RT resistor types > common resistor values")
    print("-" * 108)
    
    # 输出精简版制表格式（按终端显示宽度对齐）/ Output compact tabular format (CJK width aware)
    print(
        f"{_pad('序号', 6)} {_pad('实际Vout(V)', 13)} {_pad('误差(mV)', 10)} "
        f"{_pad('RT(kΩ)', 10)} {_pad('使用电阻(kΩ)', 16)} {_pad('组合方式', 10)} "
        f"{_pad('误差(%)', 10)} {_pad('RB(kΩ)', 8)}"
    )
    print(
        f"{_pad('No.', 6)} {_pad('Actual Vout', 13)} {_pad('Error(mV)', 10)} "
        f"{_pad('RT(kΩ)', 10)} {_pad('Resistors(kΩ)', 16)} {_pad('Method', 10)} "
        f"{_pad('Error(%)', 10)} {_pad('RB(kΩ)', 8)}"
    )
    print("-" * 108)
    
    for i, result in enumerate(results, 1):
        rt = result['rt']
        rb = result['rb']
        actual_vout = result['actual_vout']
        error_mv = result['error_mv']
        error_percent = result['error_percent']
        method = result['rt_method']
        method_en = METHOD_EN.get(method, method)
        resistors = result['rt_resistors']
        
        formatted_resistors = [format_number(r, 3) for r in resistors]
        resistor_str = ", ".join(formatted_resistors)
        formatted_rt = format_number(rt, 3)
        formatted_vout = format_number(actual_vout, 3)
        
        print(
            f"{_pad(i, 6)} {_pad(formatted_vout, 13)} {_pad(f'{error_mv:+.1f}', 10)} "
            f"{_pad(formatted_rt, 10)} {_pad(resistor_str, 16)} {_pad(f'{method}/{method_en}', 10)} "
            f"{_pad(f'{error_percent:+.2f}', 10)} {_pad(format_number(rb, 3), 8)}"
        )
    
    print("-" * 108)
    print(f"共找到 {len(results)} 组符合要求的结果")
    print(f"Found {len(results)} qualified results")
    print()
    
    # 输出详细格式 / Output detailed format
    print("=" * 108)
    for i, result in enumerate(results, 1):
        rt = result['rt']
        rb = result['rb']
        actual_vout = result['actual_vout']
        error_percent = result['error_percent']
        method = result['rt_method']
        method_en = METHOD_EN.get(method, method)
        resistors = result['rt_resistors']
        
        formatted_vout = format_number(actual_vout, 3)
        formatted_rt = format_number(rt, 3)
        formatted_rb = format_number(rb, 3)
        formatted_resistors = [format_number(r, 3) for r in resistors]
        resistor_str = " 和 ".join(formatted_resistors)
        resistor_str_en = " and ".join(formatted_resistors)
        
        print(f"-->第[{i}]组结果: 输出{formatted_vout} V, 误差 {error_percent:+.2f}%，RT={formatted_rt} kΩ, RT由 {resistor_str} {method}得到, RB={formatted_rb} kΩ")
        print(f"-->Result [{i}]: Output {formatted_vout} V, Error {error_percent:+.2f}%, RT={formatted_rt} kΩ, RT obtained by {resistor_str_en} ({method_en}), RB={formatted_rb} kΩ")
    
    print("=" * 108)

# 导出结果到txt文件 / Export results to txt file
def export_results_to_txt(results, vout, vfb, output_dir="."):
    """
    导出结果到txt文件（中英文双语）
    Export results to txt file (bilingual Chinese/English)
    
    参数/Parameters:
        results: 结果列表 / List of results
        vout: 目标输出电压 (V) / Target output voltage (V)
        vfb: 反馈参考电压 (V) / Feedback reference voltage (V)
        output_dir: 输出目录 / Output directory (default: ".")
    """
    os.makedirs(output_dir, exist_ok=True)
    filename = os.path.join(output_dir, f"dcdc_results_vout{vout}_vfb{vfb}.txt")
    
    with open(filename, 'w', encoding='utf-8') as f:
        f.write(f"=== DCDC分压电阻计算结果 (Vout={vout}V, VFB={vfb}V) ===\n")
        f.write(f"=== DCDC Voltage Divider Resistor Calculation Results (Vout={vout}V, VFB={vfb}V) ===\n")
        f.write("排序规则：Vout零误差 > 正误差 > 负误差\n")
        f.write("Sorting rules: Vout zero error > positive error > negative error\n")
        f.write("优先标准：RT使用电阻数量少(单颗优先) > Vout误差最小 > RT使用电阻种类少 > 常用电阻值\n")
        f.write("Priority criteria: fewer RT resistors (single resistor priority) > minimum Vout error > fewer RT resistor types > common resistor values\n")
        f.write("-" * 112 + "\n")
        f.write(
            f"{_pad('序号', 6)} {_pad('实际Vout(V)', 13)} {_pad('误差(mV)', 10)} "
            f"{_pad('RT(kΩ)', 10)} {_pad('使用的E6电阻(kΩ)', 20)} {_pad('组合方式', 14)} "
            f"{_pad('误差(%)', 10)} {_pad('RB(kΩ)', 8)}\n"
        )
        f.write(
            f"{_pad('No.', 6)} {_pad('Actual Vout', 13)} {_pad('Error(mV)', 10)} "
            f"{_pad('RT(kΩ)', 10)} {_pad('E6 Resistors(kΩ)', 20)} {_pad('Method', 14)} "
            f"{_pad('Error(%)', 10)} {_pad('RB(kΩ)', 8)}\n"
        )
        f.write("-" * 112 + "\n")
        
        for i, result in enumerate(results, 1):
            rt = result['rt']
            rb = result['rb']
            actual_vout = result['actual_vout']
            error_mv = result['error_mv']
            error_percent = result['error_percent']
            method = result['rt_method']
            method_en = METHOD_EN.get(method, method)
            resistors = result['rt_resistors']
            
            formatted_resistors = [format_number(r, 3) for r in resistors]
            resistor_str = ", ".join(formatted_resistors)
            formatted_rt = format_number(rt, 3)
            formatted_vout = format_number(actual_vout, 3)
            
            f.write(
                f"{_pad(i, 6)} {_pad(formatted_vout, 13)} {_pad(f'{error_mv:+.1f}', 10)} "
                f"{_pad(formatted_rt, 10)} {_pad(resistor_str, 20)} {_pad(f'{method}/{method_en}', 14)} "
                f"{_pad(f'{error_percent:+.2f}', 10)} {_pad(format_number(rb, 3), 8)}\n"
            )
        
        f.write("-" * 112 + "\n")
        f.write(f"共找到 {len(results)} 组符合要求的结果\n")
        f.write(f"Found {len(results)} qualified results\n\n")
        
        f.write("=" * 112 + "\n")
        for i, result in enumerate(results, 1):
            rt = result['rt']
            rb = result['rb']
            actual_vout = result['actual_vout']
            error_percent = result['error_percent']
            method = result['rt_method']
            method_en = METHOD_EN.get(method, method)
            resistors = result['rt_resistors']
            
            formatted_vout = format_number(actual_vout, 3)
            formatted_rt = format_number(rt, 3)
            formatted_rb = format_number(rb, 3)
            formatted_resistors = [format_number(r, 3) for r in resistors]
            resistor_str = " 和 ".join(formatted_resistors)
            resistor_str_en = " and ".join(formatted_resistors)
            
            f.write(f"-->第[{i}]组结果: 输出{formatted_vout} V, 误差 {error_percent:+.2f}%，RT={formatted_rt} kΩ, RT由 {resistor_str} {method}得到, RB={formatted_rb} kΩ\n")
            f.write(f"-->Result [{i}]: Output {formatted_vout} V, Error {error_percent:+.2f}%, RT={formatted_rt} kΩ, RT obtained by {resistor_str_en} ({method_en}), RB={formatted_rb} kΩ\n\n")
        
        f.write("=" * 112 + "\n")
    
    print(f"结果已导出到文件: {filename}")
    print(f"Results exported to file: {filename}")
    return filename

# 示例调用 / Example usage
def example_usage(output_dir="."):
    """
    示例调用，测试预设的Vout/VFB组合并导出结果
    Example usage: test preset Vout/VFB combinations and export results
    """
    vout_values = [5.0, 3.3, 1.8, 1.2, 1.0, 0.9]
    vfb_values = [0.6, 0.8, 1.0, 1.2]
    
    for vout in vout_values:
        for vfb in vfb_values:
            print(f"\n\n测试/Test: Vout={vout}V, VFB={vfb}V")
            results = calculate_dcdc_resistors(vout, vfb)
            format_results(results, vout, vfb)
            if results:
                export_results_to_txt(results, vout, vfb, output_dir=output_dir)

# 主函数 / Main function
if __name__ == "__main__":
    print("DCDC电源分压电阻计算函数 (V0.2)")
    print("DCDC Power Supply Voltage Divider Resistor Calculator (V0.2)")
    print("=" * 80)
    print("功能：计算DCDC电源的分压电阻RT组合")
    print("Function: Calculate voltage divider resistor RT combinations for DCDC power supplies")
    print("RB使用固定序列值：[4.7, 10, 22, 47, 100]kΩ")
    print("RB uses fixed sequence values: [4.7, 10, 22, 47, 100]kΩ")
    print("RT电阻：支持单颗电阻、串联和并联组合")
    print("RT resistors: support single resistor, series and parallel combinations")
    print("电压输出允许误差：-1%到3%")
    print("Allowable output voltage error: -1% to 3%")
    print("=" * 80)
    
    # 运行示例 / Run example
    example_usage()
