/// DCDC 分压电阻计算核心算法 —— 移植自 core/dcdc_core.py
///
/// 保持与 Python 真源的函数/常量一一对应，另保留少量 camelCase 兼容别名
/// （generateResArray / parallelResistance / formatResistance / DisassembleResult 的旧调用）。
///
/// 刻意设计（勿擅自「修正」）：
///   - 误差排序：零误差 → 正误差(过压) → 负误差(欠压)，欠压优先级最低；
///   - 颗数最少最优先；preferParallel=true 时并联强优先（不改 PCB）；
///   - 负误差筛选下界固定 -1%（容差为 0 时下界为 0）；
///   - E6 分压基值不含 1.5，拆解用完整 E6（含 1.5）。
library;

import 'dart:math' as math;

// ---- 1. 电阻系列常量 ----

/// DCDC 分压专用 E6 基值 (1~10)，刻意不含 1.5 —— 与三端一致，非遗漏。
const List<double> e6Base = [1.0, 2.2, 3.3, 4.7, 6.8];
const List<double> E6_BASE = e6Base;

/// 元器件拆解用完整 E6 基值，含 1.5。
const List<double> e6BaseFull = [1.0, 1.5, 2.2, 3.3, 4.7, 6.8];
const List<double> E6_BASE_FULL = e6BaseFull;

const List<double> e12Base = [
  1.0, 1.2, 1.5, 1.8, 2.2, 2.7, 3.3, 3.9, 4.7, 5.6, 6.8, 8.2,
];
const List<double> E12_BASE = e12Base;

const List<double> e24Base = [
  1.0, 1.1, 1.2, 1.3, 1.5, 1.6, 1.8, 2.0, 2.2, 2.4, 2.7, 3.0,
  3.3, 3.6, 3.9, 4.3, 4.7, 5.1, 5.6, 6.2, 6.8, 7.5, 8.2, 9.1,
];
const List<double> E24_BASE = e24Base;

const List<double> e96Base = [
  1.0, 1.02, 1.05, 1.07, 1.1, 1.13, 1.15, 1.18, 1.21, 1.24, 1.27, 1.3,
  1.33, 1.37, 1.4, 1.43, 1.47, 1.5, 1.54, 1.58, 1.62, 1.65, 1.69, 1.74,
  1.78, 1.82, 1.87, 1.91, 1.96, 2.0, 2.05, 2.1, 2.15, 2.21, 2.26, 2.32,
  2.37, 2.43, 2.49, 2.55, 2.61, 2.67, 2.74, 2.8, 2.87, 2.94, 3.01, 3.09,
  3.16, 3.24, 3.32, 3.4, 3.48, 3.57, 3.65, 3.74, 3.83, 3.92, 4.02, 4.12,
  4.22, 4.32, 4.42, 4.53, 4.64, 4.75, 4.87, 4.99, 5.11, 5.23, 5.36, 5.49,
  5.62, 5.76, 5.9, 6.04, 6.19, 6.34, 6.49, 6.65, 6.81, 6.98, 7.15, 7.32,
  7.5, 7.68, 7.87, 8.06, 8.25, 8.45, 8.66, 8.87, 9.09, 9.31, 9.53, 9.76,
];
const List<double> E96_BASE = e96Base;

/// DCDC 下偏置 RB 的常用 5 值（默认口径，BOM 最简）。
const List<double> rbValues = [4.7, 10, 22, 47, 100];
const List<double> RB_VALUES = rbValues;

/// 排序时的「常用阻值」加分集合。
const List<double> commonResistors = [10, 47, 100];
const List<double> COMMON_RESISTORS = commonResistors;

/// 倍率，配合基值生成 1kΩ~1MΩ 电阻库。
const List<double> multipliers = [1, 10, 100, 1000];
const List<double> MULTIPLIERS = multipliers;

const double rtMin = 1.0;
const double rtMax = 1000.0;
const double RT_MIN = rtMin;
const double RT_MAX = rtMax;

/// 并联两阻比值上限；超过则跳过（主程序口径，逆推小工具用 2000）。
const double parallelMaxRatio = 200.0;
const double PARALLEL_MAX_RATIO = parallelMaxRatio;

