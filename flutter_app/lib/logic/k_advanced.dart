/// K 比例设计 / 电阻逆推降本 / 高级求解 —— 移植自 core/dcdc_core.py 第五节
///
/// 包含：find_k_ratio_resistors / solve_k_ratio_advanced / reverse_resistor /
/// build_resistor_combinations。
///
/// 刻意设计（勿擅自「修正」）：
///   - find_k_ratio_resistors 用不对称档位 [k-0.01, k, k+0.01, k+0.02, k+0.03]；
///   - 高级求解优先级：颗数少 > 用户数组位次 > E24 > E96 > 误差小；
///   - maxParts=1/2/3 分别控制单颗 / 单颗+两串两并 / 再加三并。
library;

import 'dart:math' as math;

import 'dcdc_core.dart'
    show
        E6_BASE_FULL,
        E12_BASE,
        E24_BASE,
        e6Base,
        generateResArray,
        parallelResistance,
        rbExtendedMin,
        rbExtendedMax,
        round3;
import 'inventory.dart' show ARRAY24, ARRAY96;

// ---- 1. K 比例设计（多档位） ----

/// find_k_ratio_resistors 的结果项。
class KRatioResult {
  final double r1;
  final double r2;
  final double kActual;
  final double kTarget;
  final double error;
  final bool direct;

  const KRatioResult({
    required this.r1,
    required this.r2,
    required this.kActual,
    required this.kTarget,
    required this.error,
    required this.direct,
  });

  Map<String, dynamic> toMap() => {
        'r1': r1,
        'r2': r2,
        'k_actual': kActual,
        'k_target': kTarget,
        'error': error,
        'direct': direct,
      };
}

double _round6(double v) => (v * 1000000).round() / 1000000;

/// K 比例设计：给定 k = R1/R2，反推满足比例的电阻对。
///
/// 原工具用不对称档位 [k-0.01, k, k+0.01, k+0.02, k+0.03]，
/// [strictK]=true 时误差以目标 k 为分母（否则以当前档位为分母）。
/// [multiOffset]=false 时只使用单档 k（与 Python 参数一致）。
List<KRatioResult> findKRatioResistors(
  double k, {
  double precision = 0.001,
  double r2Min = rbExtendedMin,
  double r2Max = rbExtendedMax,
  double r1Min = 5.0,
  double r1Max = 1500.0,
  bool multiOffset = true,
  bool strictK = false,
  List<double>? r2Grid,
  List<double>? r1Grid,
}) {
  if (k <= 0 || !k.isFinite) {
    throw ArgumentError.value(k, 'k', 'must be a positive finite number');
  }
  // 严格对齐用户原始"分压比例计算工具.html"的 find_k_resistors：
  // R2 从原始 ARRAY24 展开表取值（不是 E24_BASE 自行展开，避免多出 11/13/16 等值）
  final fullE24 = List<double>.from(ARRAY24);
  // 系列收紧（2026-11-20）：r2Grid 给定时替换 R2 候选网格（如 E6 大宗料展开）；
  // r1Grid 给定时 R1 必须命中网格（实现"R1/R2 都只能用大宗料"）。
  final r2Source = (r2Grid != null && r2Grid.isNotEmpty) ? r2Grid : ARRAY24;
  final r2Candidates = r2Source.where((r) => r >= r2Min && r <= r2Max).toList();
  final r1GridSet = (r1Grid != null && r1Grid.isNotEmpty) ? r1Grid.toSet() : null;
  bool hitR1Grid(double v) => r1GridSet == null ||
      r1GridSet.any((g) => (v - g).abs() <= 1e-9 * (1.0 + g.abs()));
  final kTargets = multiOffset
      ? [
          _round6(k - 0.01),
          k,
          _round6(k + 0.01),
          _round6(k + 0.02),
          _round6(k + 0.03),
        ]
      : [k];

  final results = <KRatioResult>[];
  final seen = <String>{};
  for (final targetK in kTargets) {
    if (targetK <= 0) continue;
    for (final r2 in r2Candidates) {
      final r1 = (r2 * targetK * 1000).round() / 1000;
      if (r1 < r1Min || r1 > r1Max) continue;
      if (!hitR1Grid(r1)) continue;
      final actualK = r1 / r2;
      final denominator = strictK ? k : targetK;
      final error = (actualK - denominator).abs() / denominator;
      if (error > precision) continue;
      final key = '$r1,$r2,${_round6(targetK)}';
      if (!seen.add(key)) continue;
      results.add(KRatioResult(
        r1: r1,
        r2: r2,
        kActual: actualK,
        kTarget: targetK,
        error: error,
        direct: fullE24.contains(r1),
      ));
    }
  }
  results.sort((a, b) {
    final c = a.error.compareTo(b.error);
    return c != 0 ? c : a.r1.compareTo(b.r1);
  });
  return results;
}

