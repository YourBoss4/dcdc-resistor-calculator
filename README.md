# DCDC 电阻设计器

多端合一的 DCDC 分压电阻 / 元器件拆解 / K 比例 / 电阻逆推设计工具。

English overview: [README_EN.md](README_EN.md)

本目录由原先分散的 `HW_clac`（Python 工具）与 `DCDC设计`（网页/小程序/安卓 App）**合并重构**而来（2026-11-18），统一了算法基准，修复了过时/错误版本。

---

## 一、快速开始

### ★ 主程序：Flutter 跨平台应用（`flutter_app/`）
一套代码产出 **macOS 桌面版 + 安卓 APK**，功能最全（复古收音机 UI / 立体琴键 / 结果表单列排序 / 移动端输入持久化 / 中英双语切换 / 43 项自动化测试）：
```bash
cd flutter_app
flutter run -d macos            # macOS 桌面版
./build_install.sh release      # 构建并安装安卓 APK
flutter test                    # 43 项自动化测试（含全量点击巡检与英文冒烟）
```
当前版本 `1.2.0+3`（双语版）。语言入口：桌面侧栏底部 / 移动端标题栏的语言图标，三态：跟随系统、简体中文、English。**签名密钥**（`android/app/dcdc-release.jks` + `android/key.properties`）不进版本库，备份在 NAS `Backups/HW_clac_签名备份/`。

### 安装包与源码备份（2026-11-29）
NAS `Backups/HW_clac_DCDC_1.2.0_20261129/`：
- `DCDC_Designer_v1.2.0_release_20261129.apk`（已签名，可直接装机）
- `HW_clac_source_v1.2.0_20261129.tar.gz`（git archive 完整源码）
- `备份恢复说明.md`（校验与恢复步骤）
- 两者均附 `.sha256` 校验和

### Python 轻量客户端（备用）
需要带 tkinter 的 Python（本机 `/opt/homebrew/bin/python3.12` 可用；默认 `python3` 3.15 缺 tkinter）：
```bash
/opt/homebrew/bin/python3.12 py_client/gui.py
```
一个窗口 5 个选项卡：① DCDC 分压 ② 元器件拆解 ③ K 比例设计 ④ 电阻逆推降本 ⑤ 使用说明。 该备用端 UI 目前为中文，双语版请用 Flutter 主程序或网页版。

### 命令行
```bash
python3 py_client/cli.py verify                              # 跑用户 6 个验证方案
python3 py_client/cli.py calc 3.3 0.6 1 --rb inventory --inv R50W_E24_plus
python3 py_client/cli.py dis 33 1 --series e6,e12
python3 py_client/cli.py k 4.5 0.01 --advanced
python3 py_client/cli.py rev 12.5 1 --series E6
python3 py_client/cli.py inventory
```

### 网页 / 小程序
- 网页：双击 `web/index.html`（V4，含 4 处算法修复）。已加入中英切换，默认按浏览器语言选择，切换不丢输入与结果；算法 method 中文标识只在展示层映射为英文。
- 小程序：用微信开发者工具导入 `miniprogram/`。UI 目前为中文。

---

## 二、目录结构

