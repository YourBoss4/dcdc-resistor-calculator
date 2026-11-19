import itertools

# 用户提供的电阻值数据集（以kΩ为单位）
array6 = [1, 1.5, 2.2, 3.3, 4.7, 6.8]
array12 = [1, 1.2, 1.5, 1.8, 2.2, 2.7, 3.3, 3.9, 4.7, 5.6, 6.8, 8.2]
array24 = [1.0, 1.1, 1.2, 1.3, 1.5, 1.6, 1.8, 2.0, 2.2, 2.4, 2.7, 3.0, 3.3, 3.6, 3.9, 4.3, 4.7, 5.1, 5.6, 6.2, 6.8,
           7.5, 8.2, 9.1, 10]
           
arrayE24 = [10, 11, 12, 13, 15, 16, 18, 20, 22, 24, 27, 30, 33, 36, 39, 43, 47, 51, 56, 62, 68, 75, 82, 91]

# 生成电阻值（kΩ单位）
multipliers = [10**i for i in range(-1, 6)]  # 范围从0.01kΩ到10MΩ

# E24和E6的电阻值（kΩ）
E6_values = [r * m for r in array6 for m in multipliers]
E12_values = [r * m for r in array12 for m in multipliers]
E24_values = [r * m for r in array24 for m in multipliers]

def calculate_combinations(target, precision, series):
    """按照串联和并联逻辑，计算所有符合要求的电阻组合"""
    results = []

    # 遍历单个电阻值
    for r in series:
        r_rounded = round(r, 3)  # 保留三位小数
        error = abs(r_rounded - target) / target
        if error <= precision:
            results.append(([r_rounded], r_rounded, "单个电阻"))

    # 遍历两个电阻组合
    for r1, r2 in itertools.combinations(series, 2):
        r1_rounded = round(r1, 3)  # 保留三位小数
        r2_rounded = round(r2, 3)  # 保留三位小数

        # 串联
        series_value = r1_rounded + r2_rounded
        series_value_rounded = round(series_value, 3)  # 保留三位小数
        error_series = abs(series_value_rounded - target) / target
        if error_series <= precision:
            results.append(([r1_rounded, r2_rounded], series_value_rounded, "串联"))

        # 并联
        if r1_rounded != 0 and r2_rounded != 0 and abs(r1_rounded / r2_rounded) < 5000 and abs(r2_rounded / r1_rounded) < 5000:
            parallel_value = 1 / (1 / r1_rounded + 1 / r2_rounded)
            parallel_value_rounded = round(parallel_value, 3)  # 保留三位小数
            error_parallel = abs(parallel_value_rounded - target) / target
            if error_parallel <= precision:
                results.append(([r1_rounded, r2_rounded], parallel_value_rounded, "并联"))

    return results

def find_best_resistors(target, precision):
    """主函数，先查找E6，若不满足则提示启用E12"""
    print(f"目标值：{target}kΩ，允许误差：±{precision * 100:.2f}%")
    
    # 默认使用E6系列
    results = calculate_combinations(target, precision, E6_values)
    if results:
        result_text = "E6系列："
        # 按照串联和并联方式分组输出
        series_results = set()  # 用于避免重复的组合
        for combination, value, method in results:
            comb_str = tuple(sorted(combination))  # 排序后防止重复输出
            if comb_str not in series_results:
                series_results.add(comb_str)
                result_text += f"\n{method}组合：{combination}，总值为 {value:.3f}kΩ"
        return result_text

    # 如果E6无法满足，询问是否启用E12系列
    #response = input("E6无法满足要求，是否启用E12系列？(y/n): ").strip().lower()
    results = calculate_combinations(target, precision, E12_values)
    if results:
        result_text = "E12系列："
        # 按照串联和并联方式分组输出
        series_results = set()  # 用于避免重复的组合
        for combination, value, method in results:
            comb_str = tuple(sorted(combination))  # 排序后防止重复输出
            if comb_str not in series_results:
                series_results.add(comb_str)
                result_text += f"\n{method}组合：{combination}，总值为 {value:.3f}kΩ"
        return result_text

    # 如果E12无法满足，询问是否启用E24系列
    response = input("E12无法满足要求，是否启用E24系列？(y/n): ").strip().lower()
    if response == 'y':
        results = calculate_combinations(target, precision, E24_values)
        if results:
            result_text = "E24系列："
            series_results = set()  # 用于避免重复的组合
            for combination, value, method in results:
                comb_str = tuple(sorted(combination))  # 排序后防止重复输出
                if comb_str not in series_results:
                    series_results.add(comb_str)
                    result_text += f"\n{method}组合：{combination}，总值为 {value:.3f}kΩ"
            return result_text
        else:
            return "E24系列也无法满足要求。"
    else:
        return "未启用E96系列，无法满足目标值。"

# 用户输入目标值和精度
target_value = float(input("请输入目标值（单位kΩ）："))  # 目标值（kΩ）如88.7
print("请选择精度：1代表±1%，2代表±2%，5代表±5%，直接回车表示0误差")
precision_input = input("请选择精度（1/2/5）：")
if precision_input == '1':
    precision = 0.01
elif precision_input == '2':
    precision = 0.02
elif precision_input == '5':
    precision = 0.05
else:
    precision = 0.0  # 如果用户直接回车，默认精度为0

# 调用函数并打印结果
result = find_best_resistors(target_value, precision)
print(result)