List<KRatioResult> find_k_ratio_resistors(
  double k, {
  double precision = 0.001,
  double r2Min = rbExtendedMin,
  double r2Max = rbExtendedMax,
  double r1Min = 5.0,
  double r1Max = 1500.0,
  bool multiOffset = true,
  bool strictK = false,
  List<double>? r2Grid,
  List<double>? r1Grid,
}) =>
    findKRatioResistors(k,
        precision: precision,
        r2Min: r2Min,
        r2Max: r2Max,
        r1Min: r1Min,
        r1Max: r1Max,
        multiOffset: multiOffset,
        strictK: strictK,
        r2Grid: r2Grid,
        r1Grid: r1Grid);

// ---- 2. 电阻逆推降本（手动勾选系列，QUIRK-015） ----

/// 一颗电阻及其来源系列：(value, series)。
typedef ResistorEntry = (double, String);

/// reverse_resistor 的结果项。
class ReverseResult {
  /// 每颗电阻带 series 标签，对应 Python `[(value, series), ...]`。
  final List<ResistorEntry> resistors;
  final double value;
  final String method;
  final List<String> seriesTags;

  const ReverseResult({
    required this.resistors,
    required this.value,
    required this.method,
    required this.seriesTags,
  });

  Map<String, dynamic> toMap() => {
        'resistors': [
          for (final r in resistors) [r.$1, r.$2],
        ],
        'value': value,
        'method': method,
        'series_tags': List<String>.from(seriesTags),
      };
}

/// reverse_resistor 的返回值：命中的系列集合（无命中为 null）与结果列表。
class ReverseOutcome {
  final List<String>? series;
  final List<ReverseResult> results;

  const ReverseOutcome(this.series, this.results);

  Map<String, dynamic> toMap() => {
        'series': series,
        'results': results.map((r) => r.toMap()).toList(),
      };
}

/// 升序 double 列表逐元素比较（等价 Python tuple 比较，用于排序 tie-break）。
int _compareDoubleList(List<double> a, List<double> b) {
  final n = a.length < b.length ? a.length : b.length;
  for (int i = 0; i < n; i++) {
    final c = a[i].compareTo(b[i]);
    if (c != 0) return c;
  }
  return a.length.compareTo(b.length);
}