// RB 取值模式
const String rbModeCommon = 'common';
const String rbModeExtended = 'extended';
const String rbModeInventory = 'inventory';
const String RB_MODE_COMMON = rbModeCommon;
const String RB_MODE_EXTENDED = rbModeExtended;
const String RB_MODE_INVENTORY = rbModeInventory;

const double rbExtendedMin = 4.0;
const double rbExtendedMax = 100.0;
const double RB_EXTENDED_MIN = rbExtendedMin;
const double RB_EXTENDED_MAX = rbExtendedMax;

// ---- 2. 基础工具函数 ----

/// 按 基数 × 倍率 生成电阻序列并去重排序（等价 Python generate_res_array）。
List<double> generateResArray(List<double> baseValues, {double maxK = rtMax}) {
  final out = <double>{};
  for (final base in baseValues) {
    for (final mult in multipliers) {
      final r = base * mult;
      if (r >= 1.0 && r <= maxK) {
        // Python round(x*100)/100：本场景 2 位小数不出现 .5 边界，round 等价。
        out.add((r * 100).round() / 100);
      }
    }
  }
  final list = out.toList()..sort();
  return List<double>.unmodifiable(list);
}

/// generate_res_array 的 Python 命名别名。
List<double> generateResArrayPy(List<double> baseValues, {double maxK = rtMax}) =>
    generateResArray(baseValues, maxK: maxK);

/// DCDC 分压用 E6 候选（5 基值，不含 1.5）。
List<double> generateE6Resistors() => generateResArray(e6Base);
List<double> generate_e6_resistors() => generateE6Resistors();

/// 两电阻串联：R = R1 + R2。
double seriesResistance(double r1, double r2) => r1 + r2;
double series_resistance(double r1, double r2) => seriesResistance(r1, r2);

/// 两电阻并联：R = R1·R2 / (R1+R2)；0/非有限/比值 > maxRatio 时返回 null。
double? parallelResistance(double r1, double r2, {double maxRatio = parallelMaxRatio}) {
  if (r1 == 0 || r2 == 0) return null;
  if (!r1.isFinite || !r2.isFinite) return null;
  if (r1 <= 0 || r2 <= 0) return null;
  final ratio = math.max(r1, r2) / math.min(r1, r2);
  if (ratio > maxRatio) return null;
  return (r1 * r2) / (r1 + r2);
}
double? parallel_resistance(double r1, double r2,
        {double maxRatio = parallelMaxRatio}) =>
    parallelResistance(r1, r2, maxRatio: maxRatio);

/// 四舍五入到 3 位小数，等价 JS parseFloat(x.toFixed(3)) / Python _round3。
double round3(double value) => ((value + 1e-12) * 1000).round() / 1000;

/// 严格解析「自定义电阻」输入字符串（规格 3.4 确定性单位解析状态机）。
///
/// 支持：
///   - 纯数字（无后缀）：直接作为 kΩ，如 "10" -> 10.0 kΩ
///   - 单位后缀（换算至 kΩ）：
///       'm'/'mΩ'  -> ×1e-6（毫欧）
///       'R'/'r'/'Ω' -> ×1e-3（欧）
///       'k'/'K'/'kΩ'/'KΩ' -> ×1
///       'M'/'MΩ'  -> ×1e3
///   - 丝印简写（单位字母置于小数点位置）："4R7" -> 0.0047，"2K2" -> 2.2，"1M5" -> 1500.0
///
/// 仅接受正数、有限值；0 / 负数 / NaN / Infinity / 非法混合字符一律丢弃。
/// round 到 6 位消除浮点噪声（470R 与 470Ω 都归一为 0.47），再去重保留首现顺序。
const Map<String, double> _customSuffix = {
  'm': 1e-6, 'mΩ': 1e-6,
  'r': 1e-3, 'R': 1e-3, 'Ω': 1e-3,
  'k': 1.0, 'K': 1.0, 'kΩ': 1.0, 'KΩ': 1.0,
  'M': 1e3, 'MΩ': 1e3,
};
const Map<String, double> _customSilk = {'R': 1e-3, 'K': 1.0, 'M': 1e3};

final RegExp _customSilkRe = RegExp(r'^(\d+)([RKM])(\d+)$');
final RegExp _customNumberRe = RegExp(r'^\d+(\.\d+)?$');
final RegExp _customSuffixRe =
    RegExp(r'^(\d+(?:\.\d+)?)(mΩ|kΩ|MΩ|Ω|m|r|R|k|K|M)$');