```
HW_clac/
├── flutter_app/           ★ 主程序：Flutter 跨平台应用（macOS 桌面 + 安卓 APK）
│   ├── lib/               #   Dart 源码（logic 算法 / desktop 页面 / widgets 组件）
│   ├── test/              #   43 项自动化测试（40 中文基线 + 3 英文/切换冒烟）
│   ├── android/  macos/   #   Flutter 标准双平台壳工程
│   └── build_install.sh   #   一键构建 APK 脚本（内置 JDK 探测）
├── core/
│   ├── dcdc_core.py       # 唯一算法真源（Python），四端对照基准
│   └── inventory.py       # 库存电阻库 + 用户验证方案 + E24/E96 完整数组
├── py_client/             # Python 轻量客户端（tkinter GUI + CLI，备用入口）
│   ├── gui.py             #   统一多 Tab 客户端
│   └── cli.py             #   命令行入口
├── web/index.html         # 网页版（V4 65KB 修复版，权威网页端）
├── miniprogram/           # 微信小程序完整源码（utils/calc.js = 算法原始真源）
├── tools/                 # 两个独立 HTML 小工具
│   ├── resistor_calculator.html   # 电阻逆推/降本
│   └── k_ratio_calculator.html    # K 比例取值（原始版本）
├── docs/                  # 设计说明书/测试报告/刻意设计清单/K需求
│   └── specs/             #   V2.3 权威需求规格说明书 + Agent 任务指令
├── tests/                 # 单元测试 + 跨端对拍脚本
└── _archive/              # 归档区（过时代码/散落工具/大体积产物，零删除可恢复）
    ├── scattered_20261119/        #   2026-11-19 归档的顶层散落文件
    ├── apk_builds/                #   dcdc_designer_v1.1.0_release_20261119.apk
    └── 元件库存优化_历史截图/       #   LRU 优选物料评分原型截图（仅历史证据）
```

> 历次目录整理（零删除，全部可恢复）：
> - **2026-11-19② 重命名消除误会**：`android/` → `flutter_app/`（它是跨平台主程序，
>   叫 android 会误认为只有安卓版）；Python `desktop/` → `py_client/`（避免与 macOS
>   桌面版混淆）；根目录需求文档归位 `docs/specs/`；`元件库存优化/` 截图归档。
> - **2026-11-19① 散落文件归档**：`Resistor_calculator3.html`、`KCostDownTool3.html`、
>   `分压比例计算工具.html`、`FindRes-iOS3.py`、`算数出题工具2.html`、
>   `DCDC2_Designer_calculator_V4_mobile.html`（旧版，无 4 处修复；权威网页版为 `web/index.html`）
>   移入 `_archive/scattered_20261119/`。

---

## 三、算法基准（哪份代码是权威）

| 端 | 权威文件 | 说明 |
|---|---|---|
| **算法真源** | `miniprogram/utils/calc.js` | 纯函数、无 DOM；含全部修复 |
| Python | `core/dcdc_core.py` | 逐函数移植 calc.js |
| Web | `web/index.html` | V4 65KB（2026-09-08），含 4 处修复 |
| **Flutter（主程序）** | `flutter_app/lib/logic/dcdc_core.dart` | 与小程序一致 |

四端通过 `tests/compare.py` 自动对拍（22 项 0 差异）。**改算法必须四端同步并跑对拍。**

4 处已验证修复：①自定义 E6 由"替换"改"合并"；②组合循环 `r1>0&&r2>0`；③容差=0 严格；④自定义电阻仅收正数。

---

## 四、RB 取值范围（"结果少"问题的正解）

原先所有端 RB 固定 5 值 `[4.7,10,22,47,100]`，导致很多可实现的方案被漏掉。
DCDC 页提供三种 RB 模式：

| 模式 | RB 来源 | 结果量 | 适用 |
|---|---|---|---|
| ① 常用8值 | 调谐波段滑块 8 档（Auto/4.7k~100k） | 中 | 快速指定手头阻值 |
| ② 扩展E系列 | E6 全系列 4~100 | 中 | 要多些方案 |
| ③ 库存库 | 真实库存电阻（见下） | 多 | **按实际物料找方案** |

### 库存电阻库（`core/inventory.py`）
- `R100W_plus`：100W 以上库存 42 个
- `R50W_100W`：50~100W 库存 24 个
- `R50W_plus`：合并去重
- `R50W_E24_plus`：合并 E24 全序列（含 10/12/20/24/27/30/82/180）