/// 电阻逆推降本（QUIRK-015 已实施）：手动勾选系列，**不自动升级**。
///
/// [series] 为逗号分隔的多选字符串（如 'E6,E12,E24'），只用勾选项。
/// E6 使用完整基值（含 1.5，规格 7.1）；并联比值上限 2000（QUIRK-009，
/// 区别于主程序 200）。同值两颗参与（保证 10‖10=5 之类方案不漏）。
ReverseOutcome reverseResistor(
  double target, {
  double precision = 0.01,
  String series = 'E6',
}) {
  if (target <= 0 || !target.isFinite) {
    throw ArgumentError.value(target, 'target', 'must be a positive finite number');
  }
  if (precision < 0 || !precision.isFinite) {
    throw ArgumentError.value(precision, 'precision', 'must be a non-negative finite number');
  }

  // 手动勾选系列解析（QUIRK-015：不自动升级）
  const seriesBases = <String, List<double>>{
    'E6': E6_BASE_FULL,
    'E12': E12_BASE,
    'E24': E24_BASE,
  };
  final requested = series
      .split(',')
      .map((s) => s.trim().toUpperCase())
      .where((s) => s.isNotEmpty)
      .toList();
  if (requested.isEmpty) {
    throw ArgumentError.value(series, 'series', 'enable at least one series (E6/E12/E24)');
  }
  final unknown = requested.where((s) => !seriesBases.containsKey(s)).toList();
  if (unknown.isNotEmpty) {
    throw ArgumentError.value(series, 'series', 'unknown series: ${unknown.join(',')}');
  }

  // 合并勾选系列生成候选池（每颗带来源标签）。
  // 用宽倍率（含 0.1，对齐原始 Resistor_calculator3.html 的 multipliers 含 0.1）
  // 以覆盖 0.1kΩ~1000kΩ 的降本场景（RV-02）；单颗上限仍 1000kΩ（QUIRK-010）。
  const wideMultipliers = [0.1, 1, 10, 100, 1000];
  final pool = <ResistorEntry>[];
  final seenValues = <double>{};
  for (final label in requested) {
    for (final base in seriesBases[label]!) {
      for (final m in wideMultipliers) {
        // Python round(base * m, 3)：half-even，与 _round3HalfEven 完全一致
        final value = _round3HalfEven(base * m);
        if (value < 0.1 || value > 1000.0) continue;
        if (seenValues.add(value)) {
          pool.add((value, label));
        }
      }
    }
  }

  final found = <ReverseResult>[];
  // 单颗
  for (final (value, seriesLabel) in pool) {
    final rounded = round3(value);
    if ((rounded - target).abs() / target <= precision) {
      found.add(ReverseResult(
        resistors: [(rounded, seriesLabel)],
        value: rounded,
        method: '单个电阻',
        seriesTags: [seriesLabel],
      ));
    }
  }
  // 两颗组合（同值允许；并联比值 2000）
  for (int i = 0; i < pool.length; i++) {
    for (int j = i; j < pool.length; j++) {
      final r1 = pool[i].$1;
      final s1 = pool[i].$2;
      final r2 = pool[j].$1;
      final s2 = pool[j].$2;
      final first = round3(r1);
      final second = round3(r2);
      final seriesValue = round3(first + second);
      if ((seriesValue - target).abs() / target <= precision) {
        found.add(ReverseResult(
          resistors: [(first, s1), (second, s2)],
          value: seriesValue,
          method: '串联',
          seriesTags: [s1, s2],
        ));
      }
      // QUIRK-009：逆推并联比值上限 2000（区别于主程序 200）
      final parallelValue = parallelResistance(first, second, maxRatio: 2000.0);
      if (parallelValue != null &&
          (round3(parallelValue) - target).abs() / target <= precision) {
        found.add(ReverseResult(
          resistors: [(first, s1), (second, s2)],
          value: round3(parallelValue),
          method: '并联',
          seriesTags: [s1, s2],
        ));
      }
    }
  }

  if (found.isEmpty) {
    return ReverseOutcome(null, const <ReverseResult>[]);
  }

  // 去重（按归一化阻值 + 方法）
  final seenKeys = <String>{};
  final uniqueFound = <ReverseResult>[];
  for (final item in found) {
    final sortedValues = item.resistors.map((r) => r.$1).toList()..sort();
    final key = '${sortedValues.join(',')}|${item.method}';
    if (seenKeys.add(key)) uniqueFound.add(item);
  }

  // 排序（规格 7.3）：系列通用等级(全E6>含E12>含E24) > 颗数 > 误差 > 拓扑 > 归一化阻值
  const seriesRank = <String, int>{'E6': 0, 'E12': 1, 'E24': 2};
  int maxSeriesRank(ReverseResult item) {
    var m = 0;
    for (final s in item.seriesTags) {
      final r = seriesRank[s]!;
      if (r > m) m = r;
    }
    return m;
  }

  const topoMap = <String, int>{'单个电阻': 0, '并联': 1, '串联': 2};
  int topoRank(ReverseResult item) => topoMap[item.method]!;
  uniqueFound.sort((a, b) {
    var c = maxSeriesRank(a).compareTo(maxSeriesRank(b));
    if (c != 0) return c;
    c = a.resistors.length.compareTo(b.resistors.length);
    if (c != 0) return c;
    c = (a.value - target).abs().compareTo((b.value - target).abs());
    if (c != 0) return c;
    c = topoRank(a).compareTo(topoRank(b));
    if (c != 0) return c;
    final av = a.resistors.map((r) => r.$1).toList()..sort();
    final bv = b.resistors.map((r) => r.$1).toList()..sort();
    return _compareDoubleList(av, bv);
  });

  return ReverseOutcome(requested, uniqueFound);
}

ReverseOutcome reverse_resistor(
  double target, {
  double precision = 0.01,
  String series = 'E6',
}) =>
    reverseResistor(target, precision: precision, series: series);

// ---- 3. 组合方式与高级求解 ----

/// 一种阻值实现方式（method: 单颗 / 串联 / 并联 / 三并）。
class ResistorWay {
  final String method;
  final List<double> parts;
  final int count;

  const ResistorWay(this.method, this.parts, this.count);

