# DCDC 最终精修与自测 — HANDOFF

> 主战场：`~/Documents/03-硬件与雷达/设计工具/HW_clac`
> 日期：2026-11-24
> 主题：ZCode 覆盖「任务驱动多 Agent 分工 + 确定性测试门禁 + 定时自动化」能力，完成 DCDC2 计算工具最终精修与自测

---

## 一、本轮做了什么

### 1. 多 Agent 分工审查（任务驱动）
- **ui-verifier**（界面排版与视觉验收）：审读全部 Flutter 界面文件，返回 3 个 P1 + 7 个 P2 问题，已修复其中 6 处。
- **code-reviewer**（算法核心审查）：审查 `core/dcdc_core.py` + 3 个 Dart 逻辑文件，结论见本文件第三节（运行中，待补）。

### 2. 确定性测试门禁（新建）
| 脚本 | 作用 |
|---|---|
| `tests/gate.sh` | 一键门禁：Python 31 单测 → 跨端对拍 22 项；`--flutter` 参数追加 Flutter 测试 |
| `tests/gate_log.sh` | 定时门禁执行体：跑 gate.sh，结果落盘 `_archive/gate_logs/`，保留最近 30 份 |

首跑结果：Python 31 OK（1 skip 为 GUI 测试）+ 跨端对拍 DCDC 14 通过/0 差异、拆解 8 通过/0 差异，**全部一致**。

### 3. UI 精修（按 ui-verifier 审查结果）
| 编号 | 问题 | 修复 | 文件 |
|---|---|---|---|
| P1-1 | 移动端结果卡首行 `Text` 未 Flexible，长阻值溢出 | 改 `Expanded` + `ellipsis` | `mobile_shell.dart:363` |
| P1-2 | 拆解页看板「目标目标阻值」重复字 | 改「目标阻值」 | `disassemble_page.dart:400` |
| P1-3 | 帮助页仍写「电阻逆推」已合并进拆解页 | 移除误导性章节，注明成本优先视角 | `help_page.dart:88` |
| P2-2 | 示意图卡片内左右留白不对称 | 移除 `margin.horizontal:12` | `mobile_diagram.dart:43` |
| P2-3 | 帮助页 emoji 与仪器风不协调 | 移除 🥇🧪🖨️ | `help_page.dart` |
| P2-6 | 拆解预设胶囊副标字号 9px 过小 | 提至 10px | `disassemble_page.dart:605` |

全部改动经 `dart analyze lib` 确认 0 error 0 warning（52 个 info 均为既有 `withOpacity` 弃用提示，与本次无关）。

---

## 二、环境阻塞（如实记录）

**Flutter 测试无法完成**：`flutter test --no-pub` 与 `flutter precache` 均卡在向 `storage.googleapis.com` 下载 `sky_engine.zip` 时 `HandshakeException: Connection terminated during handshake`。

- 根因：Flutter SDK 缓存不完整（之前 pkill 中断了首次 SDK 构建），需要重新下载 SDK 组件，但到 Google 存储的网络握手不稳定。
- 影响：本轮 **Flutter 测试门禁未跑通**；Python 侧门禁（31 单测 + 跨端对拍）已全绿。
- 性质：**环境/网络问题，非代码问题**。UI 修复仅涉及 Dart 布局，已由 `dart analyze` 确认静态干净。
- 恢复方法：网络恢复后运行 `flutter precache` 修复 SDK 缓存，再跑 `bash tests/gate.sh --flutter`。

---

## 三、code-reviewer 算法审查结论（已完成）

code-reviewer 以 Python 为真源，构造 175 组 DCDC + 80 组拆解 + 7 组 K 基础 + 216 组 K 高级 + 96 组逆推场景，在 py/node/dart 三端实跑 diff。结论：

### 已修复的真实问题（bug#7）

**P1-1 K 高级求解跨端排序不一致**：`core/dcdc_core.py:788` 用 `r2_table.items()`（dict 插入序，整数/非整数键分段），JS `k_ratio.js:256` 用 `Object.keys().map(Number)`（整数键强制数值升序）。并列项遍历序不同，`max_results=200` 截断后 py/js 结果集合不同。**修复**：Python 端改 `sorted(r2_table.keys())` 显式数值升序，两端对齐。

