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
