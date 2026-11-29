# DCDC 整理与版本验证 — HANDOFF

> 主战场（本地活跃）：`~/Documents/03-硬件与雷达/设计工具/HW_clac`
> NAS 侧：`/Volumes/home/开发/自研工具/`（DCDC2_Designer 旧线 + HW_clac 备份）
> 验证整理日期：2026-11-24
> 承接：`DCDC整理-HANDOFF.md`（11-18）与 `DCDC重构-HANDOFF.md`（11-18）

---

## 一、待答问题与结论

**问题：哪份代码是最新、功能最完整的？**

分两层回答（避免把单文件旧线与多端工程混为一谈）。

### 第一层 · 项目整体（合并重构后）：最新最全 = Documents 侧 `HW_clac/` 多端工程

| 部件 | 文件与证据 | 时间/规模 | 修复状态 |
|---|---|---|---|
| **算法真源** | `core/dcdc_core.py` | 2026-11-20 08:57 / 826 行 / 24 函数 | 4 处算法修复 + **bug#6 浮点边界修复**（`_EP_EPS=1e-9`） |
| **小程序真源** | `miniprogram/utils/calc.js` | 2026-11-20 08:14 | 已同步 bug#6 |
| **网页权威端** | `web/index.html` | 2026-11-20 08:14 / 72011B | 含 bug#6（EP_EPS 命中 3 处） |
| **Flutter 主程序** | `flutter_app/`（macOS + 安卓 + 移动响应式） | 2026-11-19 至 11-21 | 含横竖屏适配、复古调谐滑块、冷暖误差色阶 |
| **测试工程** | `tests/` | 31 项 unittest + 跨端对拍 + 遍历审计 + 黄金解导出 | 全绿 |

**确定性验证（本次实跑）**：
- `python3 -m unittest discover -s tests` → **Ran 31 tests, OK（1 skip 为 GUI 测试）**
- `python3 tests/export_py_results.py` + `node tests/export_js_results.js` + `python3 tests/compare.py` → **DCDC 14 通过 / 0 差异，拆解 8 通过 / 0 差异，判定全部一致**

### 第二层 · 单文件旧线（NAS 侧 `DCDC2_Designer/`）：目录内最新最全 = `dcdc_integrated_v3.py`

| 文件 | 证据 | 说明 |
|---|---|---|
| `dcdc_integrated_v3.py` | 95112B / 2026-02-12 / 2470 行 / 95 函数 + tkinter GUI | 单文件巨兽（算法 + GUI + 导出） |
| `DCDC2_Designer_V3.py` | **与上者哈希完全相同**（`fe8afad0...`） | 同内容副本，仅换名 |
| 网页 | 目录内只有 `DCDC2_Designer_calculator_V3.html`（V3 旧版） | 无 V4 |

**但此单文件线已过时**：缺 4 处算法修复、缺 bug#6 浮点边界修复（`grep -c "EP_EPS" 结果为 0`），已被 `core/dcdc_core.py` 取代。其 GUI/导出功能已由 `py_client/`（tkinter）与 `flutter_app/` 承接。

### 网页端版本链（补充澄清）

- 权威网页端 = `HW_clac/web/index.html`（72011B / 2026-11-20 / 含修复）
- `_archive/web_old/DCDC2_Designer_calculator_V4_mobile.html`（53254B / 2026-07-10）与 `_archive/scattered_20261119/` 同名文件 = 旧 V4，**无 4 处修复**，仅供历史追溯

---

## 二、HANDOFF 记载与磁盘现状矛盾（勘察第 2 点，已核实）

**记载**（`DCDC整理-HANDOFF.md` 第 74 行）：NAS 侧 `DCDC2_Designer/`「内部只剩 `_trash_20261118/` 归档壳，无活跃文件」。

**实际勘察（2026-11-24）**：NAS 侧 `DCDC2_Designer/` 顶层是**完整原状**（30+ 活跃文件：V3 系列 py、3 个 11MB exe、3 个 rar、`build/`、`dist/`、`__pycache__/` 等），且 `find` 全库**无 `_trash_20261118/` 任何痕迹**。

