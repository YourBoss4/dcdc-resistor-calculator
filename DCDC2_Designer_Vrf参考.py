"""
DCDC电压设计工具 - 集成版V3
集成了DCDC电压设计功能和元器件拆解功能
"""
import sys
import os
import itertools
import tkinter as tk
from tkinter import messagebox
from tkinter import *
from tkinter.ttk import *

# 导入已整理，移除不必要的重复导入

# 定义各系列电阻的基础值（10以内）
e6_base = [1.0, 1.5, 2.2, 3.3, 4.7, 6.8]
e12_base = [1.0, 1.2, 1.5, 1.8, 2.2, 2.7, 3.3, 3.9, 4.7, 5.6, 6.8, 8.2]
e24_base = [1.0, 1.1, 1.2, 1.3, 1.5, 1.6, 1.8, 2.0, 2.2, 2.4, 2.7, 3.0, 3.3, 3.6, 3.9, 4.3, 4.7, 5.1, 5.6, 6.2, 6.8, 7.5, 8.2, 9.1]
e96_base = [1.0, 1.1, 1.2, 1.3, 1.5, 1.6, 1.8, 2.0, 2.2, 2.4, 2.7, 3.0, 3.3, 3.6, 3.9, 4.3, 4.7, 5.1, 5.6, 6.2, 6.8, 7.5, 8.2, 9.1, 
            10.0, 10.2, 10.5, 10.7, 11.0, 11.3, 11.5, 11.8, 12.1, 12.4, 12.7, 13.0, 13.3, 13.7, 14.0, 14.3, 14.7, 15.0, 15.4, 15.8, 16.2, 
            16.5, 16.9, 17.4, 17.8, 18.2, 18.7, 19.1, 19.6, 20.0, 20.5, 21.0, 21.6, 22.1, 22.6, 23.2, 23.7, 24.3, 24.9, 25.5, 26.1, 26.7, 
            27.4, 28.0, 28.7, 29.4, 30.1, 30.9, 31.6, 32.4, 33.2, 34.0, 34.8, 35.7, 36.5, 37.4, 38.3, 39.2, 40.2, 41.2, 42.2, 43.2, 44.2, 
            45.3, 46.4, 47.5, 48.7, 49.9, 51.1, 52.3, 53.6, 54.9, 56.2, 57.6, 59.0, 60.4, 61.9, 63.4, 64.9, 66.5, 68.1, 69.8, 71.5, 73.2, 
            75.0, 76.8, 78.7, 80.6, 82.5, 84.5, 86.6, 88.7, 90.9, 93.1, 95.3, 97.6]

# 定义倍率（生成10、100、1000倍的电阻值）
multipliers = [1, 10, 100, 1000]

# 生成完整的电阻值数组
def generate_res_array(base_values):
    """根据基础值和倍率生成完整的电阻值数组"""
    result = []
    for value in base_values:
        for multiplier in multipliers:
            result.append(value * multiplier)
    return result

# 生成各系列电阻的完整数组
array6 = generate_res_array(e6_base)
array12 = generate_res_array(e12_base)
array24 = generate_res_array(e24_base)
array96 = generate_res_array(e96_base)

# 定义全局变量
e6 = 1  # 默认启用E6
e12 = 1  # 默认启用E12
e24 = 0
e96 = 0
euser = 1  # 默认启用自定义电阻

# 定义全局变量来跟踪已显示的元件值组合
shown_components = set()

def series(resistor1, resistor2):
    """计算两个电阻的串联值"""
    return resistor1 + resistor2


def parallel(resistor1, resistor2):
    """计算两个电阻的并联值，防止除零错误"""
    if resistor1 == 0 or resistor2 == 0:
        return 0
    return (resistor1 * resistor2) / (resistor1 + resistor2) if (resistor1 + resistor2) != 0 else 0


def calc_res_values(custom_resistors=None):
    """
    根据启用的电阻系列和自定义电阻值计算可用电阻组合
    
    Args:
        custom_resistors: 自定义电阻值，以逗号分隔的字符串
        
    Returns:
        tuple: (自定义电阻列表, 输入电阻列表, 串联电阻列表, 并联电阻列表, 所有电阻组合列表)
    """
    # 初始化变量
    input_array = []
    custom_array = []
    
    # 处理自定义电阻值
    if euser == 1:
        if custom_resistors is not None:
            try:
                # 使用仅逗号作为分隔符，自动去除空格
                custom_array = [float(res.strip()) for res in custom_resistors.split(",")]
                input_array += custom_array
            except ValueError:
                custom_array = []  # 如果解析失败，使用空列表
        else:
            custom_array = []
    
    # 添加启用的电阻系列
    if e6 == 1:
        input_array += array6
    if e12 == 1:
        input_array += array12
    if e24 == 1:
        input_array += array24
    if e96 == 1:
        input_array += array96

    # 确保输入电阻列表不为空，至少使用E6和E12
    if not input_array:
        input_array = list(set(array6 + array12))  # 默认使用E6和E12
        
    # 去重并排序
    input_array = sorted(list(set(input_array)))

    # 计算所有可能的串联电阻值组合
    series_array = []
    for i in range(len(input_array)):
        for j in range(i, len(input_array)):
            res_series = series(input_array[i], input_array[j])
            if res_series not in series_array:
                series_array.append(res_series)
    series_array.sort()

    # 计算所有可能的并联电阻值组合（只考虑1000以下的电阻）
    parallel_array = []
    small_resistors = [res for res in input_array if res <= 1000]
    for i in range(len(small_resistors)):
        for j in range(i, len(small_resistors)):
            res_parallel = parallel(small_resistors[i], small_resistors[j])
            if res_parallel not in parallel_array:
                parallel_array.append(res_parallel)
    parallel_array.sort()
    
    # 合并所有电阻组合（串联 + 并联 + 单个电阻）
    all_array = sorted(list(set(series_array + parallel_array + input_array)))

    return custom_array, input_array, series_array, parallel_array, all_array