**用户验证方案（3.3V / 0.6VFB）——`python3 py_client/cli.py verify`：**
```
100‖82 /10 → 3.303V     27+27 /12 → 3.300V     180‖180 /20 → 3.300V
27+82  /24 → 3.325V     22+100/27 → 3.311V     68+68  /30 → 3.320V
```
这 6 组只有"③ 库存库(R50W_E24_plus)"模式能全部命中——因为 R2 值 12/20/24/27/30 不在固定 5 值里。
历史教训（2024）：**RB 不能筛出 10~100 之间所有连续值**，必须从离散库存/标准值取。

---

## 五、刻意设计（勿擅自修改）

完整清单见 `docs/DESIGN_DECISIONS.md`。要点：
- **颗数最少优先（最高优先级）**：一颗 RT + 一颗 RB = 用料最少、原理图/PCB 都不用改、BOM 管理最方便——即使多颗方案误差更小也排在后面。
- **误差偏好**：完全准确 > 轻微过压 > 较高过压 > 欠压（欠压排最后）。
  **物理根因**：输出电压经 PCB 走线会压降(IR drop)——需要 5V 时设计成 5.05V，
  压降后到负载端恰好 5V；故正误差允许到 +容差（预留裕量），负误差仅允许 -1%。两者是同一物理事实的两面。
  **视觉映射**：结果色阶 = 零误差翡翠绿 / 超压暖橙渐红 / 欠压冰霜冷蓝（`DcdcTheme.errorColor`）。
- **E6 分压不含 1.5**（拆解含）——三端一致，非 bug。
- **拆解按误差升序**，不套用主程序排序。
- **并联强优先**：PCB 在 RT 上预留并联小电容位，换电容为电阻即可**不改板**实现并联（无伤优化）。
- **K 工具多档位** `[k-0.01,k,k+0.01,k+0.02,k+0.03]`：给用户多个接近目标的档位，原样复刻。
- 电阻上限 1000kΩ、并联比值上限 200、结果封顶 300——均为刻意设计。

---

## 六、测试

```bash
bash tests/gate.sh                 # 四级门禁一键：Python 31 单测 → 跨端对拍 → 四级对拍
bash tests/gate.sh --flutter       # 追加 Flutter 43 项（交互巡检 + 全量点击 + 核心算法 + 双语冒烟）
bash tests/gate_log.sh             # 手动落盘执行体（不配 cron）
```

黄金用例集见 `tests/golden_cases.json`；浮点判定容差 1e-4。

**黄金解速查表**：`docs/黄金解速查表.md`（由 `python3 tests/export_golden_solutions.py` 从全网格遍历提炼）——
75 个误差=0% 的 G0 黄金场景（如 3.3V@0.6V → 22+68/20k、3.3V@0.8V → 100‖220/22k、5.0V@0.6V → 220‖220/15k）
与 159 个 |误差|≤0.5% 的 G1 准黄金场景，可直接抄进原理图。

---

## 七、维护约定

1. 改算法：先改 `miniprogram/utils/calc.js`（真源），同步 `core/dcdc_core.py`、`web/index.html`、`flutter_app/`，跑 `tests/gate.sh`。
2. 改库存：编辑 `core/inventory.py`，同步四端，跑 `py_client/cli.py verify` 确保 6 方案命中。
3. `_archive/` 本地保留、不进版本库（`.gitignore` 已覆盖）；大体积 APK 备份到 NAS `Backups/HW_clac_DCDC_*`。
4. 对应中文思考见各 `docs/` 文档；本 README 与 `docs/DESIGN_DECISIONS.md` 同步维护。
5. Flutter 构建只在 Mac 本地 SSD 执行；APK 构建需 `JAVA_HOME=/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home`（`build_install.sh` 已内置）。
6. **发版备份**：构建 release APK 后，拷到 NAS `Backups/HW_clac_DCDC_<版本>_<日期>/`，附 `.sha256`，并用 `git archive` 备份源码；签名密钥在 `Backups/HW_clac_签名备份/`。
