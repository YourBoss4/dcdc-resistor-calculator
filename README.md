# DCDC电阻计算器
# DCDC Resistor Calculator

## 项目简介
## Project Introduction

DCDC电阻计算器是一个用于计算DCDC电源分压电阻的工具，支持单颗电阻、串联和并联组合，能够根据目标输出电压和反馈参考电压自动计算最佳的电阻组合方案。

The DCDC Resistor Calculator is a tool for calculating voltage divider resistors for DCDC power supplies, supporting single resistors, series and parallel combinations, and automatically calculating optimal resistor combinations based on target output voltage and feedback reference voltage.

## 功能特性
## Features

- **多电阻组合支持**：单颗电阻（优先级最高）、两颗电阻串联、两颗电阻并联
- **Multi-resistor combination support**：Single resistor (highest priority), two resistors in series, two resistors in parallel
- **E6电阻系列**：基于E6系列及其衍生值生成电阻候选值
- **E6 resistor series**：Generate resistor candidates based on E6 series and its derivatives
- **广泛的电压范围**：支持多种目标输出电压和反馈参考电压
- **Wide voltage range**：Support multiple target output voltages and feedback reference voltages
- **精确的误差计算**：电压输出允许误差范围为-1%到3%
- **Accurate error calculation**：Allowable output voltage error range from -1% to 3%
- **智能排序**：基于电阻数量、误差类型、误差大小等多维度排序
- **Intelligent sorting**：Multi-dimensional sorting based on number of resistors, error type, error magnitude, etc.
- **双语输出**：支持中英文双语输出和导出
- **Bilingual output**：Support Chinese and English bilingual output and export
- **TXT文件导出**：将计算结果导出为格式良好的TXT文件
- **TXT file export**：Export calculation results to well-formatted TXT files

## 设计思路
## Design Concept

### 电阻生成策略
### Resistor Generation Strategy

1. **E6电阻系列（刻意设计，详见 [docs/DESIGN_DECISIONS.md](docs/DESIGN_DECISIONS.md)）**：
   - DCDC 分压专用基值：`[1.0, 2.2, 3.3, 4.7, 6.8]`（刻意不含 `1.5`）
   - 元器件拆解完整基值：`[1.0, 1.5, 2.2, 3.3, 4.7, 6.8]`（含 `1.5`）
2. **统一算法真源 (`core/`)**：已融合 `HW_clac` 的 `core/dcdc_core.py` 与 `core/inventory.py`（支持 `R50W_E24_plus` 等真实库存库、`4R7`/`2K2`/`470Ω` 丝印单位解析、并联优先、不对称误差窗口 `[-1%, +tol%]` 与 `tol=0` 严格模式）
3. **四大功能合一**：DCDC 分压设计、元器件拆解、K 比例设计（基础多档位 + 高级串/并/三并）、电阻逆推降本（手动勾选系列、并联比上限 `2000×`）

### 计算逻辑
### Calculation Logic

1. **理想值计算**：根据目标输出电压和反馈参考电压计算理想的k值（k = RT/RB）
2. **不对称误差评估**：正误差允许至 `+tol%`（走线 IR 压降裕量），负误差下界固定 `-1%`，`tol=0` 为严格精确匹配（含 `1e-9` 浮点容差）
3. **并联限制**：DCDC/拆解并联阻值比上限 `200×`；逆推降本小工具上限 `2000×`

### 排序算法
### Sorting Algorithm

- **DCDC 分压**：颗数最少（单颗优先）> 并联优先（预留 Cff 电容位不改板）> 零误差 > 正误差（过压）> 负误差（欠压）> 误差绝对值 > 电阻种类少 > 常用阻值
- **元器件拆解**：纯误差升序（同分时 单颗 < 并联 < 串联）

## 快速开始
## Quick Start

### 环境要求
### Environment Requirements

- Python 3.8+（仅使用标准库 `tkinter` / `ttk`，无需额外安装依赖）
- Python 3.8+ (uses only standard library `tkinter` / `ttk`, no extra packages required)

### 运行方式
### Running Method

**桌面图形界面工具（V4.0，融合 `HW_clac` 核心与库存库，4 大工具 Tab，支持中文 / English / 双语实时切换）**
**Desktop GUI Tool (V4.0, unified `HW_clac` core & inventory, 4 tabs, live Chinese / English / Bilingual switching)**

```bash
python3 DCDC2_Designer_RTresistor_calc_GUI.py
```

**离线双语网页版 / Offline Bilingual Web UI**

直接用浏览器打开 [`web/index.html`](web/index.html)（无需启动服务器）。
Open [`web/index.html`](web/index.html) directly in a browser (no server required).

**命令行版本 / CLI Version**

```bash
python3 dcdc_resistor_calculator_v02.py
```

**运行单元测试（含 `HW_clac` 6 组验证方案与黄金用例） / Run Unit Tests**

```bash
python3 -m unittest test_single_resistor.py -v
```

运行命令行脚本后，程序会自动测试所有预设的Vout/VFB组合，并将结果输出到控制台和TXT文件中。

After running the CLI script, the program will automatically test all preset Vout/VFB combinations and output the results to the console and TXT files.

## 使用指南
## Usage Guide

### 核心函数
### Core Functions

#### 1. calculate_dcdc_resistors

**功能**：计算DCDC电源的分压电阻组合
**Function**：Calculate voltage divider resistor combinations for DCDC power supplies

**参数**：
**Parameters**：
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

