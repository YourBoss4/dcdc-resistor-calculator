from dcdc_resistor_calculator_v01 import generate_rt_candidates, calculate_actual_vout, calculate_voltage_error

# 测试单颗电阻是否被正确生成
print("=== 测试单颗电阻生成 ===")
candidates = generate_rt_candidates()

# 统计单颗电阻的数量
single_resistor_count = 0
for val, method, resistors in candidates:
    if method == "单颗":
        single_resistor_count += 1
        # 打印前几个单颗电阻
        if single_resistor_count <= 10:
            print(f"单颗电阻: {val} kΩ")

print(f"\n总共生成 {single_resistor_count} 个单颗电阻候选值")
print(f"总共生成 {len(candidates)} 个候选值")

# 测试单颗电阻是否满足误差要求
print("\n=== 测试单颗电阻误差 ===")

# 测试用例: Vout=2.0V, VFB=1.0V, RB=10kΩ
vout = 2.0
vfb = 1.0
rb = 10

print(f"测试条件: Vout={vout}V, VFB={vfb}V, RB={rb}kΩ")
print("理想RT值: ", (vout/vfb - 1) * rb, "kΩ")

# 检查单颗电阻的误差
single_resistor_results = []
for val, method, resistors in candidates:
    if method == "单颗":
        actual_vout = calculate_actual_vout(vfb, val, rb)
        error_mv, error_percent = calculate_voltage_error(actual_vout, vout)
        # 检查误差是否在允许范围内
        if -1 <= error_percent <= 3:
            single_resistor_results.append((val, actual_vout, error_percent))

print(f"\n符合误差要求的单颗电阻: {len(single_resistor_results)} 个")
for val, actual_vout, error_percent in single_resistor_results:
    print(f"RT={val}kΩ, 实际Vout={actual_vout:.3f}V, 误差={error_percent:.2f}%")