**P1-2 三位小数舍入语义三端不一致**：Python `_round3`（`+1e-12` 偏置，四舍五入）、Python `build_resistor_combinations` 内裸 `round(x,3)`（银行家舍入）、Dart `_round3HalfEven`（十进制展开模拟 half-even）三种规则并存。对 33‖47=19.3875，一处得 19.388 一处得 19.387。**修复**：统一为四舍五入——Python 663 行裸 `round` 改 `_round3`，Dart `_round3HalfEven` 改 `(x*1000).round()/1000`，与 JS `Math.round` 对齐。

**P2 Dart 别名丢参**：`find_k_ratio_resistors`/`solve_k_ratio_advanced` 声明了 `r2Grid`/`r1Grid`/`useE6` 但未转发，系列收紧/E6 能力经 snake_case 别名静默失效。**修复**：补全转发参数。

### 需人工确认、本轮未动 → 已于 2026-11-28 拍板并落地

**A. Flutter 端「结果封顶 300 + 截断提示」已落地**：桌面分压页、移动分压页、桌面拆解页、移动拆解页四处统一在计算后截断至前 300 条并显示提示文案（小程序/Python GUI 同口径）。移动拆解页新增 `_disWarn` 状态字段承载截断提示。

**B. JS/Web `prefer_parallel` 已补齐**：`miniprogram/utils/calc.js` 与 `web/index.html` 的 `calculateDCDCResistors` 均新增末位参数 `preferParallel`（JS 默认 `false` 与 Python 对拍口径一致；Web 端调用点显式传 `true`，与 Flutter/Python GUI 同口径），排序链在颗数比较之后、误差类型比较之前插入 `method_rank`（并联/三并=0，其余=1），与 Python `_dcdc_sort_key` 完全对齐。Web 帮助页「结果排序规则」已加入并联优先说明。

**C. `dcdc_calc.dart` 死代码已处置**：旧实现全文归档至 `_archive/flutter_legacy_20261128/dcdc_calc.dart`；原 `lib/logic/dcdc_calc.dart` 改为纯 `export ... show` 转发 shim（指向 `dcdc_core.dart`），既消除旧算法逻辑又防未排查引用编译失败。引用排查结论：主链与 test 均无引用，`series.dart` 是其唯一互引孤儿。待 shell 恢复后 `grep -rn "dcdc_calc\|series.dart" lib test` 终审确认，再永久删除 shim 与 `series.dart`。
**→ 2026-11-28 已执行**：终审发现 `_legacy_ui/` 仍 import 两个 shim（原 grep 只扫 `lib test` 故漏掉），用户拍板连 `_legacy_ui/` 一起删。`git rm -f` 删除 `lib/logic/dcdc_calc.dart`、`lib/logic/series.dart`、整个 `_legacy_ui/`；同步修正 `README.md:90` 与 `core/dcdc_core.py` 文件头两处过期路径为 `dcdc_core.dart`。`dart analyze lib` 0 error 0 warning，release APK 构建成功。

### 确认无误的部分（重要）

- **bug#6 epsilon 四端全部落地**（浮点边界修复）
- **DCDC 主路径 175 组四端 0 差异**（含 prefer_parallel 路径 py vs dart 0 差异）
- **拆解路径 80 组 0 差异**、**K 基础 7 组 0 差异**、**逆推 96 组 0 差异**
- **Dart List.sort 非稳定性已用插入序 tie-break 正确处理**
- 边界/除零/NaN 防护四端一致，未发现 NaN/Inf 泄漏

---

## 四、复验命令

```bash
cd ~/Documents/03-硬件与雷达/设计工具/HW_clac
bash tests/gate.sh              # 全部门禁（Python 单测 + 主路径对拍 + 四级对拍）
bash tests/gate.sh --flutter    # 追加 Flutter 测试（需 SDK 缓存完整）
bash tests/gate_log.sh         # 门禁落盘执行体（手动，不配 cron）
```

### 四级门禁（2026-11-24 升级）

