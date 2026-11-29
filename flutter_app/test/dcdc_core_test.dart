import 'package:flutter_test/flutter_test.dart';
import 'package:dcdc_designer/logic/dcdc_core.dart';
import 'package:dcdc_designer/logic/disassemble_core.dart';
import 'package:dcdc_designer/logic/k_advanced.dart';
import 'package:dcdc_designer/logic/inventory.dart';

void main() {
  group('DCDC 分压', () {
    test('黄金例 3.3V/0.8V top1 = RT68/RB22', () {
      final r = calculateDcdcResistors(vout: 3.3, vfb: 0.8, tolerance: 3);
      expect(r.isNotEmpty, true);
      expect(r.first.rt, closeTo(68, 1e-6));
      expect(r.first.rb, closeTo(22, 1e-6));
      expect(r.first.errorPercent, closeTo(-0.826, 0.01));
    });

    test('customE6 合并而非替换', () {
      final base = calculateDcdcResistors(vout: 3.3, vfb: 0.8);
      final withCustom = calculateDcdcResistors(vout: 3.3, vfb: 0.8, customE6: [68]);
      expect(withCustom.length, greaterThan(1));
      expect(withCustom.length, greaterThanOrEqualTo(base.length));
    });

    test('容差=0 严格相等', () {
      final r = calculateDcdcResistors(vout: 3.3, vfb: 0.8, tolerance: 0);
      for (final x in r) {
        expect(x.errorMv.abs(), lessThan(1e-3));
      }
    });

    test('bug#6 回归：容差边界浮点噪声不吞精确解', () {
      // K=0.5（0.9V@0.6V）指定 RB=20：10k 单颗精确命中，tolerance=0 必须返回 1 行
      final r1 = calculateDcdcResistors(
          vout: 0.9, vfb: 0.6, tolerance: 0, customRb: [20]);
      expect(r1.length, 1, reason: 'K=0.5/RB=20 教科书解被浮点边界吞掉');
      expect(r1.first.rt, closeTo(10, 1e-9));
      expect(r1.first.method, '单颗');

      // K=2（1.8V@0.6V）指定 RB=10：10+10 串联 / 22||220 并联 精确命中
      final r2 = calculateDcdcResistors(
          vout: 1.8, vfb: 0.6, tolerance: 0, customRb: [10]);
      final ways = r2.map((x) => (x.method, x.resistors.toSet())).toSet();
      expect(r2.length, 2, reason: 'K=2/RB=10 精确解丢失: $r2');
      expect(ways.length, 2, reason: '两个精确解应分别是串联与并联: $ways');

      // ep 恰好 = tolerance 边界（1.2V@0.808V RB=4.7 → 4.7||4.7 = +1.0%）
      final r3 = calculateDcdcResistors(
          vout: 1.2, vfb: 0.808, tolerance: 1, customRb: [4.7]);
      expect(
        r3.any((x) => x.method == '并联' &&
            x.resistors.length == 2 &&
            x.resistors.first == 4.7 && x.resistors.last == 4.7),
        true,
        reason: '容差边界解 4.7||4.7 丢失',
      );
    });

    test('颗数第一 + 过压优于欠压的排序', () {
      final r = calculateDcdcResistors(vout: 3.3, vfb: 0.8);
      final counts = r.map((x) => x.resistorCount).toList();
      for (int i = 1; i < counts.length; i++) {
        expect(counts[i], greaterThanOrEqualTo(counts[i - 1]));
      } // 颗数非降
    });
  });

  group('库存库 6 验证方案', () {
    test('R50W_E24_plus 命中全部 6 组', () {
      final results = calculateDcdcResistors(vout: 3.3, vfb: 0.6, tolerance: 1,
          rbMode: rbModeInventory, inventory: INVENTORIES['R50W_E24_plus']);
      final hits = results.map((x) => [x.rt, x.rb]).toList();
      for (final c in VERIFY_CASES_3V3_0V6) {
        final found = hits.any((h) => (h[0] - c.rt).abs() < 0.1 && h[1] == c.rb);
        expect(found, true, reason: '未命中 ${c.name}');
      }
    });
    test('库存模式结果多于固定5值', () {
      final fixed = calculateDcdcResistors(vout: 3.3, vfb: 0.6, tolerance: 1);
      final invRes = calculateDcdcResistors(vout: 3.3, vfb: 0.6, tolerance: 1,
          rbMode: rbModeInventory, inventory: INVENTORIES['R50W_E24_plus']);
      expect(invRes.length, greaterThan(fixed.length * 5));
    });
  });

  group('元器件拆解', () {
    test('33kΩ E6 1% → 单颗 33 排第一', () {
      final r = disassembleResistor(33, 0.01, e6: true);
      expect(r.isNotEmpty, true);
      expect(r.first.resistors, [33.0]);
      expect(r.first.method, '单个电阻');
    });
    test('误差升序', () {
      final r = disassembleResistor(12.5, 0.05, e6: true, e12: true, e24: true);
      final errs = r.map((x) => x.error).toList();
      for (int i = 1; i < errs.length; i++) {
        expect(errs[i], greaterThanOrEqualTo(errs[i - 1]));
      }
    });
  });

  group('K 比例', () {
    test('高级求解 k=4.5 命中 6 组', () {
      final r = solveKRatioAdvanced(4.5, tolerance: 0.01, maxParts: 2,
          maxResults: 2000);
      final got = r.map((x) => [x.r1, x.r2]).toList();
      for (final t in [
        [45.055, 10.0], [54.0, 12.0], [90.0, 20.0],
        [109.0, 24.0], [122.0, 27.0], [136.0, 30.0]
      ]) {
        expect(got.any((g) => (g[0] - t[0]).abs() < 0.1 && g[1] == t[1]), true,
            reason: '未命中 $t');
      }
    });
    test('maxParts=1 只允许单颗', () {
      final r = solveKRatioAdvanced(4.5, tolerance: 0.01, maxParts: 1,
          maxResults: 500);
      for (final x in r) {
        expect(x.r1Way.count, 1);
        expect(x.r2Way.count, 1);
      }
    });
    test('R1 禁并联', () {
      final r = solveKRatioAdvanced(4.5, tolerance: 0.01, maxParts: 2,
          r1AllowParallel: false, maxResults: 500);
      expect(r.isNotEmpty, true);
      expect(r.every((x) => x.r1Way.method != '并联'), true);
    });
    test('禁止元件过滤', () {
      final r = solveKRatioAdvanced(4.5, tolerance: 0.02, maxParts: 2,
          forbidden: [10, 20], maxResults: 500);
      for (final x in r) {
        expect([...x.r1Way.parts, ...x.r2Way.parts].contains(10.0), false);
        expect([...x.r1Way.parts, ...x.r2Way.parts].contains(20.0), false);
      }
    });
  });

  group('逆推降本', () {
    test('QUIRK-015 手动勾选系列：仅 E6 时 series 只含 E6，不自动升级', () {
      final r = reverseResistor(12.3, precision: 0.005, series: 'E6');
      expect(r.series, ['E6']);  // 仅勾选 E6，绝不升级
      expect(r.results.isNotEmpty, true);
      // 每颗电阻的 series 标签都应是 E6
      for (final item in r.results) {
        for (final entry in item.resistors) {
          expect(entry.$2, 'E6');
        }
      }
    });
    test('E6 含 1.5：15kΩ 单颗命中', () {
      final r = reverseResistor(15, precision: 0.01, series: 'E6');
      expect(r.series, ['E6']);
      expect(r.results.first.resistors.first.$1, 15.0);
      expect(r.results.first.method, '单个电阻');
    });
    test('空系列抛错', () {
      expect(() => reverseResistor(10, precision: 0.01, series: ''),
          throwsA(isA<ArgumentError>()));
    });
  });
}