  Map<String, dynamic> toMap() => {
        'method': method,
        'parts': List<double>.from(parts),
        'count': count,
      };
}

/// 四舍五入到 3 位小数，与 JS `Math.round(x*1000)/1000` 及 Python `_round3`
/// （`round(x + 1e-12, 3)`）对齐。bug#7（2026-11-24）：此前用银行家舍入
/// （half-even），对 33‖47=19.3875 得 19.387，与 JS 的 19.388 分歧，导致
/// K 高级求解跨端结果集合不同。统一改为四舍五入。
double _round3HalfEven(double value) {
  return (value * 1000).round() / 1000.0;
}

/// 由元件库生成阻值组合表：阻值 → [(实现方式, 用料列表, 颗数), ...]。
///
/// 组合类型：单颗、两串、两并、三并（三并最多 3 颗）。
/// 禁止元件在生成阶段过滤；用料按 [availableValues] 顺序带优先级。
Map<double, List<ResistorWay>> buildResistorCombinations(
  List<double> availableValues, {
  List<double>? forbidden,
  bool allowSingle = true,
  bool allowSeries = true,
  bool allowParallel2 = true,
  bool allowParallel3 = true,
}) {
  final forbiddenSet = <double>{...(forbidden ?? const <double>[])};
  final seenValues = <double>{};
  final values = <double>[];
  for (final v in availableValues) {
    if (v > 0 && v.isFinite && !forbiddenSet.contains(v) && seenValues.add(v)) {
      values.add(v);
    }
  }
  final table = <double, List<ResistorWay>>{};

  void add(double resistanceKohm, String method, List<double> parts) {
    final rounded = _round3HalfEven(resistanceKohm);
    if (rounded <= 0) return;
    table.putIfAbsent(rounded, () => <ResistorWay>[]).add(
          ResistorWay(method, List<double>.from(parts), parts.length),
        );
  }

  if (allowSingle) {
    for (final v in values) {
      add(v, '单颗', [v]);
    }
  }
  if (allowSeries) {
    for (int i = 0; i < values.length; i++) {
      for (int j = i; j < values.length; j++) {
        add(values[i] + values[j], '串联', [values[i], values[j]]);
      }
    }
  }
  if (allowParallel2) {
    for (int i = 0; i < values.length; i++) {
      for (int j = i; j < values.length; j++) {
        final pv = parallelResistance(values[i], values[j]);
        if (pv != null) add(pv, '并联', [values[i], values[j]]);
      }
    }
  }
  if (allowParallel3) {
    for (int i = 0; i < values.length; i++) {
      for (int j = i; j < values.length; j++) {
        for (int k = j; k < values.length; k++) {
          final a = values[i];
          final b = values[j];
          final c = values[k];
          if (a != 0 && b != 0 && c != 0) {
            add(1.0 / (1.0 / a + 1.0 / b + 1.0 / c), '三并', [a, b, c]);
          }
        }
      }
    }
  }
  return table;
}

Map<double, List<ResistorWay>> build_resistor_combinations(
  List<double> availableValues, {
  List<double>? forbidden,
  bool allowSingle = true,
  bool allowSeries = true,
  bool allowParallel2 = true,
  bool allowParallel3 = true,
}) =>
    buildResistorCombinations(availableValues,
        forbidden: forbidden,
        allowSingle: allowSingle,
        allowSeries: allowSeries,
        allowParallel2: allowParallel2,
        allowParallel3: allowParallel3);

/// 高级求解结果：含 r1/r2 的实现方式、实际 k、误差、综合优先级。
class KAdvancedResult {
  final double r1;
  final ResistorWay r1Way;
  final double r2;
  final ResistorWay r2Way;
  final double kActual;
  final double error;
  final List<dynamic> priority; // [count, r1Priority, r2Priority, error]

  const KAdvancedResult({
    required this.r1,
    required this.r1Way,
    required this.r2,
    required this.r2Way,
    required this.kActual,
    required this.error,
    required this.priority,
  });

  Map<String, dynamic> toMap() => {
        'r1': r1,
        'r1_way': r1Way.toMap(),
        'r2': r2,
        'r2_way': r2Way.toMap(),
        'k_actual': kActual,
        'error': error,
        'priority': List<dynamic>.from(priority),
      };
}