| 级 | 内容 | 覆盖 |
|---|---|---|
| 1 | Python 31 单测 | 黄金例 + bug#6 + 库存 + 拆解 + K 高级参数 |
| 2 | compare.py | DCDC 14 + 拆解 8（主路径） |
| 3 | compare_v2.py | 47 用例四级对拍（L1 规模/L2 组合顺序/L3 数值/L4 展示），**含 K 高级求解** |
| 4 | flutter test（可选） | 31 项 Flutter（含移动端横竖屏） |

> 注：旧 compare.py 只覆盖 DCDC 与拆解主路径，K 高级的排序/舍入分歧因此长期潜伏。四级门禁新增的 compare_v2 补齐了这一盲区。

---

## 五、踩坑复用

1. **Flutter 测试 stdout 用管道 `| tail` 会缓冲**：`flutter test ... | tail -4` 在进程结束前不输出任何内容，日志文件恒为空，无法观察进度。改用 `flutter test > file.log 2>&1` 直接落盘。
2. **pkill 中断 Flutter 首次 SDK 构建会留下损坏缓存**：`flutter test` 首次跑会重建 `sky_engine`/`flutter_patched_sdk`（每个 100s+），中途 kill 会导致 `engine.stamp` 不完整，下次需重新联网下载。冷启动构建时不要打断。
3. **cron 是系统级持久化改动，未确认不写入**：本轮门禁脚本与执行体已就绪，但 crontab 配置需用户明确选择后写入。**2026-11-28 用户决定：不配置 cron**。`gate_log.sh` 保留为手动执行体，随时可 `bash tests/gate_log.sh` 落盘日志。
4. **会话工作目录被移走会导致整个 shell 瘫痪**：ZCode 会话若绑定在 `/Volumes/home/...`（NAS 卷）且卷被卸载或目录被迁走，所有 Bash 调用返回 `spawn /bin/zsh ENOENT`，子 Agent 同样无法启动 shell。此时 Read/Edit/Write 工具仍可用，可继续做不依赖 shell 的工作；需执行命令时必须新开会话并选择本机目录。
5. **真机 Flutter 界面拿 tap 坐标的正确方法**：`uiautomator dump` 对 Flutter 视图拿不到节点，靠截图描述估坐标误差超 ±200px，`sips --cropOffset` 语义不稳定。可行做法：`adb exec-out screencap -p` 存图 → `magick` 裁一行像素 `txt:-` 导出 → awk 按颜色阈值找橙色（选中态边框 `r>150, 80<g<180, b<90`）或非背景像素（`r>45`）的连续段，每段中心即 chip 中心。小米 13 竖屏 1080×2400 下 Vout 预设行 y=640，五个 chip 中心 x=141/298/455/609/767。
6. **Flutter 端 DCDC 计算 preferParallel=true，Python 默认 false**：写跨端核对测试时必须用 `calculate_dcdc_resistors(..., prefer_parallel=True)` 生成期望值。例如 1.0V/0.8V 默认参数首选 `RT 5.5k（2.2+3.3 串联）`，并联优先首选 `RT 5.638k（6.8‖33）`，两者都是正确结果，口径不同。
7. **横屏 360dp 高首屏放不下结果卡**：widget test 断言结果文本前必须先 `drag` 滚动，否则 `find.text` 找不到。真机同理，首屏只见输入区属正常。
8. **debug.keystore 被重新生成会导致真机覆盖安装失败**：`INSTALL_FAILED_UPDATE_INCOMPATIBLE`。已改用固定 release keystore（见「真机验收 → 安装」），不再复现。
9. **真机验收期间屏幕会超时息屏进入安全锁屏**：小米 13 默认 `screen_off_timeout=120000`，息屏后 `deviceLocked=1`，ADB 无法解锁也不应绕过。验收前先 `settings put system screen_off_timeout 600000`，结束后恢复原值 `120000`。中途息屏了只能请用户解锁。
10. **`.kts` 里 `java.util.Properties` 会被 Kotlin DSL 的 `java` 扩展遮蔽**：报 `Unresolved reference 'util'`。必须顶部 `import java.util.Properties` 再用 `Properties()`。

---

## 六、2026-11-28 收尾：移动端 UI 修复 + 三项拍板落地

### 移动端「界面还是有错乱」根因与修复

用户反馈移动端界面仍有错乱。排查 `flutter_app/lib/widgets/mobile_diagram.dart` 与 `mobile_shell.dart`：