**示例**：
**Example**：
```python
from dcdc_resistor_calculator_v01 import calculate_dcdc_resistors

# 计算Vout=3.3V, VFB=0.8V的电阻组合
# Calculate resistor combinations for Vout=3.3V, VFB=0.8V
results = calculate_dcdc_resistors(vout=3.3, vfb=0.8)
```

#### 2. format_results

**功能**：格式化输出计算结果
**Function**：Format and output calculation results

**参数**：
**Parameters**：
- `results`：计算结果列表
- `results`：List of calculation results
- `vout`：目标输出电压（V）
- `vout`：Target output voltage (V)
- `vfb`：反馈参考电压（V）
- `vfb`：Feedback reference voltage (V)

**示例**：
**Example**：
```python
from dcdc_resistor_calculator_v01 import format_results

# 格式化输出结果
# Format output results
format_results(results, vout=3.3, vfb=0.8)
```

#### 3. export_results_to_txt

**功能**：导出计算结果到TXT文件
**Function**：Export calculation results to TXT file

**参数**：
**Parameters**：
- `results`：计算结果列表
- `results`：List of calculation results
- `vout`：目标输出电压（V）
- `vout`：Target output voltage (V)
- `vfb`：反馈参考电压（V）
- `vfb`：Feedback reference voltage (V)

**示例**：
**Example**：
```python
from dcdc_resistor_calculator_v01 import export_results_to_txt

# 导出结果到TXT文件
# Export results to TXT file
export_results_to_txt(results, vout=3.3, vfb=0.8)
```

## 技术实现
## Technical Implementation

### E6电阻系列生成
### E6 Resistor Series Generation

E6系列电阻值由基础值和倍率计算得到：

E6 series resistor values are calculated from base values and multipliers:

- **基础值**：[1.0, 1.5, 2.2, 3.3, 4.7, 6.8]
- **Base Values**：[1.0, 1.5, 2.2, 3.3, 4.7, 6.8]
- **倍率**：1, 10, 100, 1000
- **Multipliers**：1, 10, 100, 1000
- **生成范围**：1kΩ到1MΩ
- **Generation Range**：1kΩ to 1MΩ

### 电阻组合计算
### Resistor Combination Calculation

1. **单颗电阻**：直接使用E6系列电阻值
2. **串联电阻**：R = R1 + R2
3. **并联电阻**：R = (R1 × R2) / (R1 + R2)

### 误差计算
### Error Calculation

- **实际输出电压**：Vout_actual = VFB × (1 + RT / RB)
- **Actual Output Voltage**：Vout_actual = VFB × (1 + RT / RB)
- **误差计算**：
- **Error Calculation**：
  - 误差(mV) = (Vout_actual - Vout_target) × 1000
  - Error (mV) = (Vout_actual - Vout_target) × 1000
  - 误差(%) = (Vout_actual - Vout_target) / Vout_target × 100
  - Error (%) = (Vout_actual - Vout_target) / Vout_target × 100

## 测试用例
## Test Cases

程序默认测试以下Vout/VFB组合：

The program automatically tests the following Vout/VFB combinations:

- **目标输出电压(Vout)**：5.0V, 3.3V, 1.8V, 1.2V, 1.0V, 0.9V
- **Target output voltage (Vout)**：5.0V, 3.3V, 1.8V, 1.2V, 1.0V, 0.9V
- **反馈参考电压(VFB)**：0.6V, 0.8V, 1.0V, 1.2V
- **Feedback reference voltage (VFB)**：0.6V, 0.8V, 1.0V, 1.2V

**总计**：24个测试用例
**Total**：24 test cases

## 常见问题
## Frequently Asked Questions

### 1. 为什么会出现浮点数精度问题？
### 1. Why do floating-point precision issues occur?

**原因**：Python中的浮点数计算存在精度限制，特别是在乘法和除法运算中
**Reason**：Floating-point calculations in Python have precision limitations, especially in multiplication and division operations

**解决方案**：程序已内置浮点数精度处理，对计算结果进行四舍五入，确保电阻值显示正确
**Solution**：The program has built-in floating-point precision handling, rounding calculation results to ensure correct resistor value display

### 2. 如何选择合适的电阻组合？
### 2. How to choose the right resistor combination?

**建议**：
**Suggestions**：
1. **优先选择单颗电阻**：简化电路设计，减少元件数量
2. **其次选择串联组合**：通常比并联更稳定
3. **最后选择并联组合**：适用于需要特定阻值的情况
4. **考虑误差**：选择误差较小的组合
5. **考虑常用值**：优先选择常用电阻值，如10kΩ、47kΩ、100kΩ

### 3. 如何自定义电阻值？
### 3. How to customize resistor values?

**方法**：
**Methods**：
- 修改`E6_BASE`变量自定义基础E6值
- 使用`custom_e6`参数传入自定义E6电阻列表
- 使用`custom_rb`参数传入自定义RB电阻列表

## 版本历史
## Version History

### V0.1
- 初始版本
- 支持电阻串联和并联组合
- 实现基本计算和排序功能
- 支持TXT文件导出

### V0.2
- 添加单颗电阻支持，优先级最高
- 修复浮点数精度问题
- 优化输出格式
- 支持中英文双语输出
- 修复术语错误（"误差" → "精度"）

### V0.2
- Add single resistor support with highest priority
- Fix floating-point precision issues
- Optimize output format
- Support Chinese and English bilingual output