double? _parseCustomToken(String token) {
  token = token.trim();
  if (token.isEmpty) return null;
  // 丝印简写：数字+单位字母+数字，如 4R7 / 2K2 / 1M5
  final silk = _customSilkRe.firstMatch(token);
  if (silk != null) {
    final num = double.tryParse('${silk.group(1)}.${silk.group(3)}');
    if (num == null) return null;
    return num * _customSilk[silk.group(2)]!;
  }
  // 纯数字（无后缀）→ kΩ
  if (_customNumberRe.hasMatch(token)) {
    return double.tryParse(token);
  }
  // 数字 + 单位后缀
  final suf = _customSuffixRe.firstMatch(token);
  if (suf != null) {
    final num = double.tryParse(suf.group(1)!);
    if (num == null) return null;
    return num * _customSuffix[suf.group(2)]!;
  }
  return null;
}

List<double> parseCustomResistors(String? text) {
  if (text == null || text.isEmpty) return <double>[];
  final parsed = <double>[];
  final seen = <double>{};
  for (final raw in text.split(',')) {
    final value = _parseCustomToken(raw);
    if (value == null || value <= 0 || !value.isFinite) continue;
    // round 到 6 位消除浮点噪声（470R 与 470Ω 都应归一为 0.47），再去重保留首现顺序
    final rounded = (value * 1e6).round() / 1e6;
    if (seen.add(rounded)) parsed.add(rounded);
  }
  return parsed;
}
List<double> parse_custom_resistors(String? text) => parseCustomResistors(text);

// ---- 3. DCDC 分压计算 ----

/// 一个 RT 候选方案：单颗 / 串联 / 并联。
class Rtcandidate {
  final double rt;
  final String method;
  final List<double> resistors;

  Rtcandidate(this.rt, this.method, this.resistors);
}

/// DCDC 分压计算结果。
class DcdcResult {
  final double rt;
  final double rb;
  final double actualVout;
  final double errorMv;
  final double errorPercent;
  final String method;
  final List<double> resistors;
  final int resistorTypes;
  final int commonScore;
  final int resistorCount;

  DcdcResult({
    required this.rt,
    required this.rb,
    required this.actualVout,
    required this.errorMv,
    required this.errorPercent,
    required this.method,
    required this.resistors,
    required this.resistorTypes,
    required this.commonScore,
    required this.resistorCount,
  });

  Map<String, dynamic> toMap() => {
        'rt': rt,
        'rb': rb,
        'actual_vout': actualVout,
        'error_mv': errorMv,
        'error_percent': errorPercent,
        'method': method,
        'resistors': List<double>.from(resistors),
        'resistor_types': resistorTypes,
        'common_score': commonScore,
        'resistor_count': resistorCount,
      };
}

/// 生成 RT 候选集合：单颗 + 两颗串联 + 两颗并联。
///
/// - E6 始终参与，自定义值作为补充；
/// - inventory 给定时与 E6 合并为单颗候选池（使 100||82、27+82 等库存方案命中）；
/// - 每个候选限制在 [RT_MIN, RT_MAX]，两阻均须为正。
List<Rtcandidate> getRtCandidates({List<double>? customE6, List<double>? inventory}) {
  final custom = customE6 ?? <double>[];
  final pool = <double>[...generateE6Resistors()];
  for (final v in custom) {
    if (v > 0 && v.isFinite) pool.add(v);
  }
  if (inventory != null && inventory.isNotEmpty) {
    for (final v in inventory) {
      if (v > 0 && v <= rtMax && v.isFinite) pool.add(v);
    }
  }

  final candidates = <Rtcandidate>[];
  // 单颗
  for (final r in pool) {
    if (r >= rtMin && r <= rtMax) {
      candidates.add(Rtcandidate(r, '单颗', [r]));
    }
  }
  // 两颗组合（串联 + 并联），组合可重复（combinations_with_replacement）
  for (int i = 0; i < pool.length; i++) {
    for (int j = i; j < pool.length; j++) {
      final r1 = pool[i];
      final r2 = pool[j];
      if (r1 <= 0 || r2 <= 0) continue;
      final seriesValue = seriesResistance(r1, r2);
      if (seriesValue >= rtMin && seriesValue <= rtMax) {
        candidates.add(Rtcandidate(seriesValue, '串联', [r1, r2]));
      }
      final parallelValue = parallelResistance(r1, r2);
      if (parallelValue != null &&
          parallelValue >= rtMin &&
          parallelValue <= rtMax) {
        candidates.add(Rtcandidate(parallelValue, '并联', [r1, r2]));
      }
    }
  }

  // 去重：相同阻值 + 相同方式 + 相同用料 视为同一方案
  final seen = <String>{};
  final unique = <Rtcandidate>[];
  for (final c in candidates) {
    final sorted = [...c.resistors]..sort();
    final key = '${round3(c.rt).toStringAsFixed(3)}-${c.method}-${sorted.join(',')}';
    if (seen.add(key)) unique.add(c);
  }
  return unique;
}