def calculate_combinations(target, precision, resistor_series):
    """
    计算所有符合要求的电阻组合（串联和并联）
    
    Args:
        target: 目标电阻值
        precision: 允许的误差范围
        resistor_series: 可用电阻值列表
        
    Returns:
        list: 符合要求的电阻组合列表，每个元素为 (电阻组合, 总电阻值, 组合方式)
    """
    results = []
    
    # 遍历单个电阻值
    for resistor in resistor_series:
        rounded_resistor = round(resistor, 3)  # 保留三位小数
        error = abs(rounded_resistor - target) / target
        if error <= precision:
            results.append(([rounded_resistor], rounded_resistor, "单个电阻"))
    
    # 过滤出用于并联计算的电阻（只保留<=1000Ω的电阻）
    parallel_resistors = [resistor for resistor in resistor_series if resistor <= 1000]
    
    # 遍历两个电阻的所有组合用于串联计算（可以使用所有电阻）
    for r1, r2 in itertools.combinations(resistor_series, 2):
        r1_rounded = round(r1, 3)  # 保留三位小数
        r2_rounded = round(r2, 3)  # 保留三位小数
        
        # 串联计算
        series_value = r1_rounded + r2_rounded
        series_value_rounded = round(series_value, 3)  # 保留三位小数
        error_series = abs(series_value_rounded - target) / target
        if error_series <= precision:
            results.append(([r1_rounded, r2_rounded], series_value_rounded, "串联"))
    
    # 遍历两个电阻的所有组合用于并联计算（只使用<=1000Ω的电阻）
    for r1, r2 in itertools.combinations(parallel_resistors, 2):
        r1_rounded = round(r1, 3)  # 保留三位小数
        r2_rounded = round(r2, 3)  # 保留三位小数
        
        # 并联计算 - 已经过滤了>1000的电阻值
        if r1_rounded != 0 and r2_rounded != 0:
            parallel_value = 1 / (1 / r1_rounded + 1 / r2_rounded)
            parallel_value_rounded = round(parallel_value, 3)  # 保留三位小数
            error_parallel = abs(parallel_value_rounded - target) / target
            if error_parallel <= precision:
                results.append(([r1_rounded, r2_rounded], parallel_value_rounded, "并联"))
    
    return results


def find_resistance_combinations(target_resistance, tolerance, vfb=None, rb=None, custom_resistors=None):
    """
    查找符合要求的电阻组合，用于替代目标电阻值
    
    Args:
        target_resistance: 目标电阻值（kΩ）
        tolerance: 允许的误差范围
        vfb: 反馈电压（可选）
        rb: 下电阻RB值（可选）
        custom_resistors: 自定义电阻值，以逗号分隔的字符串（可选）
        
    Returns:
        list: 符合要求的电阻组合列表
    """
    results = []
    global e6, e12, e24, e96, euser, shown_components
    
    if target_resistance <= 0:
        print("无效的电阻值")
        return results
        
    # 获取电阻组合数据，传递自定义电阻值
    custom_array, input_array, series_array, parallel_array, all_array = calc_res_values(custom_resistors)
    
    # 只有在启用了对应系列时，才检查该系列
    if e6 == 1 and target_resistance in array6:
        print("该值已在E6库中,请直接使用。")
        return results
    if e12 == 1 and target_resistance in array12:
        print("该值已在E12库中,请直接使用。")
        return results
    if e24 == 1 and target_resistance in array24:
        print("该值已在E24库中,请直接使用。")
        return results
    if e96 == 1 and target_resistance in array96:
        print("该值已在E96库中,可以直接使用。")
        return results
    if euser == 1 and target_resistance in custom_array:
        print("该值已在用户自定义库中,请直接使用。")
        return results
    if target_resistance in input_array:
        print("该值已在自定义元件库中,请直接使用。")
        return results
    
    # 计算符合要求的电阻组合
    combinations = calculate_combinations(target_resistance, tolerance, input_array)

    if not combinations:  # 没有找到符合条件的值
        print("没有找到符合条件的值。")
    else:  # 如果列表不为空，说明有符合条件的值
        # 去重处理，避免相同的组合重复显示
        seen_combinations = set()
        
        for combination in combinations:
            resistors, total_value, method = combination
            
            # 计算精度误差
            error = abs(total_value - target_resistance) / target_resistance
            
            # 格式化输出，根据不同类型使用不同格式
            if method == "单个电阻":
                comp_value = f"{total_value:g}"  # 单个电阻使用简洁格式
            elif method == "并联":
                comp_value = f"{total_value:.3f}"  # 并联结果显示3位小数
            else:
                comp_value = f"{total_value:g}"  # 串联结果使用简洁格式
            
            # 重新计算真实的输出电压
            actual_output_voltage = None
            if vfb is not None and rb is not None:
                actual_rt = total_value  # 组合出来的真实RT值
                actual_output_voltage = vfb * (1 + actual_rt / rb)  # 重新计算输出电压
            
            # 创建元件组合的唯一标识符，用于去重
            comp_key = tuple(sorted(resistors)) + (method,)
            
            # 只显示未显示过的元件组合
            if comp_key not in seen_combinations and comp_key not in shown_components:
                # 构建输出字符串
                resistor_str = "和".join([f"{r:g}" for r in resistors])
                
                if actual_output_voltage is not None:
                    # 调整电阻值连接符为" 和 "
                    resistor_str = " 和 ".join([f"{r:.1f}" for r in resistors])
                    # 调整精度误差显示为负数，与参考形式一致
                    result_str = f"元件值= {comp_value}，" \
                          f"由 {resistor_str} " \
                          f"{method}得到，" \
                          f"误差 {error:.1%}，" \
                          f"实际电压= {actual_output_voltage:.3f} V"
                    print(result_str)
                else:
                    # 调整电阻值连接符为" 和 "
                    resistor_str = " 和 ".join([f"{r:.1f}" for r in resistors])
                    # 调整精度误差显示为负数，与参考形式一致
                    result_str = f"元件值= {comp_value}，" \
                          f"它由 {resistor_str} " \
                          f"{method}得到，" \
                          f"误差为 {error:.1%} "
                    print(result_str)
                
                # 将该元件组合标记为已显示
                seen_combinations.add(comp_key)
                shown_components.add(comp_key)
    return results


