# DCDC电阻计算器需求文档和使用说明书
# DCDC Resistor Calculator Requirements Document and User Manual

## 1. 需求文档
## 1. Requirements Document

### 1.1 功能需求
### 1.1 Functional Requirements

1. **核心功能**：计算DCDC电源的分压电阻RT组合
1. **Core Function**：Calculate voltage divider resistor RT combinations for DCDC power supplies
2. **RB电阻**：使用固定序列值：[4.7, 10, 22, 47, 100]kΩ
2. **RB Resistors**：Use fixed sequence values: [4.7, 10, 22, 47, 100]kΩ
3. **RT电阻**：支持三种组合方式：
3. **RT Resistors**：Support three combination methods:
   - 单颗电阻（优先级最高）
   - Single resistor (highest priority)
   - 两颗电阻串联
   - Two resistors in series
   - 两颗电阻并联
   - Two resistors in parallel
4. **电阻来源**：RT电阻来自E6系列及其衍生值
4. **Resistor Source**：RT resistors from E6 series and its derivatives
5. **电压范围**：
5. **Voltage Range**：
   - 目标输出电压(Vout)：5V、3.3V、1.8V、1.2V、1.0V、0.9V
   - Target output voltage (Vout): 5V, 3.3V, 1.8V, 1.2V, 1.0V, 0.9V
   - 反馈参考电压(VFB)：0.6V、0.8V、1.0V、1.2V
   - Feedback reference voltage (VFB): 0.6V, 0.8V, 1.0V, 1.2V
6. **误差要求**：电压输出允许误差：-1%到3%
6. **Error Requirement**：Allowable output voltage error: -1% to 3%
7. **排序规则**：
7. **Sorting Rules**：
   - Vout零误差 > 正误差 > 负误差
   - Vout zero error > positive error > negative error
   - 优先标准：RT使用电阻数量少（单颗优先） > Vout误差最小 > RT使用电阻种类少 > 常用电阻值
   - Priority criteria: Fewer RT resistors (single resistor优先) > minimum Vout error > fewer RT resistor types > common resistor values
8. **输出格式**：
8. **Output Format**：
   - 制表格式：清晰的表格显示
   - Tabular format: Clear table display
   - 详细格式：逐条详细说明
   - Detailed format: Itemized detailed explanation
9. **导出功能**：导出结果到TXT文件
9. **Export Function**：Export results to TXT files

### 1.2 技术需求
### 1.2 Technical Requirements

1. **E6电阻系列**：生成完整的E6系列电阻值
1. **E6 Resistor Series**：Generate complete E6 series resistor values
2. **浮点数精度**：确保电阻值计算准确，无精度误差
2. **Floating-point Precision**：Ensure accurate resistor value calculations without precision errors
3. **组合计算**：正确计算电阻的串联和并联值
3. **Combination Calculation**：Correctly calculate series and parallel resistor values
4. **误差计算**：准确计算输出电压误差
4. **Error Calculation**：Accurately calculate output voltage error
5. **排序算法**：实现多维度排序逻辑
5. **Sorting Algorithm**：Implement multi-dimensional sorting logic
6. **文件导出**：生成格式良好的TXT文件
6. **File Export**：Generate well-formatted TXT files
7. **代码可读性**：清晰的代码结构和注释
7. **Code Readability**：Clear code structure and comments

## 2. 使用说明书
## 2. User Manual

### 2.1 安装和运行
### 2.1 Installation and Running

1. **环境要求**：Python 3.6+
1. **Environment Requirements**：Python 3.6+
2. **运行方式**：
2. **Running Method**：
   ```bash
   python3 dcdc_resistor_calculator_v01.py
   ```

### 2.2 核心功能使用
### 2.2 Core Function Usage

#### 2.2.1 计算DCDC电阻
#### 2.2.1 Calculate DCDC Resistors

**函数调用**：
**Function Call**：
```python
from dcdc_resistor_calculator_v01 import calculate_dcdc_resistors

# 计算Vout=3.3V, VFB=0.8V的电阻组合
# Calculate resistor combinations for Vout=3.3V, VFB=0.8V
results = calculate_dcdc_resistors(vout=3.3, vfb=0.8)
```

