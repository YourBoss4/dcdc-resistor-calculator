/// 库存电阻值库（单位 kΩ）—— 移植自 core/inventory.py
///
/// 本文件是库存数据的 Dart 真源，与 Python/Web/Mini 四端共享同一份数据。
/// 修改库存后必须用 6 个验证方案（VERIFY_CASES_3V3_0V6）验收。

/// 100W 以上功率档库存
const List<double> R100W_PLUS = [
  10, 1, 4.7, 0.1, 0.022, 47, 20, 0.033, 0.24, 1000, 3.3, 51, 1.5, 15,
  0.047, 0.01, 33, 68, 100, 5.1, 1.8, 2, 150, 27, 300, 470, 18, 510, 22,
  120, 30, 0.47, 12, 6.2, 1.2, 200, 0.56, 24, 0.027, 330, 56, 5.6,
];

/// 50W~100W 功率档库存
const List<double> R50W_100W = [
  0.01, 0.039, 0.0047, 0.1, 4.7, 270, 5.1, 0.082, 0.033, 100, 51,
  24, 1000, 10, 1, 20, 53.6, 0.47, 18, 0.051, 47, 39, 4700, 2.2,
];

/// 50W 以上合并去重（保持首次出现顺序，等价 Python dict.fromkeys）
final List<double> R50W_PLUS = _orderedUnique<double>([...R100W_PLUS, ...R50W_100W]);

/// 标准完整 E24 序列（含中间值）
const List<double> ARRAY24 = [
  1.0, 1.1, 1.2, 1.3, 1.5, 1.6, 1.8, 2.0, 2.2, 2.4, 2.7, 3.0, 3.3, 3.6,
  3.9, 4.3, 4.7, 5.1, 5.6, 6.2, 6.8, 7.5, 8.2, 9.1, 10, 12, 15, 18, 20,
  22, 24, 27, 30, 33, 39, 47, 51, 56, 62, 68, 75, 82, 91, 100, 120, 150,
  180, 200, 220, 240, 270, 300, 330, 390, 470, 510, 560, 620, 680, 750,
  820, 910, 1000,
];

/// 标准完整 E96 序列
const List<double> ARRAY96 = [
  1.00, 1.02, 1.05, 1.07, 1.10, 1.13, 1.15, 1.18, 1.21, 1.24, 1.27, 1.30,
  1.33, 1.37, 1.40, 1.43, 1.47, 1.50, 1.54, 1.58, 1.62, 1.65, 1.69, 1.74,
  1.78, 1.82, 1.87, 1.91, 1.96, 2.00, 2.05, 2.10, 2.15, 2.21, 2.26, 2.32,
  2.37, 2.43, 2.49, 2.55, 2.61, 2.67, 2.74, 2.80, 2.87, 2.94, 3.01, 3.09,
  3.16, 3.24, 3.32, 3.40, 3.48, 3.57, 3.65, 3.74, 3.83, 3.92, 4.02, 4.12,
  4.22, 4.32, 4.42, 4.53, 4.64, 4.75, 4.87, 4.99, 5.11, 5.23, 5.36, 5.49,
  5.62, 5.76, 5.90, 6.04, 6.19, 6.34, 6.49, 6.65, 6.81, 6.98, 7.15, 7.32,
  7.50, 7.68, 7.87, 8.06, 8.25, 8.45, 8.66, 8.87, 9.09, 9.31, 9.53, 9.76,
  10.0,
];

/// 倍率：0.1 ~ 100000（比主程序 [1,10,100,1000] 覆盖范围更大）
const List<double> multipliersWide = [0.1, 1, 10, 100, 1000, 10000, 100000];

/// 与 Python `[round(r*m, 3) for r in ARRAY24 for m in MULTIPLIERS_WIDE]` 等价。
///
/// Python 的 round 采用「四舍六入五成双」，Dart 的 [double.round] 是 half-away-from-zero；
/// 这里显式实现 half-even，确保跨端阻值完全一致。
final List<double> E24_VALUES = _round3List(_expandSeries(ARRAY24));

/// 同 E24_VALUES，基于 ARRAY96 生成。
final List<double> E96_VALUES = _round3List(_expandSeries(ARRAY96));

/// 渐进式叠加库存（供「逆推降本」分级升级使用）
final List<double> R50W_E24_PLUS = _orderedUnique<double>([...R50W_PLUS, ...E24_VALUES]);

/// 一个验证方案：(方案描述, RT 表达式, RT 值 kΩ, RB 值 kΩ, 标称输出 V)
class VerifyCase {
  final String name;
  final String rtExpression;
  final double rt;
  final double rb;
  final double expected;

  const VerifyCase(this.name, this.rtExpression, this.rt, this.rb, this.expected);
}

/// 用户提供的验证方案（3.3V / 0.6VFB，k=4.5）
const List<VerifyCase> VERIFY_CASES_3V3_0V6 = [
  VerifyCase('100||82', '100 * 82 / (100 + 82)', 100 * 82 / (100 + 82), 10, 3.303),
  VerifyCase('27+27', '27 + 27', 27 + 27, 12, 3.300),
  VerifyCase('180||180', '180 * 180 / (180 + 180)', 180 * 180 / (180 + 180), 20, 3.300),
  VerifyCase('27+82', '27 + 82', 27 + 82, 24, 3.325),
  VerifyCase('22+100', '22 + 100', 22 + 100, 27, 3.311),
  VerifyCase('68+68', '68 + 68', 68 + 68, 30, 3.320),
];

/// 库存库注册名 → 数据
final Map<String, List<double>> INVENTORIES = {
  'R100W_plus': R100W_PLUS,
  'R50W_100W': R50W_100W,
  'R50W_plus': R50W_PLUS,
  'R50W_E24_plus': R50W_E24_PLUS,
  'E24_values': E24_VALUES,
  'E96_values': E96_VALUES,
};

/// 精度快捷选项（原工具 UI 按钮值）
const List<MapEntry<String, double>> PRESET_PRECISIONS = [
  MapEntry('2%', 0.02),
  MapEntry('1%', 0.01),
  MapEntry('0.1%', 0.001),
  MapEntry('0.01%', 0.0001),
  MapEntry('0误差', 0),
];

// ---- 内部工具 ----

/// 按首次出现顺序去重（等价 Python dict.fromkeys）
List<T> _orderedUnique<T>(Iterable<T> values) {
  final seen = <T>{};
  final out = <T>[];
  for (final v in values) {
    if (seen.add(v)) out.add(v);
  }
  return out;
}

List<double> _expandSeries(List<double> bases) {
  final out = <double>[];
  for (final r in bases) {
    for (final m in multipliersWide) {
      out.add(r * m);
    }
  }
  return out;
}

/// Python round(x, 3)，half-even。
double _round3Py(double value) {
  final scaled = value * 1000;
  final floor = scaled.floor();
  final diff = scaled - floor;
  int n;
  if (diff > 0.5) {
    n = floor + 1;
  } else if (diff < 0.5) {
    n = floor;
  } else {
    n = floor.isEven ? floor : floor + 1;
  }
  return n / 1000;
}

List<double> _round3List(List<double> values) =>
    values.map(_round3Py).toList(growable: false);