- **根因**：`MobileDividerDiagram` 与 `MobileCombineDiagram` 各自带 `Container` + `surface` 底色 + 边框，被嵌入同为深色卡片的 `_MCard` 内，形成「卡片套卡片」的嵌套视觉错乱；另有多处缩进错位与示意图后缺少分隔。
- **修复**：
  - `MobileDividerDiagram` 去掉自身容器，改为纯 `Column`（与桌面端 `CircuitDiagram` 透明画布对齐）。
  - `MobileCombineDiagram` 去掉自身容器，改为 `Padding + FittedBox`；拆解页结果项外层新增带边框 `Container` 提供分隔。
  - DCDC 贴装指导卡与 K 比例结果卡内，示意图与文字间加 `Divider`。
  - 修正示意图调用处缩进。
- **验证**：`dart analyze lib/mobile_shell.dart lib/widgets/mobile_diagram.dart` → No issues found。真机验收待 ADB 恢复。

### 三项拍板落地情况

| 项 | 用户决定 | 落地状态 |
|---|---|---|
| 定时门禁 cron | 不要 | 已记录，`gate_log.sh` 保留手动 |
| code-reviewer 三项建议 | 按建议落地 | A 封顶 300 ✅ 四处落地；B JS ✅ / Web 待补；C 死代码删除待引用排查 |
| 永久删除归档产物 | 同意删除 | 待 shell 恢复执行（NAS `_trash_20261124/` 旧 exe、rar；`_archive/` 中 APK、tar.gz） |

### 待办（环境恢复后）

1. ✅ **已关闭（2026-11-28）**：终审 grep 发现 `_legacy_ui/` 仍 import 两个 shim（原 grep 只扫 `lib test` 故漏掉），用户拍板连 `_legacy_ui/` 一起删。已 `git rm -f` 删除 `lib/logic/dcdc_calc.dart`、`lib/logic/series.dart`、整个 `_legacy_ui/`，并修正 README 与 `core/dcdc_core.py` 文件头的过期路径。
2. ✅ **已关闭（2026-11-28）**：`_archive/apk_builds/dcdc_designer_v1.1.0_release_20261119.apk` 已删，空目录一并移除。NAS `_trash_20261124/` 在挂载卷上已不存在，用户确认视为已清理，关闭该项。
3. ✅ **已关闭（2026-11-28）**：`dart analyze lib` 0 error 0 warning（50 info 为既有弃用提示）；`bash tests/gate.sh` 全绿（Python 31 OK 1 skip + DCDC 14/0 + 拆解 8/0 + 四级对拍 0 FAIL）。
4. ✅ **已关闭（2026-11-28）**：网络已恢复，`flutter test` 36 项全通过，无需 `flutter precache`。
5. ✅ **已关闭（2026-11-28）**：release APK 构建成功，真机（小米 13 / LineageOS fuxi）竖屏横屏四页验收通过，详见下文「真机验收」。

### 真机验收（2026-11-28，小米 13 / LineageOS fuxi / 1080×2400）