def dcdc_designer(vout, vfb, tolerance, custom_resistors=None):
    global shown_components, e6, e12, e24, e96, euser
    shown_components.clear()  # 每次运行时重置已显示的元件组合集合
    
    # 从全局变量获取系列选择
    # 注意：在命令行模式下，这些值需要手动设置
    result_str = f"自定义启用: {euser},  E6系列启用: {e6},  E12系列启用: {e12},  E24系列启用: {e24},  E96系列启用: {e96} \n"
    print(result_str)

    # 计算目标k值
    target_k = (vout / vfb) - 1
    results = []
    count = 0
    calc_count = 0
    
    # 当E96系列启用时，自动缩小公差以减少计算量
    adjusted_tolerance = tolerance
    if e96 == 1:
            #adjusted_tolerance = max(0.001, tolerance * 0.1)  # 缩小10倍，最低到0.001
            adjusted_tolerance = 0  # 不允许公差了，避免过多无效类似的重复
            result_str = f"为减少计算量, 已自动调整公差到0, (因为启用了E96系列)\n"
            print(result_str)
    
    error_V = adjusted_tolerance * vout

    array_user, arrayinput, arraySer, arrayPar, arrayPSA = calc_res_values(custom_resistors)

    # 构建下电阻arrayRB，优先使用自定义数据，然后使用所有启用的系列
    arrayRB = []
    
    # 1. 优先添加自定义数据库中的电阻（如果启用且有数据）
    if euser == 1 and array_user:
        rb_custom = [x for x in array_user if 10 <= x <= 100]
        arrayRB += rb_custom
    
    # 2. 添加所有启用的系列电阻
    if e6 == 1:
        rb_e6 = [x for x in array6 if 10 <= x <= 100]
        arrayRB += rb_e6
    if e12 == 1:
        rb_e12 = [x for x in array12 if 10 <= x <= 100]
        arrayRB += rb_e12
    if e24 == 1:
        rb_e24 = [x for x in array24 if 10 <= x <= 100]
        arrayRB += rb_e24
    if e96 == 1:
        rb_e96 = [x for x in array96 if 10 <= x <= 100]
        arrayRB += rb_e96
    
    # 去重并排序
    arrayRB = sorted(list(set(arrayRB)))
    
    # 确保arrayRB不为空，至少使用E6系列
    if not arrayRB:
        arrayRB = [x for x in array6 if 10 <= x <= 100]
        if not arrayRB:
            arrayRB = array6.copy()  # 如果还是空，使用整个array6
        # 对默认添加的E6电阻进行排序
        arrayRB = sorted(arrayRB)

    # 辅助函数：格式化电阻值列表，整数显示为整数，小数正常显示
    def format_resistor_list(res_list):
        return [int(x) if x.is_integer() else x for x in res_list]
    
    # 始终显示自定义array_user信息，与参考形式一致
    formatted_user = format_resistor_list(array_user)
    formatted_rb = format_resistor_list(arrayRB)
    result_str = f"自定义库: {formatted_user}\n"
    result_str += f"下电阻RB: {formatted_rb}\n"
    result_str += "--------------------------------------------------------------------------\n"
    print(result_str)

    # 新的高效计算方式：根据RB直接计算RT，然后验证
    for q in range(len(arrayRB)):
        rb = arrayRB[q]
        # 计算理想的RT值
        ideal_rt = target_k * rb
        
        # 遍历所有可能的电阻组合，寻找与ideal_rt匹配的RT值
        for rt_candidate in arrayPSA:
            # 计算当前rt_candidate对应的k值
            current_k = rt_candidate / rb
            # 计算输出电压
            out = (1 + current_k) * vfb
            
            # 检查输出电压是否在允许的误差范围内
            if abs(out - vout) <= error_V:
                # 计算k值差异，用于结果排序
                k_diff = abs(current_k - target_k)
                
                # 添加到结果列表
                results.append((out, current_k, rt_candidate, rb))
                count += 1
                # 不break，继续寻找所有可能的匹配结果

    # 去重结果，避免同一个RT-RB组合出现多次
    seen = set()
    unique_results = []
    for result in results:
        # 使用RT和RB的组合作为唯一标识符
        key = (result[2], result[3])
        if key not in seen:
            seen.add(key)
            unique_results.append(result)
    results = unique_results
    count = len(results)

    # 对结果进行排序：误差为0的排在前面，然后是正误差从小到大，最后是负误差从小到大
    if results:
        def sort_key(result):
            out_voltage = result[0]
            diff = out_voltage - vout
            error = abs(diff)
            
            # 第一优先级：误差等于0的排在最前面
            # 第二优先级：正误差排在负误差前面
            # 第三优先级：正误差按从小到大排序，负误差按从小到大排序
            if abs(diff) < 1e-9:  # 误差为0
                return (0, 0, diff)
            elif diff > 0:  # 正误差
                return (1, diff, 0)
            else:  # 负误差
                return (2, -diff, 0)  # 负误差按绝对值从小到大排序
        
        results.sort(key=sort_key)

    if results:  # 如果结果列表不为空
        result_str = f"=========汇总结果如下=========\n"
        print(result_str)
        
        result_str = f"输出电压设置为{vout} V，比较基准FB={vfb} V，输出精度要求{1000 * error_V:.1f} mV，共找到 {count} 组结果\n"
        #result_str += f"\n"
        print(result_str)
        
        for z, result in enumerate(results):  # 用1个for循环和enumerate函数来遍历列表中的每一项，并获取序号
            # 格式化RT和RB值，整数显示为整数，小数显示为1-3位
            rt_formatted = f"{result[2]:g}"  # 使用g格式，自动移除不必要的小数
            rb_formatted = f"{result[3]:g}"  # 使用g格式，自动移除不必要的小数
            
            # 恢复原始输出格式，显示正负误差
            error_mv = (result[0] - vout) * 1000
            result_str = f"第【{z + 1}】组结果：输出是{result[0]:.3f} V, 误差= {error_mv:.1f} mV, RT/RB= {result[1]:.3f}, RT={rt_formatted} kΩ, RB={rb_formatted} kΩ"
            print(result_str)

        result_str = f"\n=========下面开始详细计算========="
        print(result_str)
        
        # 判断结果数量是否超过阈值，E96启用时阈值为10，否则为100
        continue_calculation = True
        threshold = 10 if e96 == 1 else 100
        if count > threshold:  # 弹出⼀个询问框 提示结果数量⽐较多， 询问⽤户是否继续进⾏详细的find_res的计算
            answer = messagebox.askokcancel("提示", f"结果数量⽐较多, 共有{count}组,是否继续进⾏详细的计算")
            if not answer:
                continue_calculation = False

        if continue_calculation:
            for z, result in enumerate(results):  # 用1个for循环和enumerate函数来遍历列表中的每一项，并获取序号
                output_voltage = result[0]
                result_str = f"\n-->第[{z + 1}]组结果: 输出{output_voltage:.3f} V, RT={result[2]:.3f} kΩ, RB={result[3]} kΩ"
                print(result_str)
                
                # 为E96系列实现动态误差调整，从0开始尝试，最多到0.0001
                if e96 == 1:
                    # 动态调整误差，从0开始，最多到0.0001
                    tolerance = 0.0
                    found = False
                    while tolerance <= 0.0001 and not found:
                        # 调用find_resistance_combinations并检查是否返回结果，传递custom_resistors
                        res_results = find_resistance_combinations(result[2], tolerance, vfb, result[3], custom_resistors)
                        if res_results or len(shown_components) > 0:  # 检查是否找到结果
                            found = True
                        else:
                            # 如果没有结果，增加误差
                            tolerance += 0.00005  # 每次增加0.00005
                else:
                    # 非E96系列使用固定误差0.01，传递custom_resistors
                    find_resistance_combinations(result[2], 0.01, vfb, result[3], custom_resistors)
                
                # 计数器变量加1
                calc_count += 1
                # 判断计数器变量是否是阈值的整数倍，E96启用时阈值为10，否则为100
                calc_threshold = 10 if e96 == 1 else 100
                if calc_count % calc_threshold == 0:
                    # 弹出⼀个询问框, 提示已经计算了calc_count组结果, 询问⽤户是否继续进⾏详细的计算
                    answer = messagebox.askokcancel("提示", f"已经计算了{calc_count}组结果，是否继续进⾏后续{calc_threshold}组详细的计算? ")
                    # 如果⽤户选择取消,就退出循环
                    if not answer:
                        continue_calculation = False
                        break
                # 移除空行，让输出更密集
        else:  # 如果用户取消了详细计算，直接返回
            return results
    else:  # 如果结果列表为空
        result_str = "没有找到符合要求的结果\n"
        print(result_str)
        return results

    # 只有在用户没有取消的情况下才显示成功消息
    if continue_calculation:
        messagebox.showinfo("成功", f"已经计算完成，共{calc_count}组结果 ")
        #result_str = f"\n=>电压设置为{vout} V，基准FB={vfb} V，输出电压精度{1000 * error_V:.1f} mV，共找到上述 {count} 组结果\n"
        #print(result_str)
    return results