List<Rtcandidate> get_rt_candidates({List<double>? customE6, List<double>? inventory}) =>
    getRtCandidates(customE6: customE6, inventory: inventory);

/// generateRTCandidates 兼容旧 UI 的别名。
List<Rtcandidate> generateRTCandidates({List<double>? customE6}) =>
    getRtCandidates(customE6: customE6);

/// 返回下偏置 RB 的取值列表。customRb 显式给定时优先。
List<double> getRbValues({
  String mode = rbModeCommon,
  List<double>? customRb,
  List<double>? inventory,
}) {
  if (customRb != null && customRb.isNotEmpty) {
    final set = <double>{};
    for (final v in customRb) {
      if (v > 0 && v.isFinite) set.add(v);
    }
    final out = set.toList()..sort();
    return List<double>.unmodifiable(out);
  }
  if (mode == rbModeInventory && inventory != null && inventory.isNotEmpty) {
    final set = <double>{};
    for (final v in inventory) {
      if (v > 0 && v <= rtMax && v.isFinite) set.add(v);
    }
    final out = set.toList()..sort();
    return List<double>.unmodifiable(out);
  }
  if (mode == rbModeExtended) {
    final out = <double>{};
    for (final v in generateResArray(e6BaseFull)) {
      if (v >= rbExtendedMin && v <= rbExtendedMax) out.add(v);
    }
    return List<double>.unmodifiable(out.toList()..sort());
  }
  return List<double>.unmodifiable(rbValues);
}
List<double> get_rb_values({
  String mode = rbModeCommon,
  List<double>? customRb,
  List<double>? inventory,
}) =>
    getRbValues(mode: mode, customRb: customRb, inventory: inventory);

/// 误差类型：0=零误差，1=正误差(过压)，2=负误差(欠压)。
int _errorType(double errorMv) =>
    errorMv.abs() < 0.001 ? 0 : (errorMv > 0 ? 1 : 2);

/// DCDC 结果排序键，严格对应 Python _dcdc_sort_key：
///   颗数 → (并联优先时 method_rank) → 误差类型 → 误差绝对值 → 种类 → 常用值
List<dynamic> _dcdcSortKey(DcdcResult r, bool preferParallel) {
  final methodRank =
      (preferParallel && (r.method == '并联' || r.method == '三并')) ? 0 : 1;
  return [
    r.resistorCount,
    preferParallel ? methodRank : 0,
    _errorType(r.errorMv),
    r.errorPercent.abs(),
    r.resistorTypes,
    -r.commonScore,
  ];
}

int _compareSortKey(List<dynamic> a, List<dynamic> b) {
  for (int i = 0; i < a.length; i++) {
    final av = a[i];
    final bv = b[i];
    if (av is num && bv is num) {
      final c = av.compareTo(bv);
      if (c != 0) return c;
    } else {
      final c = av.toString().compareTo(bv.toString());
      if (c != 0) return c;
    }
  }
  return 0;
}

