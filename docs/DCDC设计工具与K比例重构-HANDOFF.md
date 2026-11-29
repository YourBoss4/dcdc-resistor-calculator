# DCDC 设计工具与 K 比例工程化重构 HANDOFF

日期：2026-11-19  
主战场：`/Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac/`  
核心工程模块：`/Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac/flutter_app/` (Flutter macOS 桌面应用)

---

## 1. 任务背景与核心需求

用户针对硬件工程实用性、操作仪式感与界面呈现提出了明确的进化需求：
1. **现代化贴片术语全面替换**：不再使用传统的“焊板”、“焊”，全面替换为贴片时代的“贴装指导”、“贴片配方”、“RT 贴...”、“RB 贴...”。
2. **硬件现实：$R_B$ 为固定常见值，聚焦 $R_T$ 构成**：
   - 硬件实际工程中，下偏置电阻 $R_B$ 通常选用现成标准阻值（4.7k、10k、20k、22k、47k、49.9k、100k）。
   - 一旦 $R_B$ 选定，目标 $R_T = K \times R_B$ 即被唯一锁定，计算的核心转化为求 $R_T$ 的精密构成：单颗、并联、串联（来源于标准序列与用户自定义元件库）。
   - 小 $V_{out}$ 场景 ($K < 1$) 特性：当 $V_{out}$ 接近 $V_{FB}$ 时，$R_T$ 很小，通常搭配 47k (高阻降静态损耗) 或 4.7k (低压抗噪大动态)。
3. **复古收音机 / 黑白电视调谐波段滑块 UI**：
   - 将 $R_B$ 选择器重构为极具物理操作质感的复古收音机调谐频段标尺组件（`VintageRadioTuner`），支持卡槽齿轮吸附、主副刻度线、黄铜游标、档位智能工程特性注解。
4. **物理冷暖渐变色彩系统**：
   - 零/极优误差（$|err| \le 0.2\%$）：信号翡翠绿（`#7ED957`）。
   - 超压正误差（$V_{out} > V_{target}$）：暖橙色（`#F5A623`）平滑过渡到绯红色（`#FF5252`）。
   - 欠压负误差（$V_{out} < V_{target}$）：冰霜冷蓝（`#64B5F6`）过渡到深海冷蓝（`#1976D2`），直观传达“欠压寒冷/能量不足”的物理直觉。
5. **K 比例页面的工程场景拓展**：
   - 分压比计算不仅用于 DCDC 反馈，还深度覆盖 **MCU/ADC 采集分压采样** 与 **电源芯片 EN 启振 / 欠压锁定 (UVLO)**。
   - 三大场景动态联动定制电路图引脚标注、物理公式与典型工程预设胶囊。

---

## 2. 物理与数学关系统一

全套工具统一了分压比 $k = R_1 / R_2$ 的底层物理数学桥梁：

| 应用场景 | 物理电路拓扑 | 核心公式 | 分压比 $k$ 对应推导 |
| :--- | :--- | :--- | :--- |
| **DCDC 反馈分压** | 上臂 $R_T$ 接 $V_{OUT}$，中点接 $FB$，下臂 $R_B$ 接地 | $V_{OUT} = V_{FB} \times (1 + \frac{R_T}{R_B})$ | $k = \frac{R_T}{R_B} = \frac{V_{OUT}}{V_{FB}} - 1$ |
| **ADC 采集分压** | 上臂 $R_1$ 接待测 $V_{IN}$，中点接 $V_{ADC}$，下臂 $R_2$ 接地 | $V_{ADC} = V_{IN} \times \frac{R_2}{R_1 + R_2}$ | 衰减比 $1+k = \frac{V_{IN}}{V_{ADC}} \implies k = \frac{V_{IN}}{V_{ADC}} - 1$ |
| **芯片 EN / UVLO** | 上臂 $R_1$ 接母线 $V_{IN}$，中点接芯片 $EN$，下臂 $R_2$ 接地 | $V_{IN(start)} = V_{EN(th)} \times (1 + \frac{R_1}{R_2})$ | $k = \frac{R_1}{R_2} = \frac{V_{IN(start)}}{V_{EN(th)}} - 1$ |

---

## 3. 产物与架构变更清单