"""
本代码由[Tkinter布局助手]生成
官网:https://www.pytk.net
"""

# 全局控制器实例
app_controller = None

class AppController:
    def __init__(self):
        global app_controller
        app_controller = self
        self.win = None
    
    def init(self, win):
        self.win = win
        # 绑定事件
        self.__bind_events()
        
    def __bind_events(self):
        # 绑定快速输入按钮事件
        self.win.tk_button_快速输入VOUT_1_0.config(command=lambda: self.set_vout("1.0"))
        self.win.tk_button_快速输入VOUT_1_2.config(command=lambda: self.set_vout("1.2"))
        self.win.tk_button_快速输入VOUT_1_8.config(command=lambda: self.set_vout("1.8"))
        self.win.tk_button_快速输入VOUT_3_3.config(command=lambda: self.set_vout("3.3"))
        self.win.tk_button_快速输入VOUT_5_0.config(command=lambda: self.set_vout("5.0"))
        
        # 绑定VFB快速输入按钮事件
        self.win.tk_button_快速输入VFB_0_6.config(command=lambda: self.set_vfb("0.6"))
        self.win.tk_button_快速输入VFB_0_8.config(command=lambda: self.set_vfb("0.8"))
        self.win.tk_button_快速输入VFB_1_0.config(command=lambda: self.set_vfb("1.0"))
        
        # 绑定误差快速输入按钮事件
        self.win.tk_button_误差输入0_1.config(command=lambda: self.set_tolerance("0.001"))
        self.win.tk_button_误差输入1.config(command=lambda: self.set_tolerance("0.01"))
        self.win.tk_button_误差输入2.config(command=lambda: self.set_tolerance("0.02"))
        
        # 绑定开始计算按钮事件
        self.win.tk_button_开始计算.config(command=self.start_calculation)
        
        # 为"关于"按钮添加点击事件, 显示程序信息
        self.win.tk_button_程序说明.config(command=self.show_about_info)
        
        # 绑定元器件拆解功能的事件
        self.win.tk_button_拆解计算精度1.config(command=lambda: self.set_disassemble_tolerance("0.01"))
        self.win.tk_button_拆解计算精度2.config(command=lambda: self.set_disassemble_tolerance("0.02"))
        self.win.tk_button_拆解计算精度5.config(command=lambda: self.set_disassemble_tolerance("0.05"))
        self.win.tk_button_开始拆解计算.config(command=self.start_disassemble_calculation)
        
    def set_vout(self, value):
        self.win.tk_input_VOUT电压输入设置.delete(0, END)
        self.win.tk_input_VOUT电压输入设置.insert(0, value)
        
    def set_vfb(self, value):
        self.win.tk_input_VFB电压输入.delete(0, END)
        self.win.tk_input_VFB电压输入.insert(0, value)
        
    def set_tolerance(self, value):
        self.win.tk_input_精度误差输入.delete(0, END)
        self.win.tk_input_精度误差输入.insert(0, value)
        
    def get_custom_resistors(self):
        """获取自定义电阻值"""
        return self.win.tk_input_自定义元件值输入框.get().strip()
        
    def get_series_selection(self):
        """获取系列选择状态"""
        e6 = self.win.tk_check_button_是否启用E6.var.get()
        e12 = self.win.tk_check_button_是否启用E12.var.get()
        e24 = self.win.tk_check_button_是否启用E24.var.get()
        e96 = self.win.tk_check_button_是否启用E96.var.get()
        euser = self.win.tk_check_button_是否启用自定义.var.get()
        return e6, e12, e24, e96, euser
        
    def add_output(self, text):
        """向终端输出内容"""
        print(text)
            
    def start_calculation(self):
        """开始计算"""
        try:
            # 获取输入参数
            vout = float(self.win.tk_input_VOUT电压输入设置.get())
            if vout <= 0:
                messagebox.showerror("错误", "输出电压必须大于0")
                return
            
            vfb = float(self.win.tk_input_VFB电压输入.get())
            if vfb <= 0:
                messagebox.showerror("错误", "反馈电压必须大于0")
                return
            
            tolerance = float(self.win.tk_input_精度误差输入.get())
            if tolerance < 0:
                messagebox.showerror("错误", "电压精度不能为负数")
                return
            
            # 获取系列选择状态
            e6_val, e12_val, e24_val, e96_val, euser_val = self.get_series_selection()
            
            # 更新全局变量
            global e6, e12, e24, e96, euser
            e6 = e6_val
            e12 = e12_val
            e24 = e24_val
            e96 = e96_val
            euser = euser_val
            
            # 获取自定义电阻值
            custom_resistors = self.get_custom_resistors()
            
            # 调用计算函数，传递自定义电阻值
            print("\n========= DCDC计算开始 =========")
            dcdc_designer(vout, vfb, tolerance, custom_resistors)
            print("========= DCDC计算结束 =========")
            
        except ValueError:
            messagebox.showerror("错误", "请输入有效的数字")
            
    def set_disassemble_tolerance(self, value):
        """设置元器件拆解的精度"""
        self.win.tk_input_待拆解元件精度输入.delete(0, END)
        self.win.tk_input_待拆解元件精度输入.insert(0, value)
        
    def start_disassemble_calculation(self):
        """开始元器件拆解计算"""
        try:
            # 获取输入参数
            target_str = self.win.tk_input_待拆解元件值输入.get().strip()
            if not target_str:
                messagebox.showerror("错误", "请输入电阻值")
                return
            target = float(target_str)
            if target <= 0:
                messagebox.showerror("错误", "电阻值必须大于0")
                return
            
            precision_str = self.win.tk_input_待拆解元件精度输入.get().strip()
            if not precision_str:
                # 如果没有输入精度，使用默认值0.01
                precision = 0.01
            else:
                precision = float(precision_str)
            if precision < 0:
                messagebox.showerror("错误", "精度不能为负数")
                return
            
            # 获取系列选择状态
            e6, e12, e24, e96, euser = self.get_series_selection()
            
            # 获取自定义电阻值
            custom_resistors = self.get_custom_resistors()
            
            # 调用计算函数
            result_text, total_count = self.calculate_resistor_combinations(target, precision, e6, e12, e24, e96, euser, custom_resistors)
            
            # 显示结果到终端
            print("\n========= 元器件拆解结果 =========")
            print(result_text)
            print("====================================")
            
            # 显示找到的替代方案数量
            messagebox.showinfo("成功", f"已找到 {total_count} 组替代方案")
            
        except ValueError as e:
            messagebox.showerror("错误", f"请输入有效的数字: {str(e)}")
    
    def calculate_resistor_combinations(self, target, precision, e6, e12, e24, e96, euser, custom_resistors):
        """计算电阻组合, 数据来源取自于DCDC模块的元器件定义"""
        # 外部已经定义了完整的电阻值数组，直接使用全局变量
        # 生成电阻值（kΩ单位），与外部保持一致
        multipliers = [10**i for i in range(-1, 6)]  # 范围从0.01kΩ到10MΩ
        
        # 使用全局定义的电阻基础值，生成完整的电阻值列表
        E6_values = [r * m for r in e6_base for m in multipliers]
        E12_values = [r * m for r in e12_base for m in multipliers]
        E24_values = [r * m for r in e24_base for m in multipliers]
        E96_values = [r * m for r in e96_base for m in multipliers]
        
        # 构建电阻值到系列来源的映射
        resistor_to_series = {}
        
        # 添加自定义电阻值（如果启用）
        custom_values = []
        if euser == 1 and custom_resistors:
            try:
                custom_values = [float(r.strip()) for r in custom_resistors.split(",")]
                for r in custom_values:
                    resistor_to_series[r] = "自定义"
            except ValueError:
                pass
        
        # 添加E6系列（如果启用）
        if e6 == 1:
            for r in E6_values:
                if r not in resistor_to_series:  # 优先保留自定义电阻的来源
                    resistor_to_series[r] = "E6"
        
        # 添加E12系列（如果启用）
        if e12 == 1:
            for r in E12_values:
                if r not in resistor_to_series:  # 优先保留E6和自定义电阻的来源
                    resistor_to_series[r] = "E12"
        
        # 添加E24系列（如果启用）
        if e24 == 1:
            for r in E24_values:
                if r not in resistor_to_series:  # 优先保留E12、E6和自定义电阻的来源
                    resistor_to_series[r] = "E24"
        
        # 添加E96系列（如果启用）
        if e96 == 1:
            for r in E96_values:
                if r not in resistor_to_series:  # 优先保留E24、E12、E6和自定义电阻的来源
                    resistor_to_series[r] = "E96"
        
        # 构建用于计算的电阻值列表
        calculation_series = list(resistor_to_series.keys())
        calculation_series.sort()
        
        # 确保列表不为空
        if not calculation_series:
            # 默认使用E6系列
            calculation_series = E6_values
            for r in calculation_series:
                resistor_to_series[r] = "E6"
        
        def calculate_combinations(target, precision, series):
            """按照串联和并联逻辑, 计算所有符合要求的电阻组合"""
            results = []
            
            # 遍历单个电阻值
            for r in series:
                r_rounded = round(r, 3)  # 保留三位小数
                error = abs(r_rounded - target) / target
                if error <= precision:
                    # 确定电阻的来源系列
                    r_original = next((key for key in resistor_to_series if abs(key - r) < 1e-6), None)
                    series_source = resistor_to_series.get(r_original, "未知")
                    results.append(([r_rounded], r_rounded, "单个电阻", series_source))
            
            # 遍历两个电阻的所有组合用于串联计算（可以使用所有电阻）
            for r1, r2 in itertools.combinations(series, 2):
                r1_rounded = round(r1, 3)  # 保留三位小数
                r2_rounded = round(r2, 3)  # 保留三位小数
                
                # 串联计算
                series_value = r1_rounded + r2_rounded
                series_value_rounded = round(series_value, 3)  # 保留三位小数
                error_series = abs(series_value_rounded - target) / target
                if error_series <= precision:
                    # 确定电阻的来源系列（取较高精度的系列）
                    r1_original = next((key for key in resistor_to_series if abs(key - r1) < 1e-6), None)
                    r2_original = next((key for key in resistor_to_series if abs(key - r2) < 1e-6), None)
                    series1 = resistor_to_series.get(r1_original, "未知")
                    series2 = resistor_to_series.get(r2_original, "未知")
                    
                    # 系列优先级: 自定义 > E6 > E12 > E24 > E96 > 未知
                    series_priority = {"自定义": 5, "E6": 4, "E12": 3, "E24": 2, "E96": 1, "未知": 0}
                    series_source = series1 if series_priority[series1] > series_priority[series2] else series2
                    results.append(([r1_rounded, r2_rounded], series_value_rounded, "串联", series_source))
            
            # 遍历两个电阻的所有组合用于并联计算（只使用<=1000Ω的电阻）
            parallel_series = [r for r in series if r <= 1000]
            for r1, r2 in itertools.combinations(parallel_series, 2):
                r1_rounded = round(r1, 3)  # 保留三位小数
                r2_rounded = round(r2, 3)  # 保留三位小数
                
                # 并联计算 - 已经过滤了<=1000的电阻值
                if r1_rounded != 0 and r2_rounded != 0:
                    parallel_value = 1 / (1 / r1_rounded + 1 / r2_rounded)
                    parallel_value_rounded = round(parallel_value, 3)  # 保留三位小数
                    error_parallel = abs(parallel_value_rounded - target) / target
                    if error_parallel <= precision:
                        # 确定电阻的来源系列（取较高精度的系列）
                        r1_original = next((key for key in resistor_to_series if abs(key - r1) < 1e-6), None)
                        r2_original = next((key for key in resistor_to_series if abs(key - r2) < 1e-6), None)
                        series1 = resistor_to_series.get(r1_original, "未知")
                        series2 = resistor_to_series.get(r2_original, "未知")
                        
                        # 系列优先级: 自定义 > E6 > E12 > E24 > E96 > 未知
                        series_priority = {"自定义": 5, "E6": 4, "E12": 3, "E24": 2, "E96": 1, "未知": 0}
                        series_source = series1 if series_priority[series1] > series_priority[series2] else series2
                        results.append(([r1_rounded, r2_rounded], parallel_value_rounded, "并联", series_source))
            
            return results
        
        # 使用构建的电阻值列表进行计算
        results = calculate_combinations(target, precision, calculation_series)
        
        if results:
            # 按照系列来源分组结果
            results_by_series = {}
            total_count = 0
            for combination, value, method, series_source in results:
                if series_source not in results_by_series:
                    results_by_series[series_source] = []
                # 使用排序后的组合作为键, 避免重复
                sorted_combination = sorted(combination)
                result_tuple = (sorted_combination, value, method)
                if result_tuple not in results_by_series[series_source]:
                    results_by_series[series_source].append(result_tuple)
                    total_count += 1
            
            # 按照系列优先级排序输出
            series_order = ["自定义", "E6", "E12", "E24", "E96", "未知"]
            ordered_series = sorted(results_by_series.keys(), key=lambda x: series_order.index(x) if x in series_order else len(series_order))
            
            # 构建输出文本
            result_text = f"目标值: {target} kΩ, 精度 ±{precision * 100:.2f}%\n\n"
            result_text += f"共找到 {total_count} 组替代方案:\n\n"
            
            for series_source in ordered_series:
                series_results = results_by_series[series_source]
                if series_results:
                    result_text += f"{series_source}系列: \n"
                    for combination, value, method in series_results:
                        result_text += f"{method}：{combination} → {value:.3f} kΩ\n"
                    result_text += "\n"
            
            # 移除最后一个空行
            if result_text.endswith("\n\n"):
                result_text = result_text[:-2]
            
            return result_text, total_count
        
        return f"目标值：{target} kΩ, 精度 ±{precision * 100:.2f}%\n\n未找到合适的电阻组合。", 0
    
    def show_about_info(self):
        """显示程序相关信息、版本和作者"""
        about_info = """
DCDC电压输出设计+元件替代降本工具
版本: 1.0
作者: 谭树杰

DCDC分压电路计算功能：
- 根据输出电压和反馈电压计算所需的电阻组合
- 自带E6、E12、E24、E96电阻系列
- 支持自定义电阻值
- RB电阻优选固定值序列, 可由自定义电阻加入
- 动态误差调整, 优化E96系列计算
- 替代元器件反推功能, 通过两颗其他值的元器件拼出目标数值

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

class WinGUI(Tk):
    def __init__(self):
        super().__init__()
        self.__win()
        self.tk_label_frame_元器件设置区 = self.__tk_label_frame_元器件设置区(self)
        self.tk_input_自定义元件值输入框 = self.__tk_input_自定义元件值输入框( self.tk_label_frame_元器件设置区) 
        self.tk_label_启用哪些库 = self.__tk_label_启用哪些库( self.tk_label_frame_元器件设置区) 
        self.tk_check_button_是否启用E6 = self.__tk_check_button_是否启用E6( self.tk_label_frame_元器件设置区) 
        self.tk_check_button_是否启用E12 = self.__tk_check_button_是否启用E12( self.tk_label_frame_元器件设置区) 
        self.tk_check_button_是否启用E24 = self.__tk_check_button_是否启用E24( self.tk_label_frame_元器件设置区) 
        self.tk_check_button_是否启用E96 = self.__tk_check_button_是否启用E96( self.tk_label_frame_元器件设置区) 
        self.tk_check_button_是否启用自定义 = self.__tk_check_button_是否启用自定义( self.tk_label_frame_元器件设置区) 
        self.tk_label_提示 = self.__tk_label_提示(self)
        self.tk_label_frame_计算参数设置区 = self.__tk_label_frame_计算参数设置区(self)
        self.tk_label_输出电压 = self.__tk_label_输出电压( self.tk_label_frame_计算参数设置区) 
        self.tk_input_VOUT电压输入设置 = self.__tk_input_VOUT电压输入设置( self.tk_label_frame_计算参数设置区) 
        self.tk_button_快速输入VOUT_1_0 = self.__tk_button_快速输入VOUT_1_0( self.tk_label_frame_计算参数设置区) 
        self.tk_button_快速输入VOUT_1_2 = self.__tk_button_快速输入VOUT_1_2( self.tk_label_frame_计算参数设置区) 
        self.tk_button_快速输入VOUT_1_8 = self.__tk_button_快速输入VOUT_1_8( self.tk_label_frame_计算参数设置区) 
        self.tk_button_快速输入VOUT_3_3 = self.__tk_button_快速输入VOUT_3_3( self.tk_label_frame_计算参数设置区) 
        self.tk_button_快速输入VOUT_5_0 = self.__tk_button_快速输入VOUT_5_0( self.tk_label_frame_计算参数设置区) 
        self.tk_label_基准VFB = self.__tk_label_基准VFB( self.tk_label_frame_计算参数设置区) 
        self.tk_input_VFB电压输入 = self.__tk_input_VFB电压输入( self.tk_label_frame_计算参数设置区) 
        self.tk_button_快速输入VFB_0_6 = self.__tk_button_快速输入VFB_0_6( self.tk_label_frame_计算参数设置区) 
        self.tk_button_快速输入VFB_0_8 = self.__tk_button_快速输入VFB_0_8( self.tk_label_frame_计算参数设置区) 
        self.tk_button_快速输入VFB_1_0 = self.__tk_button_快速输入VFB_1_0( self.tk_label_frame_计算参数设置区) 
        self.tk_label_输出误差 = self.__tk_label_输出误差( self.tk_label_frame_计算参数设置区) 
        self.tk_input_精度误差输入 = self.__tk_input_精度误差输入( self.tk_label_frame_计算参数设置区) 
        self.tk_button_误差输入0_1 = self.__tk_button_误差输入0_1( self.tk_label_frame_计算参数设置区) 
        self.tk_button_误差输入1 = self.__tk_button_误差输入1( self.tk_label_frame_计算参数设置区) 
        self.tk_button_误差输入2 = self.__tk_button_误差输入2( self.tk_label_frame_计算参数设置区) 
        self.tk_button_开始计算 = self.__tk_button_开始计算(self)
        self.tk_label_frame_参数示意区 = self.__tk_label_frame_参数示意区(self)
        self.tk_label_RT示意图 = self.__tk_label_RT示意图( self.tk_label_frame_参数示意区) 
        self.tk_canvas_RT = self.__tk_canvas_RT( self.tk_label_frame_参数示意区) 
        self.tk_canvas_RB = self.__tk_canvas_RB( self.tk_label_frame_参数示意区) 
        self.tk_label_RB示意图 = self.__tk_label_RB示意图( self.tk_label_frame_参数示意区) 
        self.tk_label_输出电压示意图 = self.__tk_label_输出电压示意图( self.tk_label_frame_参数示意区) 
        self.tk_label_GND示意图 = self.__tk_label_GND示意图( self.tk_label_frame_参数示意区) 
        self.tk_label_VFB示意图 = self.__tk_label_VFB示意图( self.tk_label_frame_参数示意区) 
        self.tk_canvas_横线 = self.__tk_canvas_横线( self.tk_label_frame_参数示意区) 
        self.tk_canvas_竖线 = self.__tk_canvas_竖线( self.tk_label_frame_参数示意区) 
        self.tk_label_frame_拆解单个元件值功能区 = self.__tk_label_frame_拆解单个元件值功能区(self)
        self.tk_label_待分解的单个阻值 = self.__tk_label_待分解的单个阻值( self.tk_label_frame_拆解单个元件值功能区) 
        self.tk_input_待拆解元件值输入 = self.__tk_input_待拆解元件值输入( self.tk_label_frame_拆解单个元件值功能区) 
        self.tk_label_电阻单位 = self.__tk_label_电阻单位( self.tk_label_frame_拆解单个元件值功能区) 
        self.tk_label_拆解精度 = self.__tk_label_拆解精度( self.tk_label_frame_拆解单个元件值功能区) 
        self.tk_input_待拆解元件精度输入 = self.__tk_input_待拆解元件精度输入( self.tk_label_frame_拆解单个元件值功能区) 
        self.tk_button_拆解计算精度1 = self.__tk_button_拆解计算精度1( self.tk_label_frame_拆解单个元件值功能区) 
        self.tk_button_开始拆解计算 = self.__tk_button_开始拆解计算( self.tk_label_frame_拆解单个元件值功能区) 
        self.tk_button_拆解计算精度2 = self.__tk_button_拆解计算精度2( self.tk_label_frame_拆解单个元件值功能区) 
        self.tk_button_拆解计算精度5 = self.__tk_button_拆解计算精度5( self.tk_label_frame_拆解单个元件值功能区) 
        self.tk_label_精度单位 = self.__tk_label_精度单位( self.tk_label_frame_拆解单个元件值功能区) 
        self.tk_button_程序说明 = self.__tk_button_程序说明(self)
    def __win(self):
        self.title("DCDC设计&元件替代计算工具_2025.1.22")
        # 设置窗口大小、居中
        width = 800
        height = 600
        screenwidth = self.winfo_screenwidth()
        screenheight = self.winfo_screenheight()
        geometry = '%dx%d+%d+%d' % (width, height, (screenwidth - width) / 2, (screenheight - height) / 2)
        self.geometry(geometry)
        
        self.resizable(width=False, height=False)
        
    def scrollbar_autohide(self,vbar, hbar, widget):
        """自动隐藏滚动条"""
        def show():
            if vbar: vbar.lift(widget)
            if hbar: hbar.lift(widget)
        def hide():
            if vbar: vbar.lower(widget)
            if hbar: hbar.lower(widget)
        hide()
        widget.bind("<Enter>", lambda e: show())
        if vbar: vbar.bind("<Enter>", lambda e: show())
        if vbar: vbar.bind("<Leave>", lambda e: hide())
        if hbar: hbar.bind("<Enter>", lambda e: show())
        if hbar: hbar.bind("<Leave>", lambda e: hide())
        widget.bind("<Leave>", lambda e: hide())
    
    def v_scrollbar(self,vbar, widget, x, y, w, h, pw, ph):
        widget.configure(yscrollcommand=vbar.set)
        vbar.config(command=widget.yview)
        vbar.place(relx=(w + x) / pw, rely=y / ph, relheight=h / ph, anchor='ne')
    def h_scrollbar(self,hbar, widget, x, y, w, h, pw, ph):
        widget.configure(xscrollcommand=hbar.set)
        hbar.config(command=widget.xview)
        hbar.place(relx=x / pw, rely=(y + h) / ph, relwidth=w / pw, anchor='sw')
    def create_bar(self,master, widget,is_vbar,is_hbar, x, y, w, h, pw, ph):
        vbar, hbar = None, None
        if is_vbar:
            vbar = Scrollbar(master)
            self.v_scrollbar(vbar, widget, x, y, w, h, pw, ph)
        if is_hbar:
            hbar = Scrollbar(master, orient="horizontal")
            self.h_scrollbar(hbar, widget, x, y, w, h, pw, ph)
        self.scrollbar_autohide(vbar, hbar, widget)
    def __tk_label_frame_元器件设置区(self,parent):
        frame = LabelFrame(parent,text="元器件范围",)
        frame.place(x=20, y=30, width=475, height=120)
        return frame
    def __tk_input_自定义元件值输入框(self,parent):
        ipt = Entry(parent, )
        ipt.insert(0, "10,47,100")  # 预填入示例值
        ipt.place(x=114, y=10, width=340, height=30)
        return ipt
    def __tk_label_启用哪些库(self,parent):
        label = Label(parent,text="启用系列: ",anchor="center", )
        label.place(x=43, y=55, width=62, height=30)
        return label
    def __tk_check_button_是否启用E6(self,parent):
        # 创建变量并设置初始值为1（选中）
        var = IntVar(value=1)
        cb = Checkbutton(parent,text="E6系列", variable=var)
        cb.place(x=111, y=55, width=61, height=30)
        # 保存变量引用
        cb.var = var
        return cb
    def __tk_check_button_是否启用E12(self,parent):
        # 创建变量并设置初始值为0（未选中）
        var = IntVar(value=0)
        cb = Checkbutton(parent,text="E12系列", variable=var)
        cb.place(x=195, y=55, width=70, height=30)
        # 保存变量引用
        cb.var = var
        return cb
    def __tk_check_button_是否启用E24(self,parent):
        # 创建变量并设置初始值为0（未选中）
        var = IntVar(value=0)
        cb = Checkbutton(parent,text="E24系列", variable=var)
        cb.place(x=290, y=55, width=70, height=30)
        # 保存变量引用
        cb.var = var
        return cb
    def __tk_check_button_是否启用E96(self,parent):
        # 创建变量并设置初始值为0（未选中）
        var = IntVar(value=0)
        cb = Checkbutton(parent,text="E96系列", variable=var)
        cb.place(x=384, y=55, width=70, height=30)
        # 保存变量引用
        cb.var = var
        return cb
    def __tk_check_button_是否启用自定义(self,parent):
        # 创建变量并设置初始值为1（选中）
        var = IntVar(value=1)
        cb = Checkbutton(parent,text="自定义元件值: ", variable=var)
        cb.place(x=2, y=10, width=110, height=30)
        # 保存变量引用
        cb.var = var
        return cb
    def __tk_label_提示(self,parent):
        # 删除输入格式提示标签, 直接返回None
        return None
    def __tk_label_frame_计算参数设置区(self,parent):
        frame = LabelFrame(parent,text="设定条件",)
        frame.place(x=20, y=158, width=381, height=325)
        return frame
    def __tk_label_输出电压(self,parent):
        label = Label(parent,text="VOUT:",anchor="center", )
        label.place(x=20, y=20, width=50, height=30)
        return label
    def __tk_input_VOUT电压输入设置(self,parent):
        ipt = Entry(parent, )
        ipt.place(x=80, y=20, width=289, height=30)
        return ipt
    def __tk_button_快速输入VOUT_1_0(self,parent):
        btn = Button(parent, text="1.0V", takefocus=False,)
        btn.place(x=80, y=60, width=50, height=30)
        return btn
    def __tk_button_快速输入VOUT_1_2(self,parent):
        btn = Button(parent, text="1.2V", takefocus=False,)
        btn.place(x=140, y=60, width=50, height=30)
        return btn
    def __tk_button_快速输入VOUT_1_8(self,parent):
        btn = Button(parent, text="1.8V", takefocus=False,)
        btn.place(x=200, y=60, width=50, height=30)
        return btn
    def __tk_button_快速输入VOUT_3_3(self,parent):
        btn = Button(parent, text="3.3V", takefocus=False,)
        btn.place(x=260, y=60, width=50, height=30)  # 调整y坐标为60, 与其他按钮对齐
        return btn
    def __tk_button_快速输入VOUT_5_0(self,parent):
        btn = Button(parent, text="5.0V", takefocus=False,)
        btn.place(x=320, y=60, width=50, height=30)  # 调整y坐标为60, 与其他按钮对齐
        return btn
    def __tk_label_基准VFB(self,parent):
        label = Label(parent,text="VFB:",anchor="center", )
        label.place(x=20, y=110, width=50, height=30)
        return label
    def __tk_input_VFB电压输入(self,parent):
        ipt = Entry(parent, )
        ipt.place(x=80, y=110, width=195, height=30)
        return ipt
    def __tk_button_快速输入VFB_0_6(self,parent):
        btn = Button(parent, text="0.6V", takefocus=False,)
        btn.place(x=80, y=150, width=50, height=30)
        return btn
    def __tk_button_快速输入VFB_0_8(self,parent):
        btn = Button(parent, text="0.8V", takefocus=False,)
        btn.place(x=155, y=150, width=50, height=30)
        return btn
    def __tk_button_快速输入VFB_1_0(self,parent):
        btn = Button(parent, text="1.0V", takefocus=False,)
        btn.place(x=225, y=150, width=50, height=30)
        return btn
    def __tk_label_输出误差(self,parent):
        label = Label(parent,text="误差:",anchor="center", )
        label.place(x=20, y=210, width=50, height=30)
        return label
    def __tk_input_精度误差输入(self,parent):
        ipt = Entry(parent, )
        ipt.place(x=80, y=210, width=195, height=30)
        return ipt
    def __tk_button_误差输入0_1(self,parent):
        btn = Button(parent, text="0.1%", takefocus=False,)
        btn.place(x=85, y=250, width=50, height=30)
        return btn
    def __tk_button_误差输入1(self,parent):
        btn = Button(parent, text="1%", takefocus=False,)
        btn.place(x=155, y=250, width=50, height=30)
        return btn
    def __tk_button_误差输入2(self,parent):
        btn = Button(parent, text="2%", takefocus=False,)
        btn.place(x=225, y=250, width=50, height=30)
        return btn
    def __tk_button_开始计算(self,parent):
        btn = Button(parent, text="==开始计算==", takefocus=False, style="Green.TButton")
        btn.place(x=115, y=505, width=166, height=55)
        return btn
    def __tk_label_RT示意图(self,parent):
        label = Label(parent,text="<-RT",anchor="center", )
        label.place(x=130, y=35, width=50, height=30)
        return label
    def __tk_canvas_RT(self,parent):
        canvas = Canvas(parent,bg="#aaa")
        canvas.place(x=82, y=0, width=48, height=100)
        return canvas
    def __tk_canvas_RB(self,parent):
        canvas = Canvas(parent,bg="#aaa")
        canvas.place(x=82, y=118, width=48, height=100)
        return canvas
    def __tk_label_RB示意图(self,parent):
        label = Label(parent,text="<-RB",anchor="center", )
        label.place(x=130, y=150, width=50, height=30)
        return label
    def __tk_label_输出电压示意图(self,parent):
        label = Label(parent,text="--Vout电压",anchor="center", )
        label.place(x=130, y=0, width=65, height=30)
        return label
    def __tk_label_GND示意图(self,parent):
        label = Label(parent,text="--GND",anchor="center", )
        label.place(x=130, y=200, width=50, height=30)
        return label
    def __tk_label_VFB示意图(self,parent):
        label = Label(parent,text="VFB电压--",anchor="center", )
        label.place(x=14, y=86, width=60, height=30)
        return label
    def __tk_label_frame_参数示意区(self,parent):
        frame = LabelFrame(parent,text="参数示意区",)
        frame.place(x=535, y=19, width=220, height=260)
        return frame
    def __tk_canvas_横线(self,parent):
        canvas = Canvas(parent,bg="#aaa")
        canvas.place(x=8, y=108, width=100, height=5)
        return canvas
    def __tk_canvas_竖线(self,parent):
        canvas = Canvas(parent,bg="#aaa")
        canvas.place(x=104, y=98, width=5, height=22)
        return canvas
    def __tk_label_frame_拆解单个元件值功能区(self,parent):
        frame = LabelFrame(parent,text="替代电阻计算功能",)
        frame.place(x=416, y=299, width=360, height=290)
        return frame
    def __tk_label_待分解的单个阻值(self,parent):
        label = Label(parent,text="电阻值:",anchor="center", )
        label.place(x=30, y=19, width=50, height=30)
        return label
    def __tk_input_待拆解元件值输入(self,parent):
        ipt = Entry(parent, )
        ipt.place(x=112, y=18, width=150, height=30)
        return ipt
    def __tk_label_电阻单位(self,parent):
        label = Label(parent,text="kΩ",anchor="center", )
        label.place(x=275, y=20, width=50, height=30)
        return label
    def __tk_label_拆解精度(self,parent):
        label = Label(parent,text="精度:",anchor="center", )
        label.place(x=29, y=86, width=50, height=30)
        return label
    def __tk_input_待拆解元件精度输入(self,parent):
        ipt = Entry(parent, )
        ipt.place(x=112, y=87, width=150, height=30)
        return ipt
    def __tk_button_拆解计算精度1(self,parent):
        btn = Button(parent, text="±1%", takefocus=False,)
        btn.place(x=115, y=135, width=50, height=30)
        return btn
    def __tk_button_开始拆解计算(self,parent):
        btn = Button(parent, text="替代方案", takefocus=False,)
        btn.place(x=139, y=188, width=89, height=46)
        return btn
    def __tk_button_拆解计算精度2(self,parent):
        btn = Button(parent, text="±2%", takefocus=False,)
        btn.place(x=177, y=135, width=50, height=30)
        return btn
    def __tk_button_拆解计算精度5(self,parent):
        btn = Button(parent, text="±5%", takefocus=False,)
        btn.place(x=240, y=135, width=50, height=30)
        return btn
    def __tk_label_精度单位(self,parent):
        label = Label(parent,text="%",anchor="center", )
        label.place(x=275, y=89, width=50, height=30)
        return label
    def __tk_button_程序说明(self,parent):
        btn = Button(parent, text="关于", takefocus=False,)
        btn.place(x=23, y=547, width=50, height=30)
        return btn

class Win(WinGUI):
    def __init__(self, controller):
        self.ctl = controller
        super().__init__()
        self.__event_bind()
        self.__style_config()
        self.ctl.init(self)
    
    def __event_bind(self):
        pass
    
    def __style_config(self):
        # 创建样式, 为开始按钮添加浅绿色背景
        style = Style()
        style.configure("Green.TButton", background="#90EE90")

if __name__ == "__main__":
    # 创建控制器
    controller = AppController()
    # 创建窗口
    win = Win(controller)
    # 运行主循环
    win.mainloop()