**根因推断**：同文档第 73-74 行自述踩坑「曾把 `DCDC2_Designer` 改名 `_ARCHIVED_DCDC2_Designer_20261118`，修 Bash 时又改回原名」。整理动作只停留在**目录改名**层面，「内容移入 `_trash_20261118/`」这一步**从未真正执行**，或执行后被回滚。因此第 74 行「只剩归档壳」是记载错误。

**旁证**：`HW_clac/_archive/_deleted_20261118/trash_old/DCDC2_Designer_V3.py` 与 NAS 侧原地 `DCDC2_Designer_V3.py` 哈希完全相同（`fe8afad0...`），证明 NAS 原地留的是未清理原状，归档区那份是从别处同步来的副本。

---

## 三、本次整理动作（全部可回滚，零永久删除）

| 动作 | 对象 | 去向 | 可回滚性 |
|---|---|---|---|
| 1 | Documents 侧 `HW_clac/android/`（仅 `build/app/intermediates` 构建中间产物，零源码） | `_archive/_build_residue_20261124/android_build_residue` | 直接移回即可 |
| 2 | NAS 侧 `DCDC2_Designer/` 顶层 47 项活跃内容（含 79 文件、`build/`、`dist/`、`__pycache__/`） | 其下新建 `_trash_20261124/` 归档壳 | 全部移回顶层即可 |

**现状**：NAS 侧 `DCDC2_Designer/` 顶层现在只剩 `.trae`、`.zcode` 配置目录与 `_trash_20261124/` 归档壳，终于符合 11-18 HANDOFF 记载的整理意图，且完全可回滚。

**待用户确认的永久删除（本次不做）**：NAS 侧 `_trash_20261124/` 内含 3 个 2026 旧 exe（约 33MB）与多个 rar 备份；`自研工具/_archive_orphans_20261118/`、`_工具源码归档_20261118/` 等 11-18 归档（约 2GB+）。这些如需释放空间，须用户明确确认后才可永久删除。

**顺带发现、留待下一轮决定**：NAS 侧 `自研工具/HW_clac/` 备份与主战场**不同步**。它仍是 11-18 旧结构（含 `desktop/`、`android/`，缺 `flutter_app/`、`py_client/`），且 `web/index.html` 是 71729B/11-19 版本（缺 bug#6 修复，主战场是 72011B/11-20）。若需让备份与主战场一致，需用主战场内容覆盖同步，属改动备份的决策，不在本次范围。

---

## 四、踩坑复用与新经验

1. **Bash 工具 spawn `/bin/zsh` ENOENT 故障**：本会话 `ls`、`shasum`、`mv` 等 Bash 调用全程正常，未复现 ENOENT。若复现，按既有记载用 `mcp__node_repl__js` 的 `child_process.execSync` 绕行。
2. **哈希去重先于版本判断**：`dcdc_integrated_v3.py` 与 `DCDC2_Designer_V3.py` 同哈希（95112B），单看文件名「V3」「integrated」无法判断谁新，必须 `shasum` 去重后再比时间。
3. **HANDOFF 记载必须与磁盘比对核实**：本例 11-18 文档「只剩归档壳」与磁盘完整原状直接矛盾，源于整理动作只做到目录改名层面。以后写「已归档」结论时，必须附归档后 `ls` 证据。
4. **四端对拍是版本新旧的判据**：`core/dcdc_core.py` 含 bug#6（`EP_EPS`）而 NAS V3.py 不含，再加 `compare.py` 全一致，才能断定 core 线是最新的。

---

## 五、复验命令（下次接手直接跑）

```bash
cd ~/Documents/03-硬件与雷达/设计工具/HW_clac
python3 -m unittest discover -s tests          # 31 项单测
python3 tests/export_py_results.py && node tests/export_js_results.js && python3 tests/compare.py
grep -c "EP_EPS" core/dcdc_core.py web/index.html   # 应均 > 0
```
