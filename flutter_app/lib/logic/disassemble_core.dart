/// 元器件拆解：把目标阻值拆成 单颗 / 串联 / 并联 组合
/// 移植自 core/dcdc_core.py: disassemble_resistor
///
/// 刻意设计：结果按误差升序（不套用主程序的颗数/符号排序）；
/// 全未勾选系列时回落完整 E6（含 1.5）。
library;

import 'dcdc_core.dart'
    show
        e6BaseFull,
        e12Base,
        e24Base,
        e96Base,
        generateResArray,
        parallelResistance,
        round3,
        rtMax,
        seriesResistance;

/// 拆解结果：resistors 用到的电阻值 (kΩ)、total 等效值、method 方式、error 相对误差。
class DisassembleResult {
  final List<double> resistors;
  final double total;
  final String method;
  final double error;

  DisassembleResult(this.resistors, this.total, this.method, this.error);

  Map<String, dynamic> toMap() => {
        'resistors': List<double>.from(resistors),
        'total': total,
        'method': method,
        'error': error,
      };
}

/// 元器件拆解主入口。
///
/// [target] 目标阻值 (kΩ)，必须 > 0；[precision] 相对精度（0.01 = ±1%）。
/// e6/e12/e24/e96 是否启用对应系列；全 false 时回落完整 E6。
/// custom 自定义阻值列表，仅接受正有限值。
List<DisassembleResult> disassembleResistor(
  double target,
  double precision, {
  bool e6 = false,
  bool e12 = false,
  bool e24 = false,
  bool e96 = false,
  List<double>? custom,
}) {
  if (target <= 0 || !target.isFinite) {
    throw ArgumentError.value(target, 'target', 'must be a positive finite number');
  }
  if (precision < 0 || !precision.isFinite) {
    throw ArgumentError.value(precision, 'precision', 'must be a non-negative finite number');
  }

  final pool = <double>{};
  if (e6) pool.addAll(generateResArray(e6BaseFull));
  if (e12) pool.addAll(generateResArray(e12Base));
  if (e24) pool.addAll(generateResArray(e24Base));
  if (e96) pool.addAll(generateResArray(e96Base));
  if (custom != null && custom.isNotEmpty) {
    for (final r in custom) {
      if (r > 0 && r.isFinite) pool.add(r);
    }
  }
  if (pool.isEmpty) pool.addAll(generateResArray(e6BaseFull));

  final unique = pool.toList()..sort();
  final results = <DisassembleResult>[];
  final seen = <String>{};

  // 1. 单颗
  for (final r in unique) {
    final rounded = round3(r);
    if (rounded > 0) {
      final error = (rounded - target).abs() / target;
      if (error <= precision && seen.add('${rounded}|单个电阻')) {
        results.add(DisassembleResult([rounded], rounded, '单个电阻', error));
      }
    }
  }

  // 2. 串联（同值两颗参与，combinations_with_replacement）
  for (int i = 0; i < unique.length; i++) {
    for (int j = i; j < unique.length; j++) {
      final first = round3(unique[i]);
      final second = round3(unique[j]);
      final seriesValue = round3(seriesResistance(first, second));
      final error = (seriesValue - target).abs() / target;
      if (error <= precision) {
        final lo = first < second ? first : second;
        final hi = first > second ? first : second;
        if (seen.add('$lo,$hi|串联')) {
          results.add(
              DisassembleResult([first, second], seriesValue, '串联', error));
        }
      }
    }
  }

  // 3. 并联（仅用 <=1000 的子集，避免大阻值并联失去意义）
  final small = unique.where((r) => r <= rtMax).toList();
  for (int i = 0; i < small.length; i++) {
    for (int j = i; j < small.length; j++) {
      final r1 = small[i];
      final r2 = small[j];
      if (r1 == 0 || r2 == 0) continue;
      final pv = parallelResistance(r1, r2);
      if (pv == null) continue;
      final rounded = round3(pv);
      final error = (rounded - target).abs() / target;
      if (error <= precision) {
        final lo = r1 < r2 ? r1 : r2;
        final hi = r1 > r2 ? r1 : r2;
        if (seen.add('$lo,$hi|并联')) {
          results.add(DisassembleResult([r1, r2], rounded, '并联', error));
        }
      }
    }
  }

  // 排序（规格 5.3 / QUIRK-012 + 同分决胜）：主序按误差升序；
  // 同分时按 (误差, 颗数, 拓扑[单颗<并联<串联], 归一化阻值) 决胜，
  // 保证跨端顺序一致，且同分时并联优先于串联（FLT-03）。
  // Dart 的 List.sort 不稳定；Python sorted 稳定，完全同键时按插入序作末级 tie-break。
  const topoRank = <String, int>{'单个电阻': 0, '并联': 1, '串联': 2};
  List<double> sortedResistors(DisassembleResult r) =>
      (List<double>.from(r.resistors)..sort());

  final indexed = <(double, int, int, List<double>, int, DisassembleResult)>[];
  for (int i = 0; i < results.length; i++) {
    final r = results[i];
    indexed.add((r.error, r.resistors.length, topoRank[r.method]!,
        sortedResistors(r), i, r));
  }
  indexed.sort((a, b) {
    var c = a.$1.compareTo(b.$1);
    if (c != 0) return c;
    c = a.$2.compareTo(b.$2);
    if (c != 0) return c;
    c = a.$3.compareTo(b.$3);
    if (c != 0) return c;
    c = _compareDoubleList(a.$4, b.$4);
    if (c != 0) return c;
    return a.$5.compareTo(b.$5);
  });
  return indexed.map((e) => e.$6).toList();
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

/// Python snake_case 别名。
List<DisassembleResult> disassemble_resistor(
  double target,
  double precision, {
  bool e6 = false,
  bool e12 = false,
  bool e24 = false,
  bool e96 = false,
  List<double>? custom,
}) =>
    disassembleResistor(target, precision,
        e6: e6, e12: e12, e24: e24, e96: e96, custom: custom);