### 1) 核心组件与界面
- [vintage_radio_tuner.dart](file:///Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac/flutter_app/lib/widgets/vintage_radio_tuner.dart) (新创建)
  - 硬件仪器风复古波段调谐器：[全部推荐/Auto, 4.7k, 10k, 20k, 22k, 47k, 49.9k, 100k]。
  - 自绘收音机调谐频段标尺、主刻度与副刻度导轨、黄铜背光游标、智能提示条。
  - 特性高亮：当 $K < 1$（小 $V_{out}$）时，金色高亮 4.7k 与 47k 档位并提示工程定位。
- [theme.dart](file:///Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac/flutter_app/lib/theme.dart)
  - 新增 `DcdcTheme.errorColor(double errPercent)` 与 `DcdcTheme.errorBg(double errPercent)`。
  - 增强 `ResultTable` 与 `ResultCard`，支持传入有符号 `rowErrorPercents` 渲染物理冷暖连续色阶。
  - 修复 `CardBox` 标题在窄屏下的 `RenderFlex overflow`。
- [dcdc_page.dart](file:///Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac/flutter_app/lib/desktop/dcdc_page.dart)
  - 集成 `VintageRadioTuner` 替代原有简单 Wrap 胶囊。
  - 结果表格与选中卡片全面绑定物理冷暖渐变色彩系统与“贴装指导”用语。
- [k_ratio_page.dart](file:///Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac/flutter_app/lib/desktop/k_ratio_page.dart)
  - 新增三大工程场景选择器（DCDC 反馈 / ADC 采样 / 芯片 EN 欠压）。
  - 右侧电路图 CustomPainter 实时联动当前场景的端子名称（如“待测高压 VIN”、“ADC采样脚”）。
  - 结果表格应用物理冷暖连续色阶，提供一键复制贴装指导与工程场景推导。

### 2) 自动化测试保障
- [interaction_test.dart](file:///Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac/flutter_app/test/interaction_test.dart)
  - 覆盖三大工程场景切换、复古调谐滑块点击、配方卡片生成、全量人话防呆检测。
- [desktop_ui_test.dart](file:///Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac/flutter_app/test/desktop_ui_test.dart)
  - 覆盖桌面全高清标准分辨率环境、自动计算闭环、卡片色彩契约。

---

## 4. 踩坑记录与解决方案 (Troubleshooting)

### 坑 1：Flutter 测试环境视口溢出导致 tap 警告并空击
- **现象**：测试时报 `Offset(380.0, 970.4) is outside the bounds of the root of the render tree, Size(1440.0, 900.0)`，导致部分处于页面下半部的按钮未被点中。
- **根因**：新增复古仪表波段滑块与公式推导卡后，左侧面板垂直内容增加至 ~960px，默认测试视口高度仅为 900px。
- **解决**：
  1. 将测试视口提升为标准 1080p 桌面全高清分辨率 `Size(1440, 1080)`；
  2. 在调用 `tester.tap()` 前显式调用 `await tester.ensureVisible(finder)`。

### 坑 2：CardBox 标题与预设胶囊在侧边栏内的 RenderFlex 溢出
- **现象**：左侧面板在特定紧凑宽度下，标题与长文本胶囊（如 `12V 启振 (EN=1.2V)`）报 `RenderFlex overflowed by 8.8 pixels`。
- **根因**：嵌套 `Row` 采用 `MainAxisSize.min` 且子组件未弹性伸缩，超出父容器分配的物理宽度。
- **解决**：
  1. `theme.dart` 的 `CardBox` 标题使用 `Expanded(child: Text(..., overflow: TextOverflow.ellipsis))`；
  2. 场景选择器使用 `FittedBox(fit: BoxFit.scaleDown, ...)`；
  3. 参数胶囊容器内部改用自适应 `Wrap(children: ...)` 替代刚性 `Row`。

### 坑 3：CustomPainter 内部文本无法被 Widget Finder 检索
- **现象**：`interaction_test.dart` 中使用 `find.textContaining('ADC 采样脚')` 报未找到。
- **根因**：`_DividerPainter` 是直接在 Canvas 上通过 `TextPainter` 绘制底层像素，不存在于 Flutter Widget 树中。
- **解决**：断言目标调整为外层 Widget 树中的卡片文本与公式标注（如 `find.textContaining('V_ADC')`）。

---

## 5. 验收结果

1. **测试用例验证**：
   - 执行 `cd flutter_app && flutter test --no-pub`
   - **结果：`00:29 +26: All tests passed!`（26/26 全量测试 100% 通过）**
2. **全量深度点击巡检（新增 `test/full_click_walkthrough_test.dart`）**：
   - 地毯式模拟真人点击：DCDC 页全部 Vout/VFB 胶囊 × 调谐滑块 8 档全部切换 ×
     小 Vout (K<1) 特性高亮 × 容差阶梯 × 表格联动 × 复制/导出 × 防呆；
   - K 比例页三大场景（DCDC/ADC/EN）全部预设胶囊逐个点击 + 高级模式 E24/R1 串并联勾选往返；
   - 拆解页全部预设 + 成本/误差排序切换；帮助页导航渲染。
   - **结果：4 组 walkthrough 全部通过**。
3. **本地原生构建验证**：
   - `flutter build macos --debug` → `✓ Built build/macos/.../dcdc_designer.app`
   - `JAVA_HOME=/opt/homebrew/opt/openjdk@21/... flutter build apk --release` →
     `✓ Built build/app/outputs/flutter-apk/app-release.apk (50.1MB)`
   - APK 已归档：`_archive/apk_builds/dcdc_designer_v1.1.0_release_20261119.apk`
   - 注意：本机无系统级 Java，Gradle 构建必须显式指定 `JAVA_HOME` 指向
     `/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home`（`build_install.sh` 已内置该逻辑）。
4. **Python 侧回归**：
   - `python3 -m unittest discover -s tests` → **Ran 28 tests, OK**
5. **术语合规排查**：
   - `grep -rn "焊" lib/ test/` → 0 匹配，全部为"贴装指导/贴片配方/贴"。

---

## 6. 目录卫生整理（2026-11-19）

顶层散落的过时/重复文件已**全部移入 `_archive/scattered_20261119/`**（零删除，可恢复）：

| 归档文件 | 说明 |
|---|---|
| `Resistor_calculator3.html` | 与 `tools/resistor_calculator.html` 内容完全相同（diff 验证） |
| `KCostDownTool3.html` / `分压比例计算工具.html` | 与 `tools/k_ratio_calculator.html` 内容完全相同（`分压比例计算工具.html` 带 macOS `uchg` 锁定标志，已先 `chflags nouchg` 再移动） |
| `FindRes-iOS3.py` | 旧版拆解 Finder（已被 `tools/res_finder_fixed.py` 委托 core 的版本取代） |
| `算数出题工具2.html` | 与本项目无关的独立小工具（可可简易出题工具） |
| `DCDC2_Designer_calculator_V4_mobile.html` | **旧版**：容差逻辑仍为 `errorPercent >= -1`（无 lowerBound 修复）；权威网页版是 `web/index.html`（含 4 处修复，diff 验证） |

另清理：`core/`、`desktop/`、`tests/` 下全部 `__pycache__/`（可再生缓存）。
整理后 Python 28 项单测全部通过，证明清理无误删。

---

## 7. 下次接手注意

1. **开发工作区规范**：
   - 所有 Flutter 代码与编译均在 Mac 本地 SSD 目录 `/Users/tt/Documents/03-硬件与雷达/设计工具/HW_clac/flutter_app` 执行，严禁在网络挂载盘（NAS）进行构建。
2. **Android 构建前置条件**：
   - 本机无系统 Java，必须 `export JAVA_HOME=/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home`；
   - 或直接用项目自带的 `./build_install.sh release`（已内置 JDK 探测逻辑）。
3. **四端对齐原则**：
   - 算法权威：小程序 `miniprogram/utils/calc.js` → Python `core/dcdc_core.py` →
     Web `web/index.html` → Flutter `flutter_app/lib/logic/`。改一处必须四端同步 + 跑对拍。
   - ⚠️ 任何文档/代码引用旧版 `DCDC2_Designer_calculator_V4_mobile.html` 的地方，
     应改为引用 `web/index.html`（旧版已在 `_archive/scattered_20261119/`）。
4. **测试视口约定**：
   - 桌面交互测试统一使用 `Size(1440, 1080)` + `tester.ensureVisible()`，
     避免左侧面板内容超出 900px 视口导致 tap 空击。

---

## 8. 目录重命名消除误会（2026-11-19②）

| 原名 | 新名 | 理由 |
|---|---|---|
| `android/` | `flutter_app/` | 它是 **Flutter 跨平台主程序**（macOS 桌面 + 安卓 APK），旧名让人误以为只有安卓版 |
| `desktop/`（Python） | `py_client/` | 避免与 Flutter 产出的 macOS 桌面版混淆；内容为 tkinter GUI + CLI 备用入口 |
| 根目录 V2.3 需求文档 ×3 | `docs/specs/` | 文档归位，根目录只留 README 与 HANDOFF |
| `元件库存优化/` | `_archive/元件库存优化_历史截图/` | 仅 6 张原型截图（历史证据），旧名像活跃项目 |

- 同步更新引用：`README.md`、两份 HANDOFF、`docs/追踪矩阵-TRACEMATRIX.md`、`docs/DESIGN_DECISIONS.md`、`docs/功能需求与刻意设计全集.md`、`py_client/cli.py` docstring。
- `flutter_app/build_install.sh` 全部为项目内相对路径，改名零影响。
- Flutter `android/`、`macos/` 标准壳工程子目录名保持不变（Flutter 平台约定）。
- **改名后回归**：Python `28 tests OK`；Flutter `26/26 All tests passed`。

---

## 9. 全量遍历审计与 bug#6 修复（2026-11-20）

### 审计方法（脚本已归档 tests/）
- `audit_traversal.py`：Vout(22)×VFB(11)×容差(5)×RB模式(5种) 暴力遍历 + 拆解 36 个奇特值×5 精度×16 系列开关组合 + K 比例 15 组 k×3 精度 + 防呆边界。
- `audit_fixed_rb_completeness.py`：**指定 RB 轮流遍历专项**——独立按口径重建 247 个 RT 网格候选（单颗/串联/并联），与 core 输出双向 diff（缺=漏解/多=伪解），858 次调用全覆盖调谐滑块 7 档 + extended 全系列。

### 发现与修复
1. **bug#6（真 bug，四端共有）**：容差边界浮点噪声吞精确解。
   - 复现：`0.6×(1+10/20)=0.8999999999999999` → ep=-1.2e-14 < 下界 0，K=0.5（0.9V@0.6V UI 预设场景）指定 RB=20k 时 10k 单颗教科书解静默消失返回"无解"；容差边界 ep=1.0000000000000195 > 1 同理。
   - 修复：四端（core/dcdc_core.py、miniprogram/utils/calc.js、web/index.html、flutter_app/lib/logic/{dcdc_core,dcdc_calc}.dart）同步在边界判断加 ±1e-9 epsilon。
   - 回归：Python +29 项含 bug#6 专项断言；Flutter 27 项全绿；compare.py 四端对拍 22/22 一致。
2. **已知局限（非 bug）**：E6 网格稀疏下 common 模式 K∈5.8~17.8 部分组合 ±1% 无真实解，inventory/extended 模式有解（UI 已有放宽容差提示）。
3. **拆解/K 比例端免疫情况**：拆解经 `_round3` 归一后比较、K 比例先 round 千分位再除，浮点边界天然安全，审计 0 问题，无需修改。

### 经验
- 「四端一致地错」仍是错：逐函数移植会原样复制浮点边界 bug，跨端对拍（compare.py）只比"端间一致"，**必须另做独立网格对照审计**才能发现语义级漏解。

---

## 10. 拆解页测试序列改为 DCDC 衍生 RT（2026-11-20②）

**需求**：电阻拆解的输入测试序列 = DCDC 计算环节中 RB 仅使用 {10k, 22k, 47k, 100k} 时产生的目标 RT 值（K×RB，多为非标阻值），打通"DCDC 算出非标 RT → 拆解成贴片配方"的真实工作流。

- **生成口径**：RB∈{10,22,47,100}k × 8 场景（0.9V@0.6V / 1.2V@0.6V / 1.8V@0.6V / 1.8V@0.8V / 3.3V@0.6V / 3.3V@0.8V / 5.0V@0.6V / 5.0V@0.8V）→ **32 个唯一 RT 值**（5 ~ 733.33kΩ）。
- **可行性验证**：32 值在 **E6+E24@1%** 口径下全部有解（Python 遍历验证 + `test_06b` 契约测试锁定）。
- **Flutter 拆解页**：预设胶囊换成 10 个代表值（12.5 / 20 / 23.5 / 31.25 / 44 / 58.75 / 68.75 / 99 / 146.875 / 312.5k），每个带来源场景小字（如 `3.3@0.8·22k`）；默认值 68.75k（黄金解明星：100‖220 精确还原）；**默认勾选改为 E6+E24**（1% 贴片电阻事实标准，原 E6-only 对非标 RT 大多无解会误导新手）。胶囊用全精度格式化，修复 `_fmt` 把 146.875 截成 146.9 的显示精度坑。
- **py_client/gui.py** 同步：默认 68.75、默认勾选 E6+E24。
- **DCDC 算法常量 RB_VALUES=[4.7,10,22,47,100] 未动**（四端对拍基准）；本需求仅约束"生成拆解测试序列"的计算条件。
- **测试**：Python 31 项（新增 test_06b 序列契约 + test_06c 默认值 100‖220 断言）、Flutter 27 项全绿。

---

## 11. 测试序列 v2 全面扩展（2026-11-20③，用户指正"8 场景远远不够"）

### DCDC 衍生 RT 序列 v2
- **覆盖**：22 Vout（0.9~24V）× **17 个真实芯片 VFB**（0.5/0.6/0.625/0.7/0.75/0.8/0.808/0.9/1.0/1.2/1.205/1.221/1.23/1.235/1.24/1.25/1.26——覆盖 MPS/TI/DIODES/矽力杰等主流家族）× RB 仅 {10,22,47,100}k → 1324 组合去重 **971 个唯一 RT 值**。
- **拆解可行性**：E6+E24@1% 有解 949/971（97.7%）；**22 个无解值全部是 RT>1000kΩ 超出拆解网格物理上限**（大 K×RB=100 组合），属正确报告而非缺陷 → **可拆解域内覆盖率 100%**。
- **产物**：`docs/DCDC衍生RT测试序列.md`（全量清单+统计）、`tests/dcdc_derived_rt.json`（机器可读）、契约测试 `test_06b`（全量 971 值可计算 + 域内 100% 有解 + 构成重算自洽）。
- **拆解页胶囊 v2**：按 K 四段（<1 / 1~3 / 3~8 / ≥8）分层精选 14 个，含 1.1@1.0·22k、5.0@0.6·10k、56@3.3@0.5·10k、240@15@0.6·10k、733.333@5.0@0.6·100k 等新段位。

### K 比例页测试值扩展
- **ADC 采样场景**：7 → **16 个预设**，新增多 VREF 量程组合（2.5V/2.048V/3.0V 基准）与场景（100V 光伏、7.4V 双锂、3.7V 单锂 TWS、15V 车饰灯条）。
- **新增通用比值胶囊行**：18 个——分数（1/8 1/4 1/3 1/2 2/3 3/4 3/2 5/2）+ 整数（1 2 3 4 5 6 8 10 16 20），覆盖用户点名的"1/3 1/4 1/8 2 3 4 5 8 等未考虑情形"；胶囊带 `ValueKey('k-ratio-…')` 供测试精准定位（防 "2" 与表格颗数列撞车）。
- **回归**：Python 31 项 + Flutter 27 项全绿。

---

## 12. K 比例系列收紧（2026-11-20④，响应用户"不让用 E96 E24"）

**背景**：K 比例遍历有解率近乎 100%，用户提出收紧元件口径。数据揭示两件事：
1. 基础模式 R1 本来就是"计算值"（如 21.103k 非标）——只换 R2 网格是假收紧；
2. **真收紧 = R1/R2 都必须命中所选系列网格**。

**单颗口径收紧统计（23 个典型 k）**：
| 口径 | @1% | @2% | @5% |
|---|---|---|---|
| E24（原口径） | 100% | 100% | 100% |
| E12 | 57% | 65% | 87% |
| **E6 大宗** | **26%** | **39%** | **57%** |

→ 收紧到 E6 后单颗解急剧减少，**必须配合高级模式两颗串/并联组合兜底**（use_e6 已实现并验证：k=4.5 E6-only 得 20 组、部件全部命中 E6 网格）。

**实现（Python + Dart 双端同步，默认参数不变不影响跨端对拍）**：
- `find_k_ratio_resistors` / `findKRatioResistors` 加 `r2_grid/r2Grid`（替换 R2 候选网格）与 `r1_grid/r1Grid`（R1 必须命中网格，相对容差 1e-9）；
- `solve_k_ratio_advanced` / `solveKRatioAdvanced` 加 `use_e6/useE6`（候选池并入 E6 展开）；
- K 页 UI：基础模式新增**系列收紧胶囊行**（默认 (R2=E24) / 全 E24 / 全 E12 / 仅 E6 大宗，Key `k-series-*`）；高级模式新增"E6 大宗"勾选（三系列可任意组合，校验同步放宽）。
- tools/k_ratio_calculator.html（独立原始工具）按 README 约定保持原样不动。
- 回归：Python 31 项 + Flutter 27 项全绿。

---

## 13. 速查手册与测试序列交互化、筛选、查询与 A4 打印优化（2026-11-20⑤）

**背景与诉求**：
用户要求将 `docs/DCDC衍生RT测试序列.md` 与 `docs/黄金解速查表.md` 转换成可以**筛选**、**查询**、**打印出来**的表格形式。

**核心交付成果**：
1. **交互式网页表格三入口（零外网依赖，双击即开）**：
   - `docs/DCDC设计速查与测试序列-交互表格.html`（二合一工作台，双 Tab 切换）
   - `docs/黄金解速查表.html`（默认聚焦黄金解速查）
   - `docs/DCDC衍生RT测试序列.html`（默认聚焦 971 项衍生 RT 序列）
2. **多维度即时筛选 (Filtering)**：
   - **黄金解速查表**（172 场景 344 组奖牌解）：按常用 Vout 快速胶囊、Vout / VFB 下拉、奖牌（🥇/🥈/🥉）、推荐层级（首选/备选）、RB 阻值、RT 构成方式（单颗/串联/并联）、误差范围（0% / ≤0.1% / ≤0.2% / ≤0.5%）即时过滤；
   - **DCDC 衍生 RT 序列**（971 项）：按 UI 精选 14 场景、仅看有解/超限、0% 绝对精确、单颗贴片、K 范围分段（小K <1 到大K ≥8）、Vout、VFB 芯片、RB 等过滤。
3. **即时全文查询 (Search / Query)**：
   - 毫秒级多关键词空格分词搜索（如 `3.3V 0.6V`、`MP1584`、`47k 并联` 等），跨字段实时检索并高亮。
4. **双向表头排序 (Sorting)**：
   - 所有数值列（Vout, VFB, K, RT, RB, 实际输出, 误差, 电流, 评分）与文本列支持点击表头升序/降序切换。
5. **专业 A4 横向工程打印优化 (@media print)**：
   - 自动隐藏所有按钮、Tab 导航栏、搜索框、筛选下拉菜单、分页控件等界面交互噪音；
   - 打印触发前钩子（`beforeprint`）自动全量展开当前筛选结果（避免仅打印第 1 页的 25 条）；
   - 表头 `thead { display: table-header-group; }` 确保多页打印时每页自动重复顶端表头；
   - 数据行 `tr { page-break-inside: avoid; }` 杜绝单行在页末被强行腰斩；
   - 纸张自适应为 A4 landscape，纯黑高对比度线框，零墨水浪费。
6. **自动化与工程闭环**：
   - `tests/export_golden_solutions.py` 扩展导出结构化 `tests/golden_solutions.json` 并同步更新 markdown；
   - 新建 `tools/build_interactive_tables.py`，一键读取两组数据源生成内嵌全量数据的自包含 HTML；
   - `docs/*.md` 头部注入直达 HTML 互动表格的引导链接；
   - `flutter_app/lib/desktop/help_page.dart` 同步增加章节 5 说明；
   - 回归：Python 31 项全绿，Flutter 27 项全绿。

---

## 14. 手机端界面适配（2026-11-20⑥，用户装机后发现桌面布局在手机上被裁切）

**问题**：桌面双栏布局（左侧固定 210dp 导航 + 页内固定 340/350dp 面板）直接跑在手机 1080×2400（≈393dp 宽）上时，右侧内容区被裁切，输入框/结果看不全。

**解决方案（桌面端零改动，自动按屏宽分流）**：
- 新建 `flutter_app/lib/mobile_shell.dart`：**手机专用单列界面**（MobileShell）
  - 顶部紧凑标题条（DCDC DESIGNER + 中文白话标题/副标题）
  - 分区卡片 ①目标电压 ②RB 档位 ③贴装指导 ④结果列表，带序号引导，新手无需说明书
  - **底部 NavigationBar**（分压 / 拆解 / K比例 / 说明）替代桌面侧栏
  - 复用同一套 logic 层（calculateDcdcResistors / disassembleResistor / findKRatioResistors），算法零分叉
  - 误差冷蓝/暖橙/翡翠绿色阶在手机端同样生效
- `lib/main.dart` 用 `LayoutBuilder` 按 `constraints.maxWidth < 600` 自动切换 MobileShell / DesktopShell；桌/macOS 测试视口（1440 宽）仍走原双栏，现有 27 项桌面测试不受影响。
- 新增 `test/mobile_layout_test.dart`（3 项）：窄屏走 MobileShell + 底部导航、分压页不溢出、底部导航切换四页——全绿。
- 重新构建安装：`./build_install.sh release` → `✓ Built app-release.apk (50.4MB)` → Streamed Install Success → monkey 冷启动。真机截图确认：单列布局完整显示、底部导航正常、贴装指导与误差色卡可见，适配问题消除。

**经验**：Flutter 一套代码跨桌面/手机时，`LayoutBuilder(maxWidth)` 分流是最省事的适配法——保留桌面端不动，仅新增移动壳；避免给现有页面到处加 Responsive 分支导致测试与逻辑碎片化。

---

## 15. 横屏适配 + 移动端示意图专门重画（2026-11-20⑦）

**问题**：用户在横屏下发现元器件拆解图错乱、K比例示意图"照搬桌面没修正"。根因是横屏手机物理 2400×1080 ÷ DPR3 = **800×360dp**，宽度 800>600 被 `LayoutBuilder(maxWidth<600)` 误判进桌面双栏布局，而高度仅 360dp → 右侧固定面板严重溢出，示意图被压扁错乱。

**修复（三步）**：
1. **分流加高度兜底**（`lib/main.dart`）：`isPhoneLike = maxWidth < 600 || maxHeight < 600`——横屏手机虽宽 800dp 但高 360dp，强制走 MobileShell；桌面/macOS 1440×900/1080 不受影响。
2. **移动端示意图专门重画**（新建 `lib/widgets/mobile_diagram.dart`），不照搬桌面 CustomPainter：
   - `MobileDividerDiagram`：用 Row/Column/ConstrainedBox/FittedBox 弹性布局画分压拓扑（顶轨→上臂→采样节点→下臂→GND→公式），`compact` 参数按横竖屏压缩间距；变量名按场景（DCDC: RT/RB/FB；K比例: R1/R2/抽头）。
   - `MobileCombineDiagram`：拆解页串并联贴片构成图（R1‖R2 = 结果），FittedBox 自适应宽度。
3. **接入三个移动页**：DCDC 贴装指导卡内嵌分压示意图、K比例结果卡内嵌 R1/R2 拓扑图、拆解结果用串并联构成图。

**关键踩坑**：`MobileDividerDiagram` 若作为 `ListView` 的直接 children（无界主轴约束），其内部 `Column(mainAxisSize.min)` 会导致后续 spread 兄弟节点**静默不构建**（无异常、无 ErrorWidget，finder 找不到贴装指导文本）。**解决：把示意图移入有界的 `_MCard` children 内**——卡片提供明确高度约束后布局正常。这是 Flutter 无界约束下 Flex 子组件的隐蔽行为，值得记住。

**测试**：`test/mobile_layout_test.dart` 扩到 4 项（竖屏走移动布局/不溢出/导航切换/横屏 800×360dp 兜底走移动布局+导航选中态切换）——全绿；全量 Flutter **31/31** 通过。横屏测试因 360dp 视口只布局可见区域，断言聚焦"走移动布局+导航选中态"而非视口外文本。

**交付**：`./build_install.sh release` → APK 50.4MB → Streamed Install Success → 冷启动。真机横竖屏均走单列移动界面，示意图为专门重画的响应式版本。