**参数说明**：
**Parameter Description**：
- `vout`：目标输出电压（V）
- `vout`：Target output voltage (V)
- `vfb`：反馈参考电压（V）
- `vfb`：Feedback reference voltage (V)
- `custom_e6`：自定义E6电阻列表（可选）
- `custom_e6`：Custom E6 resistor list (optional)
- `custom_rb`：自定义RB电阻列表（可选）
- `custom_rb`：Custom RB resistor list (optional)

**返回值**：
**Return Value**：
- 包含电阻组合信息的字典列表
- List of dictionaries containing resistor combination information

#### 2.2.2 格式化输出结果
#### 2.2.2 Format Output Results

**函数调用**：
**Function Call**：
```python
from dcdc_resistor_calculator_v01 import format_results

# 格式化输出结果
# Format output results
format_results(results, vout=3.3, vfb=0.8)
```

**参数说明**：
**Parameter Description**：
- `results`：计算结果列表
- `results`：List of calculation results
- `vout`：目标输出电压（V）
- `vout`：Target output voltage (V)
- `vfb`：反馈参考电压（V）
- `vfb`：Feedback reference voltage (V)

#### 2.2.3 导出结果到TXT
#### 2.2.3 Export Results to TXT

**函数调用**：
**Function Call**：
```python
from dcdc_resistor_calculator_v01 import export_results_to_txt

# 导出结果到TXT文件
# Export results to TXT file
export_results_to_txt(results, vout=3.3, vfb=0.8)
```

**参数说明**：
**Parameter Description**：
- `results`：计算结果列表
- `results`：List of calculation results
- `vout`：目标输出电压（V）
- `vout`：Target output voltage (V)
- `vfb`：反馈参考电压（V）
- `vfb`：Feedback reference voltage (V)

### 2.3 测试用例
### 2.3 Test Cases

**默认测试**：
**Default Tests**：
运行脚本时，会自动测试所有Vout和VFB的组合：
When running the script, it will automatically test all Vout and VFB combinations:
- Vout：5.0V, 3.3V, 1.8V, 1.2V, 1.0V, 0.9V
- Vout：5.0V, 3.3V, 1.8V, 1.2V, 1.0V, 0.9V
- VFB：0.6V, 0.8V, 1.0V, 1.2V
- VFB：0.6V, 0.8V, 1.0V, 1.2V

**总计**：24个测试用例
**Total**：24 test cases

## 3. 技术实现说明
## 3. Technical Implementation Description

### 3.1 E6电阻系列生成
### 3.1 E6 Resistor Series Generation

E6系列电阻值由基础值和倍率计算得到：
E6 series resistor values are calculated from base values and multipliers:
- **基础值**：[1.0, 2.2, 3.3, 4.7, 6.8]
- **Base Values**：[1.0, 2.2, 3.3, 4.7, 6.8]
- **倍率**：1, 10, 100, 1000
- **Multipliers**：1, 10, 100, 1000
- **生成范围**：1kΩ到1MΩ
- **Generation Range**：1kΩ to 1MΩ

**浮点数精度处理**：
**Floating-point Precision Handling**：
- 对于整数倍的电阻值，确保输出为整数格式
- For integer multiple resistor values, ensure integer format output
- 对于非整数，保留一位小数
- For non-integers, keep one decimal place
- 避免浮点数精度误差（如220.00000000000003）
- Avoid floating-point precision errors (e.g., 220.00000000000003)

### 3.2 电阻组合计算
### 3.2 Resistor Combination Calculation

1. **单颗电阻**：直接使用E6系列电阻值
1. **Single Resistor**：Directly use E6 series resistor values
2. **串联电阻**：R = R1 + R2
2. **Series Resistors**：R = R1 + R2
3. **并联电阻**：R = (R1 × R2) / (R1 + R2)
3. **Parallel Resistors**：R = (R1 × R2) / (R1 + R2)

**并联电阻倍率限制**：避免电阻值差异过大（倍率超过200倍）
**Parallel Resistor Ratio Limit**：Avoid excessive resistor value differences (ratio exceeding 200x)

### 3.3 误差计算
### 3.3 Error Calculation

