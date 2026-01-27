"""
DCDC电源分压电阻计算函数 (V0.1)

功能:
- 计算DCDC电源的分压电阻RT组合
- RB使用固定序列值:[4.7, 10, 22, 47, 100]kΩ
- 支持多种目标输出电压(Vout):5V、3.3V、1.8V、1.2V、1.0V、0.9V
- 支持多种反馈参考电压(VFB):0.6V、0.8V、1.0V、1.2V
- RT电阻:通过任意两颗E6及其衍生值组合(串联或并联),范围1kΩ到1MΩ
- 电压输出允许误差:-1%到3%
- 排序规则:Vout零误差 > 正误差 > 负误差
- 优先标准:RT使用电阻种类少 > Vout误差最小 > 常用电阻值(如10k, 47k, 100k)
"""

import itertools

# 基础E6值
E6_BASE = [1.0, 2.2, 3.3, 4.7, 6.8]

# RB固定序列值 (kΩ)
#RB_VALUES = [4.7, 10, 22, 47, 100]
RB_VALUES = [4.7, 10, 47, 100]

# 常用电阻值 (kΩ),优先级较高
COMMON_RESISTORS = [10, 47, 100]

# 生成E6系列电阻衍生值 (kΩ)
def generate_e6_resistors():
    """
    生成E6系列电阻衍生值,范围1kΩ到1MΩ
    
    返回:
        list: E6系列电阻衍生值列表 (kΩ)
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

# 计算两个电阻的串联值
def series_resistance(r1, r2):
    """
    计算两个电阻的串联值
    
    参数:
        r1: 第一个电阻值 (kΩ)
        r2: 第二个电阻值 (kΩ)
    
    返回:
        float: 串联后的电阻值 (kΩ)
    """
    return r1 + r2

# 计算两个电阻的并联值
def parallel_resistance(r1, r2):
    """
    计算两个电阻的并联值,并检查倍率限制
    
    参数:
        r1: 第一个电阻值 (kΩ)
        r2: 第二个电阻值 (kΩ)
    
    返回:
        float: 并联后的电阻值 (kΩ),如果倍率超过200倍则返回None
    """
    # 检查倍率限制
    if r1 == 0 or r2 == 0:
        return None
    
    ratio = max(r1, r2) / min(r1, r2)
    if ratio > 200:
        return None
    
    return (r1 * r2) / (r1 + r2)

# 生成RT候选值
def generate_rt_candidates():
    """
    生成RT候选值,包括单颗电阻、串联和并联组合
    
    返回:
        list: RT候选值列表,每个元素为 (rt_value, method, resistors)
              其中method为"单颗"、"串联"或"并联",resistors为使用的原始电阻值列表
    """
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
    
    # 去重,保留唯一的RT值和组合方式
    unique_candidates = []
    seen = set()
    for candidate in candidates:
        rt_val, method, resistors = candidate
        # 对电阻值排序,确保相同电阻组合的不同顺序被视为同一组合
        sorted_resistors = sorted(resistors)
        key = (round(rt_val, 3), method, tuple(sorted_resistors))
        if key not in seen:
            seen.add(key)
            unique_candidates.append(candidate)
    
    return unique_candidates

# 计算理想k值
def calculate_ideal_k(vout, vfb):
    """
    计算理想k值,k = RT/RB
    
    参数:
        vout: 目标输出电压 (V)
        vfb: 反馈参考电压 (V)
    
    返回:
        float: 理想k值
    """
    return (vout / vfb) - 1

# 计算实际输出电压
def calculate_actual_vout(vfb, rt, rb):
    """
    计算实际输出电压
    
    参数:
        vfb: 反馈参考电压 (V)
        rt: RT电阻值 (kΩ)
        rb: RB电阻值 (kΩ)
    
    返回:
        float: 实际输出电压 (V)
    """
    return vfb * (1 + rt / rb)

# 计算电压误差
def calculate_voltage_error(actual_vout, target_vout):
    """
    计算电压误差
    
    参数:
        actual_vout: 实际输出电压 (V)
        target_vout: 目标输出电压 (V)
    
    返回:
        tuple: (误差值 (mV), 误差百分比 (%))
    """
    error = actual_vout - target_vout
    error_mv = error * 1000
    error_percent = (error / target_vout) * 100
    return error_mv, error_percent

# 检查误差是否在允许范围内
def is_error_acceptable(error_percent):
    """
    检查误差是否在允许范围内 (-1%到3%)
    
    参数:
        error_percent: 误差百分比 (%)
    
    返回:
        bool: 是否在允许范围内
    """
    return -1 <= error_percent <= 3

# 计算电阻种类数
def count_resistor_types(resistors):
    """
    计算使用的电阻种类数
    
    参数:
        resistors: 电阻值列表
    
    返回:
        int: 电阻种类数
    """
    return len(set(resistors))

# 计算电阻常用程度得分
def calculate_common_score(resistors):
    """
    计算电阻常用程度得分,常用电阻值得分更高
    
    参数:
        resistors: 电阻值列表
    
    返回:
        int: 常用程度得分
    """
    score = 0
    for r in resistors:
        if r in COMMON_RESISTORS:
            score += 1
    return score

# 排序键函数
def get_sort_key(result):
    """
    计算结果排序键
    排序规则:Vout零误差 > 正误差 > 负误差
    优先标准:RT使用电阻数量少(单颗优先) > Vout误差最小 > RT使用电阻种类少 > 常用电阻值
    
    参数:
        result: 结果字典
    
    返回:
        tuple: 排序键
    """
    error_mv = result['error_mv']
    error_percent = result['error_percent']
    resistor_types = result['rt_resistor_types']
    common_score = result['rt_common_score']
    
    # 计算电阻数量
    resistor_count = len(result['rt_resistors'])
    
    # 误差类型:0表示零误差,1表示正误差,2表示负误差
    if abs(error_mv) < 1e-6:
        error_type = 0
    elif error_mv > 0:
        error_type = 1
    else:
        error_type = 2
    
    # 排序键:(电阻数量, 误差类型, 误差绝对值, 电阻种类数, -常用程度得分)
    # 电阻数量越少越好(单颗优先),误差类型越小越好,误差绝对值越小越好,电阻种类数越少越好,常用程度得分越高越好
    return (resistor_count, error_type, abs(error_percent), resistor_types, -common_score)

# 主计算函数
def calculate_dcdc_resistors(vout, vfb, custom_e6=None, custom_rb=None):
    """
    计算DCDC电源的分压电阻RT和RB
    
    参数:
        vout: 目标输出电压 (V)
        vfb: 反馈参考电压 (V)
        custom_e6: 自定义E6系列电阻值列表(可选)
        custom_rb: 自定义RB电阻值列表(可选)
    
    返回:
        list: 包含RT、RB、实际Vout、误差、电阻组合方式等信息的字典列表
    """
    # 使用自定义RB值或默认值
    rb_values = custom_rb if custom_rb else RB_VALUES
    
    # 生成RT候选值
    rt_candidates = generate_rt_candidates()
    
    # 计算理想k值
    ideal_k = calculate_ideal_k(vout, vfb)
    
    # 存储所有符合要求的结果
    results = []
    
    # 遍历所有RB值
    for rb in rb_values:
        # 计算理想RT值
        ideal_rt = ideal_k * rb
        
        # 遍历所有RT候选值
        for rt, method, resistors in rt_candidates:
            # 计算实际输出电压
            actual_vout = calculate_actual_vout(vfb, rt, rb)
            
            # 计算误差
            error_mv, error_percent = calculate_voltage_error(actual_vout, vout)
            
            # 检查误差是否在允许范围内
            if is_error_acceptable(error_percent):
                # 计算电阻种类数
                resistor_types = count_resistor_types(resistors)
                
                # 计算常用程度得分
                common_score = calculate_common_score(resistors)
                
                # 添加结果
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

# 格式化输出结果
def format_results(results, vout, vfb):
    """
    格式化输出结果
    
    参数:
        results: 结果列表
        vout: 目标输出电压 (V)
        vfb: 反馈参考电压 (V)
    """
    print(f"\n=== DCDC分压电阻计算结果 (Vout={vout}V, VFB={vfb}V) ===")
    print("排序规则：Vout零误差 > 正误差 > 负误差")
    print("优先标准：Vout误差最小 > RT使用电阻种类少 > 常用电阻值")
    print("-" * 100)
    
    # 辅助函数：格式化数字，去掉无效的小数点和末尾的0
    def format_number(num, decimal_places=3):
        formatted = f"{num:.{decimal_places}f}"
        # 去掉末尾的0和无效的小数点
        if '.' in formatted:
            formatted = formatted.rstrip('0').rstrip('.')
        return formatted
    
    # 输出精简版制表格式
    print(f"{'序号':<6} {'实际Vout':<14} {'误差 (mV)':<12} {'RT (kΩ)':<12} {'使用电阻':<14} {'组合方式':<8} {'误差 (%)':<10} {'RB (kΩ)':<8}")
    print("-" * 100)
    
    for i, result in enumerate(results, 1):
        rt = result['rt']
        rb = result['rb']
        actual_vout = result['actual_vout']
        error_mv = result['error_mv']
        error_percent = result['error_percent']
        method = result['rt_method']
        resistors = result['rt_resistors']
        
        # 格式化电阻值，去掉无效的0
        formatted_resistors = [format_number(r, 1) for r in resistors]
        resistor_str = ", ".join(formatted_resistors)
        
        # 格式化RT值，去掉无效的0
        formatted_rt = format_number(rt, 3)
        
        # 格式化实际Vout，保留三位小数但去掉无效的0
        formatted_vout = format_number(actual_vout, 3)
        
        print(f"{i:<6} {formatted_vout:<14} {error_mv:<12.1f} {formatted_rt:<12} {resistor_str:<14} {method:<8} {error_percent:<10.2f} {format_number(rb, 1):<8}")
    
    print("-" * 100)
    print(f"共找到 {len(results)} 组符合要求的结果")
    print()
    
    # 输出详细格式
    print("=" * 100)
    for i, result in enumerate(results, 1):
        rt = result['rt']
        rb = result['rb']
        actual_vout = result['actual_vout']
        error_mv = result['error_mv']
        error_percent = result['error_percent']
        method = result['rt_method']
        resistors = result['rt_resistors']
        
        # 格式化输出，去掉无效的0
        formatted_vout = format_number(actual_vout, 3)
        formatted_rt = format_number(rt, 3)
        formatted_rb = format_number(rb, 1)
        
        # 格式化电阻值，去掉无效的0
        formatted_resistors = [format_number(r, 1) for r in resistors]
        resistor_str = " 和 ".join(formatted_resistors)
        
        # 合并为一行输出
        print(f"-->第[{i}]组结果: 输出{formatted_vout} V, 误差 {abs(error_percent):.1f}%，RT= {formatted_rt} kΩ, RT由 {resistor_str} {method}得到, RB={formatted_rb} kΩ")
        #print()
    
    print("=" * 100)

# 示例调用
def example_usage():
    """
    示例调用
    """
    # 定义Vout和VFB的取值范围
    vout_values = [5.0, 3.3, 1.8, 1.2, 1.0, 0.9]   # Vout: 5V、3.3V、1.8V、1.2V、1.0V、0.9V
    vfb_values = [0.6, 0.8, 1.0, 1.2]              # VFB: 0.6V、0.8V、1.0V、1.2V
    
    # 生成所有可能的Vout和VFB组合
    test_cases = []
    for vout in vout_values:
        for vfb in vfb_values:
            test_cases.append((vout, vfb))
    
    # 遍历所有测试用例
    for vout, vfb in test_cases:
        print(f"\n\n测试:Vout={vout}V, VFB={vfb}V")
        results = calculate_dcdc_resistors(vout, vfb)
        format_results(results, vout, vfb)

# 导出结果到txt文件
def export_results_to_txt(results, vout, vfb):
    """
    导出结果到txt文件
    
    参数:
        results: 结果列表
        vout: 目标输出电压 (V)
        vfb: 反馈参考电压 (V)
    """
    # 生成文件名
    filename = f"dcdc_results_vout{vout}_vfb{vfb}.txt"
    
    # 辅助函数：格式化数字，去掉无效的0
    def format_number(num, decimal_places=3):
        formatted = f"{num:.{decimal_places}f}"
        if '.' in formatted:
            formatted = formatted.rstrip('0').rstrip('.')
        return formatted
    
    with open(filename, 'w', encoding='utf-8') as f:
        # 写入标题和说明
        f.write(f"=== DCDC分压电阻计算结果 (Vout={vout}V, VFB={vfb}V) ===\n")
        f.write("排序规则：Vout零误差 > 正误差 > 负误差\n")
        f.write("优先标准：Vout误差最小 > RT使用电阻种类少 > 常用电阻值\n")
        f.write("-" * 120 + "\n")
        f.write(f"{'序号':<6} {'实际Vout (V)':<15} {'误差 (mV)':<12} {'RT (kΩ)':<12} {'使用的E6电阻值 (kΩ)':<25} {'组合方式':<8} {'误差 (%)':<10} {'RB (kΩ)':<8}\n")
        f.write("-" * 120 + "\n")
        
        # 写入制表格式结果
        for i, result in enumerate(results, 1):
            rt = result['rt']
            rb = result['rb']
            actual_vout = result['actual_vout']
            error_mv = result['error_mv']
            error_percent = result['error_percent']
            method = result['rt_method']
            resistors = result['rt_resistors']
            
            # 格式化电阻值，去掉无效的0
            formatted_resistors = [format_number(r, 1) for r in resistors]
            resistor_str = ", ".join(formatted_resistors)
            
            # 格式化RT值，去掉无效的0
            formatted_rt = format_number(rt, 3)
            
            # 格式化实际Vout，保留三位小数但去掉无效的0
            formatted_vout = format_number(actual_vout, 3)
            
            f.write(f"{i:<6} {formatted_vout:<15} {error_mv:<12.1f} {formatted_rt:<12} {resistor_str:<25} {method:<8} {error_percent:<10.2f} {format_number(rb, 1):<8}\n")
        
        f.write("-" * 120 + "\n")
        f.write(f"共找到 {len(results)} 组符合要求的结果\n\n")
        
        # 写入详细格式结果
        f.write("=" * 120 + "\n")
        for i, result in enumerate(results, 1):
            rt = result['rt']
            rb = result['rb']
            actual_vout = result['actual_vout']
            error_mv = result['error_mv']
            error_percent = result['error_percent']
            method = result['rt_method']
            resistors = result['rt_resistors']
            
            # 格式化输出，去掉无效的0
            formatted_vout = format_number(actual_vout, 3)
            formatted_rt = format_number(rt, 3)
            formatted_rb = format_number(rb, 1)
            
            # 格式化电阻值，去掉无效的0
            formatted_resistors = [format_number(r, 1) for r in resistors]
            resistor_str = " 和 ".join(formatted_resistors)
            
            # 合并为一行输出
            f.write(f"-->第[{i}]组结果: 输出{formatted_vout} V, 误差 {abs(error_percent):.1f}%，RT={formatted_rt} kΩ, RT由 {resistor_str} {method}得到, RB={formatted_rb} kΩ\n\n")
        
        f.write("=" * 120 + "\n")
    
    print(f"结果已导出到文件: {filename}")

# 修改example_usage函数，添加导出功能
def example_usage():
    """
    示例调用
    """
    # 定义Vout和VFB的取值范围
    vout_values = [5.0, 3.3, 1.8, 1.2, 1.0, 0.9]   # Vout: 5V、3.3V、1.8V、1.2V、1.0V、0.9V
    vfb_values = [0.6, 0.8, 1.0, 1.2]              # VFB: 0.6V、0.8V、1.0V、1.2V
    
    # 生成所有可能的Vout和VFB组合
    test_cases = []
    for vout in vout_values:
        for vfb in vfb_values:
            test_cases.append((vout, vfb))
    
    # 遍历所有测试用例
    for vout, vfb in test_cases:
        print(f"\n\n测试:Vout={vout}V, VFB={vfb}V")
        results = calculate_dcdc_resistors(vout, vfb)
        format_results(results, vout, vfb)
        
        # 导出结果到txt文件
        if results:
            export_results_to_txt(results, vout, vfb)

# 主函数
if __name__ == "__main__":
    print("DCDC电源分压电阻计算函数 (V0.1)")
    print("=" * 60)
    print("功能：计算DCDC电源的分压电阻RT组合")
    print("RB使用固定序列值：[4.7, 10, 22, 47, 100]kΩ")
    print("RT电阻：通过任意两颗E6及其衍生值组合（串联或并联）")
    print("电压输出允许误差：-1%到3%")
    print("=" * 60)
    
    # 运行示例
    example_usage()