**安装**：首次 `adb install -r` 被拒 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`。根因：`~/.android/debug.keystore` 在本次构建时被重新生成（mtime 21:57），与 11-20 装的旧包签名不一致。**已修复**：生成固定 release keystore `flutter_app/android/app/dcdc-release.jks`（alias `dcdc`，SHA-256 `bfcb0d86…`），`android/key.properties` 引用，`android/app/build.gradle.kts` 读配置；两者均在 `android/.gitignore` 覆盖范围内，不进仓库。`key.properties` 缺失时回退 debug 签名，新 clone 机器仍可构建。**keystore 文件与密码需自行备份，丢失后再次覆盖安装失败。**

**视觉验收**：竖屏四页（分压/拆解/K比例/说明）首屏渲染正常；横屏（`settings put system user_rotation 1`）四页首屏正常，360dp 高放不下的内容可正常滚动到底，logcat 无 RenderFlex 溢出异常。

**功能验收**：真机默认状态显示值与 Python 真源一致（DCDC 3.3/0.8 → RT 68k/RB 22k/3.2727V；K 4.5 → R1 19.31/R2 4.3；拆解 68.75 → 100∥220）。真机 tap 已用像素扫描法实际走通分压页 5.0V 预设（选中态切换、VOUT 5.023V、RT 24.81k，与 Python `prefer_parallel=True` 一致），拆解/K 比例/说明页 tab 切换正常。竖屏四页 + 横屏四页逐页滚动截图，无溢出无遮挡。

**电阻示意图改为竖向长方形（2026-11-29）**：用户反馈原示意图「不是扁扁的」，后明确要**竖向长方形**（高 > 宽的竖放长条）。原画法是接近正方形的方块（桌面单颗 46×48、并联 34×30；移动端 120~240 宽的圆角卡片）。改法：
- 移动端 `mobile_diagram.dart`：`_resistor` 用 `LayoutBuilder` 算左占位让 22×48 矩形严格居中、对齐上下引线，名称与阻值标在矩形右侧；`MobileCombineDiagram` 每颗电阻改为 18×32 竖矩形 + 上下引线，阻值标在下方。
- 桌面端 `circuit_diagram.dart`：单颗 `boxW` 46→24，名称/阻值标在矩形右侧；并联 `34×30`→`20×34`，阻值标在支路下方；串联 `boxW` 40→24，阻值标在矩形右侧。
- 真机像素实测：竖屏下电阻矩形 54×120px（≈ 1:2.2），确认竖向长方形。

**新增 `test/mobile_interaction_test.dart`（5 项）**：补齐移动端「点预设 → 自动计算 → 结果与 Python 真源一致」的测试缺口（原有 `full_click_walkthrough_test` 只覆盖桌面端）。覆盖竖屏三页交互、空输入防呆、横屏三页滚动后结果可见。期望值口径：Flutter 端固定 `preferParallel=true`（并联优先），必须用 `calculate_dcdc_resistors(..., prefer_parallel=True)` 生成，用默认参数会得到串联首选导致断言失败。

**最终门禁**：`bash tests/gate.sh --flutter` 四级全绿，Flutter 36 项全通过。`dart analyze` 0 error / 0 warning（`test/dcdc_core_test.dart:42` 的 `ways` 未用变量已改为真正断言两个精确解分别是串联与并联）。

---

## 七、2026-11-29 收尾：仓库收口 + 全局复古收音机重构

### 仓库卫生与工程收口（已完成）

- 新增根目录 `.gitignore`（`.DS_Store`、`__pycache__`、`build/`、Android 签名、`_archive/`、`.zcode/`），`git rm --cached` 取消跟踪 61 个垃圾/归档文件，仓库跟踪 251 → 190。
- 分 3 个 commit：① 仓库卫生 ② 死代码删除 + release 固定签名 ③ 移动端界面 + 竖向电阻符号 + 四级门禁。
- release keystore `flutter_app/android/app/dcdc-release.jks` 已备份到 NAS `Backups/HW_clac_签名备份/`（含恢复 README）。
- `gate_cron.sh` 改名 `gate_log.sh`（手动执行体，不配 cron）。
- 移动端补齐「复制当前/全部」按钮、K 比例页 `take(40)` 改封顶 300 + 提示、`shared_preferences` 输入持久化（修首次启动默认值被 `false` 覆盖的 bug）。
- `pubspec` 升版 `1.2.0+3`，发布说明补 4.3 节。
- 桌面分压页示意图 `AspectRatio` 拉伸导致结果表被挤，改 400×250 等比 + 配方卡并排，结果表从 3 行恢复 14 行。

### 复古收音机全局视觉（已完成，commit d00cd5d）

- 视觉语言从「深灰示波器仪器风」改为「1960s 台式收音机」：胡桃木机壳 + 金属面板 + 奶黄透光刻度窗 + 实体旋钮 + 琴键按钮 + 指示灯。
- 新增 `flutter_app/lib/widgets/radio_panel.dart`：`RadioPanel`（木壳包金属面板）、`DialWindow`（奶黄读数窗）、`PilotLamp`（指示灯）、`PianoKeyButton`（琴键按钮）。
- 四模块色系：DCDC 分压=琥珀金、元器件拆解=墨绿、K 比例=棕褐、使用说明=奶白。桌面侧栏 + 移动端底部导航每项带指示灯，选中亮对应色。
- 调谐器重做：奶黄刻度盘（黑刻度 + 印标签）+ 红针 + 实体旋钮（齿纹 + 指示线 + 档位点），标签用短码 `Auto/4.7k/…` 防重叠。
- 桌面分压页配方卡：VOUT/RT/RB 三个奶黄读数窗 + 误差条 + 琴键复制按钮。

### K 比例页定位修正（已完成）

- K 比例页定位为**纯 K 值计算器**（给定 k=R1/R2 反推标准电阻对），典型应用 ADC 采集分压、芯片 EN/UVLO 门限。
- 移除 DCDC 反馈场景（DCDC 分压归「DCDC 分压」页），默认场景 ADC 采集。
- 示意图只标 R1/R2/抽头/GND，电阻改竖向长方形与分压/拆解页统一，桌面/移动端公式同步 `V采样 = Vin × 1/(1+k)`。

### 验收状态

- `flutter test` 39 项全绿；`dart analyze` 0 error 0 warning。
- macOS 桌面端窗口验收：复古布局落地，无 RenderFlex 溢出。
- 真机（小米 13）四页截图待解锁后补验。

### 结果区单列排序（2026-11-29，commit 99207fe）

- 桌面端三页（分压/拆解/K比例）结果表支持**点击表头单列排序**：数值列升降序切换，`#` 列点击恢复原始顺序。
- 实现：`ResultTable` 改 StatefulWidget，新增 `sortKeys`（每行每列数值键），排序稳定，null/NaN 排最后；结果集变化时 `didUpdateWidget` 重置排序。
- 坑：结果集变化（如切 RB 档）时 `_order` 未重建导致 `RangeError`，已修；`#` 列首次实现只在「连续点两次」时恢复，改成「点 # 总是恢复」。
- 测试：40 项全绿（新增排序专项：RT 降序 → 首行 320，# 恢复 → 首行 68，误差升序 → 首行 -0.826%）。