/// DCDC 分压主入口（等价 Python calculate_dcdc_resistors）。
///
/// 公式：Vout = VFB × (1 + RT/RB) → k = Vout/VFB − 1 → RT = k·RB
///
/// [tolerance] 容差百分比上限；0 表示精确相等。负误差筛选下界固定 -1%。
/// [preferParallel] true 时并联组强优先（颗数相同的前提下），对应「不改 PCB」需求。
List<DcdcResult> calculateDcdcResistors({
  required double vout,
  required double vfb,
  double tolerance = 3,
  List<double>? customE6,
  String rbMode = rbModeCommon,
  List<double>? customRb,
  List<double>? inventory,
  bool preferParallel = false,
}) {
  if (vout <= 0 || vfb <= 0 || vfb >= vout) {
    // 规格 3.4 / DC-03：物理不可达直接返回空结果，严禁抛异常或生成负阻值/NaN
    return <DcdcResult>[];
  }
  if (tolerance < 0 || !tolerance.isFinite) {
    throw ArgumentError.value(tolerance, 'tolerance', 'must be a non-negative finite number');
  }

  final rtCandidates = getRtCandidates(customE6: customE6, inventory: inventory);
  final rbValues = getRbValues(mode: rbMode, customRb: customRb, inventory: inventory);
  // bug#6（2026-11-20 四端同步修复）：容差边界浮点噪声会把精确解拒之门外。
  // 例：0.6*(1+10/20)=0.8999999999999999 → ep=-1.2e-14 < 0，K=0.5 教科书解在
  // tolerance=0 时静默消失。EPS=1e-9 个百分点只吸收浮点噪声，不引入伪解。
  const epEps = 1e-9;
  final lowerBound = (tolerance == 0 ? 0.0 : -1.0) - epEps;
  final upperBound = tolerance + epEps;
  final results = <DcdcResult>[];

  for (final rb in rbValues) {
    for (final candidate in rtCandidates) {
      final rt = candidate.rt;
      final actualVout = vfb * (1.0 + rt / rb);
      final errorMv = (actualVout - vout) * 1000;
      final errorPercent = ((actualVout - vout) / vout) * 100;
      if (errorPercent < lowerBound || errorPercent > upperBound) continue;

      final resistors = candidate.resistors;
      final types = resistors.toSet().length;
      int score = 0;
      for (final r in resistors) {
        if (commonResistors.contains(r)) score++;
      }
      results.add(DcdcResult(
        rt: rt,
        rb: rb,
        actualVout: actualVout,
        errorMv: errorMv,
        errorPercent: errorPercent,
        method: candidate.method,
        resistors: List<double>.from(resistors),
        resistorTypes: types,
        commonScore: score,
        resistorCount: resistors.length,
      ));
    }
  }

  // Dart 的 List.sort 不是稳定排序；先按插入序编号作末级 tie-break，
  // 保证与 Python 稳定 sort 在完全同键时的输出顺序一致。
  final indexed = <(List<dynamic>, int, DcdcResult)>[];
  for (int i = 0; i < results.length; i++) {
    indexed.add((_dcdcSortKey(results[i], preferParallel), i, results[i]));
  }
  indexed.sort((a, b) {
    final c = _compareSortKey(a.$1, b.$1);
    return c != 0 ? c : a.$2.compareTo(b.$2);
  });
  return indexed.map((e) => e.$3).toList();
}

/// 兼容旧 UI 的驼峰别名（默认 preferParallel=false，与三端对拍口径一致）。
List<DcdcResult> calculateDCDC({
  required double vout,
  required double vfb,
  double tolerance = 3,
  List<double>? customE6,
}) =>
    calculateDcdcResistors(
      vout: vout,
      vfb: vfb,
      tolerance: tolerance,
      customE6: customE6,
    );

List<DcdcResult> calculate_dcdc_resistors({
  required double vout,
  required double vfb,
  double tolerance = 3,
  List<double>? customE6,
  String rbMode = rbModeCommon,
  List<double>? customRb,
  List<double>? inventory,
  bool preferParallel = false,
}) =>
    calculateDcdcResistors(
      vout: vout,
      vfb: vfb,
      tolerance: tolerance,
      customE6: customE6,
      rbMode: rbMode,
      customRb: customRb,
      inventory: inventory,
      preferParallel: preferParallel,
    );

/// 格式化电阻值（≥1000 显示 MΩ，否则 kΩ）—— 旧 UI 使用。
String formatResistance(double r) {
  if (r >= 1000) return '${(r / 1000).toStringAsFixed(2)} MΩ';
  return '${r.toStringAsFixed(r < 10 ? 2 : 1)} kΩ';
}
