/// DCDC 分压电阻计算核心算法
/// 移植自 dcdc-miniprogram/utils/calc.js（含其 5 处修复）
import 'dart:math' as math;
import 'series.dart';

class Rtcandidate {
  final double rt;             // 合成后的 RT 等效阻值 (kΩ)
  final String method;         // 单颗 / 串联 / 并联
  final List<double> resistors; // 实际用到的电阻 (kΩ)
  Rtcandidate(this.rt, this.method, this.resistors);
}

class DcdcResult {
  final double rt;             // 上分压电阻 (kΩ)
  final double rb;             // 下分压电阻 (kΩ)
  final double actualVout;     // 实际输出电压 (V)
  final double errorMv;        // 误差 (mV)
  final double errorPercent;   // 误差百分比
  final String method;         // 单颗 / 串联 / 并联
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
}

/// 生成指定 base 系列的完整电阻数组 (kΩ, 范围 1~maxK)
List<double> generateResArray(List<double> baseValues, {double maxK = 1000}) {
  final out = <double>{};
  for (final v in baseValues) {
    for (final m in multipliers) {
      final r = v * m;
      if (r >= 1 && r <= maxK) {
        out.add((r * 100).round() / 100);   // 保留 2 位小数去重
      }
    }
  }
  return out.toList()..sort();
}

List<double> generateE6Resistors() => generateResArray(e6Base);

/// 串联：r1 + r2
double seriesResistance(double r1, double r2) => r1 + r2;

/// 并联：r1*r2/(r1+r2)，比率超限丢弃（修复：原版无防护，会产生极大值）
double? parallelResistance(double r1, double r2, {double maxRatio = 200}) {
  if (r1 <= 0 || r2 <= 0) return null;
  final ratio = math.max(r1, r2) / math.min(r1, r2);
  if (ratio > maxRatio) return null;
  return (r1 * r2) / (r1 + r2);
}

/// 生成 RT 候选（含单颗/串联/并联）
/// 修复 #1（小程序 calc.js L40-43）：E6 始终参与 + customE6 合并，原 V4_mobile 是二选一
List<Rtcandidate> generateRTCandidates({List<double>? customE6}) {
  final list = <double>[...generateE6Resistors(), ...?customE6];
  final candidates = <Rtcandidate>[];

  // 单颗
  for (final r in list) {
    if (r >= 1 && r <= 1000) {
      candidates.add(Rtcandidate(r, '单颗', [r]));
    }
  }
  // 两颗组合
  for (int i = 0; i < list.length; i++) {
    for (int j = i; j < list.length; j++) {
      final r1 = list[i];
      final r2 = list[j];
      // 修复 #2（L53）：防御 r1/r2 必须为正，杜绝 0/负泄漏
      if (r1 > 0 && r2 > 0) {
        final sv = seriesResistance(r1, r2);
        if (sv >= 1 && sv <= 1000) {
          candidates.add(Rtcandidate(sv, '串联', [r1, r2]));
        }
        final pv = parallelResistance(r1, r2);
        if (pv != null && pv >= 1 && pv <= 1000) {
          candidates.add(Rtcandidate(pv, '并联', [r1, r2]));
        }
      }
    }
  }
  // 去重
  final seen = <String>{};
  return candidates.where((c) {
    final sorted = [...c.resistors]..sort();
    final key = '${c.rt.toStringAsFixed(3)}-${c.method}-${sorted.join(',')}';
    if (seen.contains(key)) return false;
    seen.add(key);
    return true;
  }).toList();
}

/// DCDC 分压计算主入口
/// vout = vfb × (1 + rt/rb)  →  rt/rb = vout/vfb - 1
/// 修复 #3（L82-83）：容差 > 0 时允许轻微欠压至 -1%（欠压优于过压的设计取舍）
List<DcdcResult> calculateDCDCResistors({
  required double vout,
  required double vfb,
  double tolerance = 3,
  List<double>? customE6,
}) {
  final candidates = generateRTCandidates(customE6: customE6);
  final results = <DcdcResult>[];

  for (final rb in rbValues) {
    for (final c in candidates) {
      final actualVout = vfb * (1 + c.rt / rb);
      final error = actualVout - vout;
      final errorMv = error * 1000;
      final errorPercent = (error / vout) * 100;
      final lowerBound = (tolerance == 0) ? 0.0 : -1.0;   // 修复 #3
      if (errorPercent >= lowerBound && errorPercent <= tolerance) {
        final types = c.resistors.toSet().length;
        final commonScore = c.resistors.where(commonResistors.contains).length;
        results.add(DcdcResult(
          rt: c.rt,
          rb: rb,
          actualVout: actualVout,
          errorMv: errorMv,
          errorPercent: errorPercent,
          method: c.method,
          resistors: c.resistors,
          resistorTypes: types,
          commonScore: commonScore,
          resistorCount: c.resistors.length,
        ));
      }
    }
  }
  // 排序：电阻数 → 误差符号（正 0 负）→ 误差绝对值 → 类型数 → 常用度
  results.sort((a, b) {
    if (a.resistorCount != b.resistorCount) return a.resistorCount - b.resistorCount;
    int typeOf(double e) => e.abs() < 0.001 ? 0 : (e > 0 ? 1 : 2);
    final ta = typeOf(a.errorMv);
    final tb = typeOf(b.errorMv);
    if (ta != tb) return ta - tb;
    if (a.errorPercent.abs() != b.errorPercent.abs()) {
      return a.errorPercent.abs().compareTo(b.errorPercent.abs());
    }
    if (a.resistorTypes != b.resistorTypes) return a.resistorTypes - b.resistorTypes;
    return b.commonScore.compareTo(a.commonScore);
  });
  return results;
}

/// 格式化电阻值（≥1000 显示 MΩ，否则 kΩ）
String formatResistance(double r) {
  if (r >= 1000) {
    return '${(r / 1000).toStringAsFixed(2)} MΩ';
  }
  return '${r.toStringAsFixed(r < 10 ? 2 : 1)} kΩ';
}