/// 全量自动化深度点击巡检测试 (Full Click Walkthrough Test)
/// 模拟真实硬件工程师，地毯式遍历点击每一个功能页、每一个预设胶囊、
/// 复古调谐波段滑块全部档位、全场景Tab、容差阶梯、表格联动行、复制与导出按钮。
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dcdc_designer/main.dart' as app;
import 'package:dcdc_designer/theme.dart';
import 'package:dcdc_designer/widgets/vintage_radio_tuner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const app.DcdcApp());
    await tester.pumpAndSettle();
  }

  group('全量深度点击巡检 (Full Click Walkthrough)', () {
    testWidgets('1. DCDC 分压页面：全胶囊遍历点击 / 调谐滑块8档切换 / 表格联动 / 防呆', (tester) async {
      await pumpApp(tester);

      // ── 1. 遍历点击所有 Vout 预设胶囊 ──
      final voutList = [
        '3.3V (常用)',
        '5.0V (USB)',
        '1.8V (低功耗)',
        '1.2V (内核)',
        '1.0V',
        '0.9V',
      ];
      for (final vout in voutList) {
        final chip = find.text(vout);
        expect(chip, findsOneWidget);
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(find.textContaining('计算结果'), findsOneWidget);
      }

      // ── 2. 遍历点击所有 VFB 芯片基准胶囊 ──
      final vfbList = [
        '0.6V (主流MPS/TI)',
        '0.8V (经典通用)',
        '0.808V (MP1584)',
        '1.23V (LM2596)',
      ];
      // 切回 5.0V Vout 以支持 1.23V VFB
      await tester.tap(find.text('5.0V (USB)'));
      await tester.pumpAndSettle();

      for (final vfb in vfbList) {
        final chip = find.text(vfb);
        expect(chip, findsOneWidget);
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(find.textContaining('计算结果'), findsOneWidget);
      }

      // ── 3. 遍历复古收音机调谐波段滑块的所有 8 个预设档位 ──
      expect(find.byType(VintageRadioTuner), findsOneWidget);
      final tunerGears = [
        '全部推荐',
        '4.7k',
        '10k',
        '20k',
        '22k',
        '47k',
        '49.9k',
        '100k',
      ];
      for (final gear in tunerGears) {
        final gearFinder = find.descendant(
          of: find.byType(VintageRadioTuner),
          matching: find.text(gear),
        );
        expect(gearFinder, findsWidgets);
        await tester.tap(gearFinder.first);
        await tester.pumpAndSettle();
        expect(find.textContaining('TUNED:'), findsOneWidget);
      }

      // 切到经典的 10k 档位验证配方卡
      await tester.tap(find.descendant(of: find.byType(VintageRadioTuner), matching: find.text('10k')).first);
      await tester.pumpAndSettle();
      expect(find.textContaining('贴装指导'), findsOneWidget);

      // ── 4. 小 Vout 场景测试 (0.9V @ 0.6V, K < 1) ──
      await tester.tap(find.text('0.9V'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('0.6V (主流MPS/TI)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('K<1 低压优选'), findsWidgets);
      expect(find.textContaining('目标比例 K = 0.5'), findsOneWidget);

      // ── 5. 容差快捷胶囊点击 ──
      for (final tol in ['0.5%', '1%', '3%']) {
        final tolFinder = find.text(tol).first;
        await tester.ensureVisible(tolFinder);
        await tester.tap(tolFinder);
        await tester.pumpAndSettle();
        expect(find.textContaining('计算结果'), findsOneWidget);
      }

      // ── 6. 表格行点击联动测试 ──
      final cells = find.descendant(of: find.byType(Table), matching: find.byType(InkWell));
      if (cells.evaluate().isNotEmpty) {
        await tester.tap(cells.first);
        await tester.pumpAndSettle();
        expect(find.textContaining('当前选中方案 #1'), findsOneWidget);
      }

      // ── 7. 复制与导出按钮点击 ──
      final copyBtn = find.widgetWithText(ElevatedButton, '复制方案配方');
      expect(copyBtn, findsOneWidget);
      await tester.tap(copyBtn);
      await tester.pumpAndSettle();

      final exportBtn = find.widgetWithText(OutlinedButton, '导出全部结果');
      expect(exportBtn, findsOneWidget);
      await tester.tap(exportBtn);
      await tester.pumpAndSettle();

      // ── 8. 防呆错误测试：输入 Vout <= VFB ──
      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), '0.6'); // Vout = 0.6
      await tester.enterText(textFields.at(1), '0.8'); // VFB = 0.8
      final calcBtn = find.widgetWithText(ElevatedButton, '开始计算');
      await tester.ensureVisible(calcBtn);
      await tester.tap(calcBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('必须大于'), findsWidgets);
    });

    testWidgets('2. K 比例设计页面：三大场景Tab切换 / 全预设胶囊遍历 / 高级模式 / 复制', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('K 比例设计').first);
      await tester.pumpAndSettle();

      expect(find.textContaining('K 结果'), findsOneWidget);

      // ── 场景 1：DCDC 反馈分压 ──
      await tester.tap(find.text('DCDC 反馈'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Vout = VFB × (1 + k)'), findsOneWidget);

      final dcdcPresets = [
        '3.3V@0.6V',
        '3.3V@0.8V',
        '5.0V@0.8V',
        '1.8V@0.6V',
        '1.2V@0.6V',
        '0.9V@0.6V',
        '5.0V@0.5V',
      ];
      for (final p in dcdcPresets) {
        final chip = find.text(p);
        expect(chip, findsOneWidget);
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(find.textContaining('K 结果'), findsOneWidget);
        expect(find.textContaining('贴装指导'), findsOneWidget);
      }

      // ── 场景 2：ADC 采集分压 ──
      await tester.tap(find.text('ADC 采样'));
      await tester.pumpAndSettle();
      expect(find.textContaining('V_ADC = VIN / (1 + k)'), findsOneWidget);

      final adcPresets = [
        '12V 采入 3.3V',
        '24V 采入 3.3V',
        '5V 采入 3.3V',
        '48V 采入 3.3V',
        '100V 采入 3.3V',
        '12V 采入 2.5V',
        '12V 采入 2.048V',
        '4.2V锂电采入1.8V',
        '3.7V单锂 采 1.8V',
        '12V 采入 1.8V',
        '36V 采入 3.3V',
        '15V 采入 3.0V',
      ];
      for (final p in adcPresets) {
        final chip = find.text(p);
        expect(chip, findsOneWidget);
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(find.textContaining('K 结果'), findsOneWidget);
        expect(find.textContaining('贴装指导'), findsOneWidget);
      }

      // ── 场景 3：芯片 EN 启振 / UVLO ──
      await tester.tap(find.text('芯片 EN / UVLO'));
      await tester.pumpAndSettle();
      expect(find.textContaining('VIN(start) = VEN(th) × (1 + k)'), findsOneWidget);

      final enPresets = [
        '12V启 (EN=1.2V)',
        '9V启 (EN=1.2V)',
        '4.5V启 (EN=1.2V)',
        '18V启 (EN=1.2V)',
        '10.5V启 (1.25V)',
        '6V启 (EN=0.8V)',
        '24V启 (EN=1.2V)',
      ];
      for (final p in enPresets) {
        final chip = find.text(p);
        expect(chip, findsOneWidget);
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(find.textContaining('K 结果'), findsOneWidget);
        expect(find.textContaining('贴装指导'), findsOneWidget);
      }

      // ── 通用比值胶囊遍历（分数/整数/2的幂，Key 精准定位防短文本撞车） ──
      for (final ratio in ['1/8', '1/3', '1/4', '1/2', '2', '3', '4', '5', '8', '16']) {
        final chip = find.byKey(ValueKey('k-ratio-$ratio'));
        expect(chip, findsOneWidget, reason: '通用比值胶囊 $ratio 缺失');
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(find.textContaining('K 结果'), findsOneWidget);
      }

      // ── 系列收紧胶囊遍历（默认 → 全E24 → 全E12 → 仅E6大宗） ──
      for (final mode in ['k-series-default', 'k-series-e24', 'k-series-e12', 'k-series-e6']) {
        final chip = find.byKey(ValueKey(mode));
        expect(chip, findsOneWidget, reason: '系列收紧胶囊 $mode 缺失');
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(find.textContaining('K 结果'), findsOneWidget);
      }
      await tester.tap(find.byKey(ValueKey('k-series-default')));
      await tester.pumpAndSettle();

      // ── 容差快捷胶囊遍历 ──
      for (final tol in ['0.5%', '1%', '2%', '5%']) {
        final tolFinder = find.text(tol).first;
        await tester.tap(tolFinder);
        await tester.pumpAndSettle();
        expect(find.textContaining('K 结果'), findsOneWidget);
      }

      // ── 高级模式开关与配方约束 ──
      final advSwitch = find.byType(Switch).first;
      await tester.ensureVisible(advSwitch);
      await tester.tap(advSwitch); // 开启
      await tester.pumpAndSettle();
      expect(find.textContaining('高级配方约束'), findsOneWidget);

      // 勾选/反勾选 E24
      final e24Chip = find.text('E24 系列');
      await tester.ensureVisible(e24Chip);
      await tester.tap(e24Chip);
      await tester.pumpAndSettle();
      await tester.tap(e24Chip);
      await tester.pumpAndSettle();

      // 勾选/反勾选 R1 串联
      final r1sChip = find.text('R1 串联');
      await tester.ensureVisible(r1sChip);
      await tester.tap(r1sChip);
      await tester.pumpAndSettle();
      await tester.tap(r1sChip);
      await tester.pumpAndSettle();

      // 关闭高级模式
      await tester.ensureVisible(advSwitch);
      await tester.tap(advSwitch);
      await tester.pumpAndSettle();
      expect(find.textContaining('K 结果'), findsOneWidget);

      // ── 复制当前方案配方 ──
      final copyBtn = find.widgetWithText(ElevatedButton, '复制方案配方');
      expect(copyBtn, findsOneWidget);
      await tester.tap(copyBtn);
      await tester.pumpAndSettle();

      // ── 复制全部按钮 ──
      final exportAllBtn = find.widgetWithText(TextButton, '复制全部');
      expect(exportAllBtn, findsOneWidget);
      await tester.tap(exportAllBtn);
      await tester.pumpAndSettle();
    });

    testWidgets('3. 元器件拆解页面：全阻值胶囊 / 排序模式切换 / 复制与导出', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('元器件拆解').first);
      await tester.pumpAndSettle();

      expect(find.textContaining('拆解结果'), findsOneWidget);
      expect(find.textContaining('等效连接'), findsOneWidget);

      // ── 遍历点击拆解常用预设胶囊 ──
      // DCDC 衍生 RT 测试序列 v2 分层精选（小K→大K 全区间）
      final disassemblePresets = ['2.2k', '11k', '12.5k', '31.25k', '68.75k',
                                  '146.875k', '312.5k', '733.333k'];
      for (final p in disassemblePresets) {
        final chip = find.text(p);
        expect(chip, findsOneWidget);
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(find.textContaining('拆解结果'), findsOneWidget);
      }

      // ── 切换排序模式：成本优先 / 误差优先 ──
      for (final sort in ['成本优先', '误差优先']) {
        final sortChip = find.textContaining(sort);
        expect(sortChip, findsWidgets);
        await tester.ensureVisible(sortChip.first);
        await tester.tap(sortChip.first);
        await tester.pumpAndSettle();
        expect(find.byType(ResultTable), findsOneWidget);
      }

      // ── 表格行点击联动 ──
      final cells = find.descendant(of: find.byType(Table), matching: find.byType(InkWell));
      if (cells.evaluate().isNotEmpty) {
        await tester.tap(cells.at(0));
        await tester.pumpAndSettle();
      }

      // ── 复制与导出 ──
      final copyBtn = find.widgetWithText(ElevatedButton, '复制拆解配方');
      expect(copyBtn, findsOneWidget);
      await tester.tap(copyBtn);
      await tester.pumpAndSettle();

      final exportBtn = find.widgetWithText(OutlinedButton, '导出全部结果');
      expect(exportBtn, findsOneWidget);
      await tester.tap(exportBtn);
      await tester.pumpAndSettle();
    });

    testWidgets('4. 使用说明页面导航与渲染', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('使用说明').first);
      await tester.pumpAndSettle();

      expect(find.text('让天下没有难做的设计'), findsWidgets);
      expect(find.textContaining('DCDC 分压计算'), findsWidgets);
      expect(find.textContaining('元器件拆解'), findsWidgets);
      expect(find.textContaining('K 比例'), findsWidgets);
    });
  });
}