### 展示区空白优化（2026-11-29，commit 375404f）

- 用户反馈展示区空白浪费、错位不合理占用。三项收紧：
  1. `DialWindow` 内边距 16→10、label 与数值间距 14→8，读数更大、横向留白减少。
  2. 分压页示意图显示尺寸 400×250 缩小到 320×200（0.8x），减少画布两侧网格留白。
  3. 分压页左面板 360→340、K 比例页 350→340，右侧结果区更宽。
- 效果：结果表从 8 行恢复到约 12 行可见。
- 坑：macOS `screencapture` 会抓到前台抢占的其他窗口（如 ZCode 聊天窗），需先 `osascript activate` 目标 app 再截图；widget test 渲染整页在无中文字体环境文字成方块、且拆解页 263 条结果渲染极慢，不适合做视觉验收，宜用真机/真实桌面端截图。

### 发版备份（2026-11-29）

- 备份目录：NAS `Backups/HW_clac_DCDC_1.2.0_20261129/`
  - `DCDC_Designer_v1.2.0_release_20261129.apk`（52 MB，签名 `bfcb0d86…`）
  - `HW_clac_source_v1.2.0_20261129.tar.gz`（git archive HEAD，1.4 MB，对应提交 `b767d96`）
  - 两份 `.sha256` 已验证 OK；`最近提交记录.txt`；`备份恢复说明.md`
- 源码包不含签名密钥、`_archive/`、构建产物（`.gitignore` 覆盖）；签名密钥单独在 `Backups/HW_clac_签名备份/`。
- 文档同步：README 快速开始与维护约定、发布说明 4.3 节（新增排序/复古 UI/布局重排/横屏优化/备份）。

---

## 备份踩坑

1. **Windows/中文 NAS 路径**：备份目录名带版本号+日期，避免覆盖旧备份；文件名用 ASCII 前缀保证跨平台可识别。
2. **`git archive` 不含签名与归档**：这正是想要的（密钥不进版本库），但恢复源码后重建 APK 必须先把 NAS `HW_clac_签名备份/` 的两个文件放回 `flutter_app/android/`。
3. **apksigner 验证需 JAVA_HOME**：`export JAVA_HOME=/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home` 后 `apksigner verify --print-certs` 才有输出。

### 桌面分压页按用户画板坐标重排（2026-11-29）