- **实际输出电压**：Vout_actual = VFB × (1 + RT / RB)
- **Actual Output Voltage**：Vout_actual = VFB × (1 + RT / RB)
- **误差计算**：
- **Error Calculation**：
  - 误差(mV) = (Vout_actual - Vout_target) × 1000
  - Error (mV) = (Vout_actual - Vout_target) × 1000
  - 误差(%) = (Vout_actual - Vout_target) / Vout_target × 100
  - Error (%) = (Vout_actual - Vout_target) / Vout_target × 100

### 3.4 排序逻辑
### 3.4 Sorting Logic

排序键优先级（从高到低）：
Sorting key priority (from highest to lowest)：
1. **电阻数量**：单颗电阻优先
1. **Number of Resistors**：Single resistor priority
2. **误差类型**：零误差 > 正误差 > 负误差
2. **Error Type**：Zero error > positive error > negative error
3. **误差绝对值**：越小越好
3. **Absolute Error**：Smaller is better
4. **电阻种类数**：越少越好
4. **Number of Resistor Types**：Fewer is better
5. **常用程度**：常用电阻值得分更高
5. **Commonness**：Higher score for common resistor values

### 3.5 文件导出格式
### 3.5 File Export Format

**TXT文件内容**：
**TXT File Content**：
- 标题和说明
- Title and description
- 制表格式结果（表格形式）
- Tabular format results (table form)
- 详细格式结果（逐条说明）
- Detailed format results (itemized explanation)
- 统计信息
- Statistical information

## 4. 常见问题解答
## 4. Frequently Asked Questions

### 4.1 为什么会出现浮点数精度问题？
### 4.1 Why do floating-point precision issues occur?

**问题**：计算电阻值时出现220.00000000000003这样的精度误差
**Question**：Precision errors like 220.00000000000003 occur when calculating resistor values

**原因**：Python中的浮点数计算存在精度限制，特别是在乘法和除法运算中
**Reason**：Floating-point calculations in Python have precision limitations, especially in multiplication and division operations

**解决方案**：
**Solution**：
- 对计算结果进行四舍五入处理
- Round calculation results
- 对于整数倍的情况，强制转换为整数格式
- For integer multiples, force conversion to integer format
- 对于非整数，保留一位小数
- For non-integers, keep one decimal place

### 4.2 如何选择合适的电阻组合？
### 4.2 How to choose the right resistor combination?

**建议**：
**Suggestions**：
1. **优先选择单颗电阻**：简化电路设计，减少元件数量
1. **Prioritize single resistors**：Simplify circuit design and reduce component count
2. **其次选择串联组合**：通常比并联更稳定
2. **Second choice: series combination**：Usually more stable than parallel
3. **最后选择并联组合**：适用于需要特定阻值的情况
3. **Last choice: parallel combination**：Suitable for cases requiring specific resistance values
4. **考虑误差**：选择误差较小的组合
4. **Consider error**：Choose combinations with smaller errors
5. **考虑常用值**：优先选择常用电阻值，如10kΩ、47kΩ、100kΩ
5. **Consider common values**：Prioritize common resistor values such as 10kΩ, 47kΩ, 100kΩ

### 4.3 如何自定义电阻值？
### 4.3 How to customize resistor values?

**方法**：
**Methods**：
- 修改`E6_BASE`变量自定义基础E6值
- Modify `E6_BASE` variable to customize base E6 values
- 使用`custom_e6`参数传入自定义E6电阻列表
- Use `custom_e6` parameter to pass custom E6 resistor list
- 使用`custom_rb`参数传入自定义RB电阻列表
- Use `custom_rb` parameter to pass custom RB resistor list

## 5. 版本历史
## 5. Version History

### V0.1
### V0.1
- 初始版本
- Initial version
- 支持电阻串联和并联组合
- Support resistor series and parallel combinations
- 实现基本计算和排序功能
- Implement basic calculation and sorting functions
- 支持TXT文件导出
- Support TXT file export

### V0.2
### V0.2
- 添加单颗电阻支持，优先级最高
- Add single resistor support with highest priority
- 修复浮点数精度问题
- Fix floating-point precision issues
- 优化输出格式
- Optimize output format
- 修复术语错误（"精度" → "误差"）
- Fix terminology error ("精度" → "误差")