/// 元素在优先级序列中的序号（分越小越优先）。
/// 未知元素返回 (系列序号, 999)。
List<int> _priorityOf(double value, List<double> userValues) {
  final u = userValues.indexOf(value);
  if (u >= 0) return [0, u];
  final e24 = ARRAY24.indexOf(value);
  if (e24 >= 0) return [1, e24];
  final e96 = ARRAY96.indexOf(value);
  return [2, e96 >= 0 ? e96 : 999];
}

int _comparePriorityLists(List<dynamic> a, List<dynamic> b) {
  final n = a.length < b.length ? a.length : b.length;
  for (int i = 0; i < n; i++) {
    final av = a[i];
    final bv = b[i];
    if (av is List && bv is List) {
      final c = _comparePriorityLists(av, bv);
      if (c != 0) return c;
    } else if (av is num && bv is num) {
      final c = av.compareTo(bv);
      if (c != 0) return c;
    } else {
      final c = av.toString().compareTo(bv.toString());
      if (c != 0) return c;
    }
  }
  return a.length.compareTo(b.length);
}

/// 在升序数组 [values] 中二分查找第一个 >= [target] 的下标（bisect_left）。
int _bisectLeft(List<double> values, double target) {
  int lo = 0;
  int hi = values.length;
  while (lo < hi) {
    final mid = lo + ((hi - lo) >> 1);
    if (values[mid] < target) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo;
}

/// 在升序数组 [values] 中二分查找第一个 > [target] 的下标（bisect_right）。
int _bisectRight(List<double> values, double target) {
  int lo = 0;
  int hi = values.length;
  while (lo < hi) {
    final mid = lo + ((hi - lo) >> 1);
    if (values[mid] <= target) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo;
}

/// K 比例高级求解。
///
/// k = R1/R2，R1、R2 各自可由 单颗/串联/并联/三并 实现。
/// 优先级（分越小越优先）：颗数少 > 用户数组位次 > E24 > E96 > 误差小。
/// [maxParts]: 1=只单颗；2=单颗+两串+两并；3=再加三并。
/// [maxResults]: 最多返回组数。
List<KAdvancedResult> solveKRatioAdvanced(
  double targetK, {
  double tolerance = 0.0,
  List<double>? userValues,
  List<double>? forbidden,
  bool useE24 = true,
  bool useE96 = false,
  bool useE6 = false,
  List<double>? r1Bounds,
  List<double>? r2Bounds,
  int maxParts = 2,
  bool r1AllowSeries = true,
  bool r1AllowParallel = true,
  bool r2AllowSeries = true,
  bool r2AllowParallel = true,
  int maxResults = 200,
}) {
  if (targetK <= 0 || !targetK.isFinite) {
    throw ArgumentError.value(targetK, 'targetK', 'must be a positive finite number');
  }
  if (tolerance < 0 || !tolerance.isFinite) {
    throw ArgumentError.value(tolerance, 'tolerance', 'must be a non-negative finite number');
  }
  if (maxParts != 1 && maxParts != 2 && maxParts != 3) {
    throw ArgumentError.value(maxParts, 'maxParts', 'must be 1/2/3');
  }
  final r1Min = r1Bounds == null ? 5.0 : r1Bounds[0];
  final r1Max = r1Bounds == null ? 1500.0 : r1Bounds[1];
  final r2Min = r2Bounds == null ? rbExtendedMin : r2Bounds[0];
  final r2Max = r2Bounds == null ? rbExtendedMax : r2Bounds[1];

  final forbiddenSet = <double>{...(forbidden ?? const <double>[])};
  final users = <double>[];
  for (final v in (userValues ?? const <double>[])) {
    if (v > 0 && v.isFinite && !forbiddenSet.contains(v)) users.add(v);
  }
  final pool = <double>[];
  final poolSeen = <double>{};
  void addPool(Iterable<double> values) {
    for (final v in values) {
      if (poolSeen.add(v)) pool.add(v);
    }
  }

  addPool(users);
  if (useE24) addPool(ARRAY24);
  if (useE96) addPool(ARRAY96);
  if (useE6) addPool(generateResArray(e6Base, maxK: 1000));
  // pool 去重后已按优先级排列，但 priority() 仍按 Python 口径基于 ARRAY24/ARRAY96 的
  // 首次出现位置计算，与 pool 顺序无关。

  final allowSeries = maxParts >= 2;
  final allowParallel2 = maxParts >= 2;

  // 【延迟三并 / 渐进求解】先构建"单颗 + 两串 + 两并"求解；有解直接返回，
  // 绝不展开三并。仅当该层级无解且 maxParts == 3 时才追加三并重算，避免 O(N^3) 组合爆炸。
  final results = <KAdvancedResult>[];

  void solveTables(bool withParallel3) {
    final r1Table = buildResistorCombinations(
      pool,
      forbidden: forbiddenSet.toList(),
      allowSingle: true,
      allowSeries: allowSeries && r1AllowSeries,
      allowParallel2: allowParallel2 && r1AllowParallel,
      allowParallel3: withParallel3 && r1AllowParallel,
    );
    final r2Table = buildResistorCombinations(
      pool,
      forbidden: forbiddenSet.toList(),
      allowSingle: true,
      allowSeries: allowSeries && r2AllowSeries,
      allowParallel2: allowParallel2 && r2AllowParallel,
      allowParallel3: withParallel3 && r2AllowParallel,
    );

    final r1Values = r1Table.keys.toList()..sort();
    for (final entry in r2Table.entries) {
      final r2Value = entry.key;
      final r2Ways = entry.value;
      if (r2Value < r2Min || r2Value > r2Max) continue;
      final targetR1 = targetK * r2Value;
      final lo = targetR1 * (1 - tolerance);
      final hi = targetR1 * (1 + tolerance);
      final start = _bisectLeft(r1Values, math.max(lo, r1Min));
      final end = _bisectRight(r1Values, math.min(hi, r1Max));
      for (int idx = start; idx < end; idx++) {
        final r1Value = r1Values[idx];
        final actualK = r1Value / r2Value;
        final error = ((actualK - targetK).abs()) / targetK;
        if (error > tolerance) continue;
        for (final r1Way in r1Table[r1Value]!) {
          for (final r2Way in r2Ways) {
            final count = r1Way.count + r2Way.count;
            final r1Prio = r1Way.parts
                .map((p) => _priorityOf(p, users))
                .reduce((a, b) => _comparePriorityLists(a, b) <= 0 ? a : b);
            final r2Prio = r2Way.parts
                .map((p) => _priorityOf(p, users))
                .reduce((a, b) => _comparePriorityLists(a, b) <= 0 ? a : b);
            results.add(KAdvancedResult(
              r1: r1Value,
              r1Way: r1Way,
              r2: r2Value,
              r2Way: r2Way,
              kActual: actualK,
              error: error,
              priority: [count, r1Prio, r2Prio, error],
            ));
          }
        }
      }
    }
  }

  // 第一层：不含三并（覆盖绝大多数场景，性能快）。
  solveTables(false);
  // 渐进：仅当无解且允许三并时，才展开三并重算（延迟三并）。
  if (results.isEmpty && maxParts >= 3) {
    solveTables(true);
  }

  // 稳定排序：优先级相同则维持插入顺序（与 Python sorted 一致）。
  final indexed = <(List<dynamic>, int, KAdvancedResult)>[];
  for (int i = 0; i < results.length; i++) {
    indexed.add((results[i].priority, i, results[i]));
  }
  indexed.sort((a, b) {
    final c = _comparePriorityLists(a.$1, b.$1);
    return c != 0 ? c : a.$2.compareTo(b.$2);
  });
  final sorted = indexed.map((e) => e.$3).toList();
  return maxResults >= sorted.length
      ? sorted
      : sorted.sublist(0, math.max(0, maxResults));
}

List<KAdvancedResult> solve_k_ratio_advanced(
  double targetK, {
  double tolerance = 0.0,
  List<double>? userValues,
  List<double>? forbidden,
  bool useE24 = true,
  bool useE96 = false,
  bool useE6 = false,
  List<double>? r1Bounds,
  List<double>? r2Bounds,
  int maxParts = 2,
  bool r1AllowSeries = true,
  bool r1AllowParallel = true,
  bool r2AllowSeries = true,
  bool r2AllowParallel = true,
  int maxResults = 200,
}) =>
    solveKRatioAdvanced(
      targetK,
      tolerance: tolerance,
      userValues: userValues,
      forbidden: forbidden,
      useE24: useE24,
      useE96: useE96,
      useE6: useE6,
      r1Bounds: r1Bounds,
      r2Bounds: r2Bounds,
      maxParts: maxParts,
      r1AllowSeries: r1AllowSeries,
      r1AllowParallel: r1AllowParallel,
      r2AllowSeries: r2AllowSeries,
      r2AllowParallel: r2AllowParallel,
      maxResults: maxResults,
    );