- 用户用可拖拽画板给出横屏（桌面）坐标，要求「当前选中方案 + 电路示意图 + 结果表」三组关系重排。
- DcdcPage.build 改为 `LayoutBuilder + Stack + Positioned` 百分比定位：
  - 行2：Vout(0~23.8%) / VFB(24.3~48%) / 当前方案(50.7~66%) / 电路示意图(67.1~98.2%)，均上2%高30%
  - 行3：容差(1~24%) / 开始计算(25.7~47.9%) / 结果表(50.8~98.4%，上34%高56%，跨行3-4)
  - 行4：RB 调谐器(0.7~49.3%，上55%高30%)
  - 用途说明/工程推导/防呆提示作为浮层嵌入对应区域
- 方案卡改极简窄列（15.3% 宽），KV 行 + 误差条 + 复制按钮。
- 坑：窄定位盒内容易 RenderFlex 溢出（方案卡标题/KV/推导卡/容差 chip），分别用 ellipsis、FittedBox、Wrap、浮层定位解决；`ClipRect` 防止越界绘制。
- 验收：40 项测试全绿，golden 渲染确认布局与画板一致。


## Flutter 中英双语版（2026-12-02）

### 已落地

- Flutter 主程序完整双语：桌面四页、移动端四页、调谐器、电路示意图、结果表、帮助文档、异常提示共 359 条文案，全部走 `context.l10n`。
- 语言三态：跟随系统 / 简体中文 / English，持久化到 `SharedPreferences` 键 `app.locale`。入口在桌面侧栏底部与移动端标题栏。
- 中文基线 40 项测试保留，新增英文冒烟 3 项，共 43 项；`dart analyze` 无 error/warning；`tests/gate.sh --flutter` 四级全绿。
- 文档：根目录 README 增加英文入口 `README_EN.md`，`docs/发布说明.md` 增加 4.4 双语版条目。

### 关键坑与解法

1. **ARB 文案管线**：不要手写 or 直接改 `app_zh.arb` / `app_en.arb`（曾连续四次退化成重复 key/乱码）。正确流程是维护临时批次 JSON（`{key: [zh, en]}`），用脚本合并生成 ARB，再 `flutter gen-l10n`。占位符必须在 `placeholders` 元数据中声明，全部 `String` 类型。
2. **PopupMenuButton 空值**：`value == null` 的菜单项不会触发 `onSelected`，导致「跟随系统」永远点不动。改用空字符串 `''` 作哨兵值，回调里 `v.isEmpty ? null : v`。
3. **测试默认 locale**：flutter test 宿主 locale 为 en_US，中文断言必须**在 pumpWidget 之前** `SharedPreferences.setMockInitialValues({kLocalePrefKey: 'zh'})`。统一封装到 `test/test_helpers.dart`，避免插错位置。
4. **ListView 懒构建**：移动端结果卡在视口外不 build，断言前先用 `scrollUntilVisible` / `scrollToTop`；滚动目标 finder 用 `.hitTestable().first` 避开 IndexedStack 隐藏页。
5. **英文长文案溢出**：拆解页/K 比例页结果计数行（`Text + Spacer + Button`）给 Text 包 `Flexible` 并 `ellipsis`；`VintageKey` 标签也用 `Flexible` + `maxLines: 1`。
6. **英文残留检查**：冒烟测试排除 `docs/` 下的中文文件名（真实路径，不是 UI 残留）。算法层 method 中文标识仅在显示处映射为英文，不参与比较。
7. **切换后断言**：语言菜单文案随当前 locale 变化；切到中文后「跟随系统」显示为 `跟随系统`，恢复跟随系统后侧栏回到宿主 locale（测试宿主为 en_US）。

### 未完成 / 下轮可选

- 网页版 `web/index.html` 已加入字典式语言切换，默认按浏览器语言选择，算法 method 中文标识只在展示层映射。
- miniprogram / py_client UI 仍为中文，本轮只加英文 README 说明；如需这两端 UI 双语，应按各自字典结构单独排期，不触碰 `miniprogram/utils/calc.js` 算法真源。
- 尚未在 macOS 实机以英文模式截图验收；自动化测试已确认英文下无溢出与无中文残留。
