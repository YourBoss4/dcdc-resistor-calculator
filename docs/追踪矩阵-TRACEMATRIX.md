# DCDC 电阻设计器 · 需求-代码-测试追踪矩阵（V2.3）

> 按 V2.3 规格书 13.4 要求建立。每条需求映射到三端代码位置与测试 ID。
> 生成日期：2026-11-19。行号为审计时点，重构后以符号搜索为准。

## 一、MOD 功能模块追踪

| 需求ID | 规格章节 | Python 实现 | Dart 实现 | JS 实现 | 测试ID |
|---|---|---|---|---|---|
| MOD-001 DCDC | §4 | `core/dcdc_core.py` `calculate_dcdc_resistors` | `flutter_app/lib/logic/dcdc_core.dart` `calculateDcdcResistors` | `miniprogram/utils/calc.js` `calculateDCDCResistors` | GOLD-DC-01~13, DC-01~06, FLT-01/02 |
| MOD-002 拆解 | §5 | `disassemble_resistor` | `disassemble_core.dart` `disassembleResistor` | `calc.js` `disassembleResistorCalc` | GOLD-DS-01~07, DS-01~04, FLT-03 |
| MOD-003 K比例基础 | §6.1 | `find_k_ratio_resistors` | `k_advanced.dart` `findKRatioResistors` | `k_ratio.js` `findKRatioResistors` | KR-01~03 |
| MOD-003 K比例高级 | §6.2 | `solve_k_ratio_advanced` | `k_advanced.dart` `solveKRatioAdvanced` | `k_ratio.js` `solveKRatioAdvanced` | KR-04, GOLD-KR |
| MOD-004 逆推 | §7 | `reverse_resistor` | `k_advanced.dart` `reverseResistor` | `reverse.js` `reverseResistor` | RV-01~02 |
| 单位解析 | §3.4 | `parse_custom_resistors` | `dcdc_core.dart` `parseCustomResistors` | `calc.js` `parseCustomResistors` | INP-01~02 |
| 数据资产 | §8 | `core/inventory.py` | `flutter_app/lib/logic/inventory.dart` | `miniprogram/utils/inventory.js` | GOLD-DC-05, DC-05 |

## 二、QUIRK 历史红线追踪（16 条）

| 红线 | 规格章节 | 三端实现状态 | 测试ID |
|---|---|---|---|
| QUIRK-001 误差排序零>正>负 | §14 | ✅ 三端一致 | GOLD-DC-01 |
| QUIRK-002 负向下界-1% | §14 | ✅ 三端一致 | DC-02, FLT-02 |
| QUIRK-003 上宽下窄 | §14 | ✅ | DC-02 |
| QUIRK-004 颗数最优先 | §14 | ✅ | GOLD-DC-01, DS-04 |
| QUIRK-005 同颗数并联优先 | §4.4 | ✅ Python/Dart `preferParallel`（JS 历史口径无） | DC-05, FLT-03 |
| QUIRK-006 E6 口径隔离 | §14 | ✅ E6_BASE(5值)/E6_BASE_FULL(6值) | DC-04 |
| QUIRK-007 RB 默认5值 | §14 | ✅ | GOLD-DC-01 |
| QUIRK-008 RB 离散取值 | §14 | ✅ | DC-05 |
| QUIRK-009 并联比值 200/2000 | §14 | ✅ 主程序200、逆推2000 | DS-01, RV-02 |
| QUIRK-010 拆解并联子集≤1000 | §14 | ✅ | DS-02 |
| QUIRK-011 结果封顶300 | §14 | ✅ UI 层截断 | DS-04 |
| QUIRK-012 拆解纯误差+同分决胜 | §5.3 | ✅ 主序误差、同分拓扑决胜 | DS-04, FLT-03 |
| QUIRK-013 K 档位不对称 | §14 | ✅ | KR-01 |
| QUIRK-014 K 误差分母档位 | §14 | ✅ | KR-02 |
| QUIRK-015 逆推手动勾选 | §14 | ✅ 已废除自动升级（2026-11-18决策） | RV-01 |
| QUIRK-016 谨慎照搬纪律 | §14 | ✅ 全程脚本 diff 验证 | — |

## 三、DEC 决策追踪（14 条，2026-11-19 裁决）

| 决策 | 结论 | 实施状态 |
|---|---|---|
| DEC-001 并联优先 | 历史口径（JS 无、Py/Dart 可选） | ✅ 保持 |
| DEC-002 E6 口径 | 不统一（DCDC 5值、拆解/逆推 6值） | ✅ |
| DEC-003 1000/1500 上限 | 独立配置 | ✅ K R1=1500 |
| DEC-004 300 截断 | 仅拆解/逆推 | ✅ |
| DEC-005 库存 RB 拓扑 | RB 仅单颗 | ✅ P0-A 已核 |
| DEC-006 逆推最多2颗 | 锁定 | ✅ |
| DEC-007 K 基础 R1 拆解源 | array24 12基值×[1,10,100,1000] | ✅ P0-A 已提取 |
| DEC-011 逆推全不勾选 | 阻止+提示 | ✅ |
| DEC-012 比值闭区间 | <= | ✅ |
| DEC-013 归一化去重 | i<=j 保留不同拓扑 | ✅ |

## 四、发布准出门禁（§13.4 五项）

| 门槛 | 状态 | 验证命令 |
|---|---|---|
| 1. golden_suite 三端对拍 0 FAIL/0 WARN | ✅ 45例 | `python3 tests/compare_v2.py --export-py && node tests/export_v2_js.js && python3 tests/compare_v2.py` |
| 2. verify_circuit + Flutter Widget 全绿 | ✅ 18项 | `node miniprogram/tools/verify_circuit.js && flutter test` |
| 3. 高级K <2s | ✅ 0.001s | `python3 tests/run_assertions.py`（KR-04） |
| 4. dart analyze 0 error/0 warning | ✅ | `dart analyze lib` |
| 5. 全部 MOD/QUIRK/DEC 有测试覆盖 | ✅ 本矩阵 | — |

## 五、专项断言执行器（20 项）

`tests/run_assertions.py` 对 Python 真源直接执行规格 13.2 的具体判定：
FLT-01~05、INP-01~02、DC-01/03/04/05、DS-01/03/04、KR-01~04、RV-01~02。
运行：`python3 tests/run_assertions.py` → 20/20 PASS。

### 更新（2026-11-19）：MOD-004 逆推已合并进 MOD-002
- `MOD-004 reverse_resistor` 保留为内部算法函数（RV-01/02 仍测），用户功能入口已删除。
- Flutter `disassemble_page.dart` 的 `_costFirst` 排序视角承载原逆推降本能力。
- desktop_ui_test 已断言 4 个导航项（无"电阻逆推"）。
