/// 手机端交互闭环：预设点选 → 自动计算 → 结果文本与 Python 真源一致。
/// Flutter 端固定 preferParallel=true（并联优先，见 DESIGN_DECISIONS），
/// 期望值来自 core/dcdc_core.py 同参数实跑：
///   DCDC 3.3/0.8  → RT 68     RB 22  Vout 3.2727 err -0.826%（单颗）
///   DCDC 5.0/0.8  → RT 24.81  RB 4.7 Vout 5.0233 err +0.466%（33‖100）
///   DCDC 1.0/0.8  → RT 5.638  RB 22  Vout 1.0050 err +0.503%（6.8‖33）
///   DCDC 3.3/1.23 → RT 8.246  RB 4.7 Vout 3.3879 err +2.663%（10‖47）
///   K    4.5/1%   → R1 19.31 R2 4.3 k 4.49 err 0
///   拆解 68.75/1% E6 → 100 ∥ 220 = 68.75 err 0
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dcdc_designer/main.dart' as app;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpPhone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const app.DcdcApp());
    await tester.pumpAndSettle();
  }

  testWidgets('手机分压页：点预设自动计算，RT/RB/Vout/误差与 Python 真源一致', (tester) async {
    await pumpPhone(tester);
    // 默认 3.3/0.8
    expect(find.textContaining('RT 贴 68 kΩ'), findsOneWidget);
    expect(find.textContaining('实际输出 3.2727 V'), findsOneWidget);
    expect(find.textContaining('误差 -0.826%'), findsOneWidget);

    // 5.0V 预设（RT 由 33‖100 并联实现，_fmt 显示 24.81）
    await tester.tap(find.text('5.0V'));
    await tester.pumpAndSettle();
    expect(find.textContaining('RT 贴 24.81 kΩ（33 ‖ 100 并联）'), findsOneWidget);
    expect(find.textContaining('RB 贴 4.7 kΩ'), findsOneWidget);
    expect(find.textContaining('实际输出 5.0233 V'), findsOneWidget);
    expect(find.textContaining('误差 +0.466%'), findsOneWidget);

    // 1.0V 预设（并联优先：6.8‖33 优于 2.2+3.3 串联）
    await tester.tap(find.text('1.0V'));
    await tester.pumpAndSettle();
    expect(find.textContaining('RT 贴 5.638 kΩ（6.8 ‖ 33 并联）'), findsOneWidget);
    expect(find.textContaining('RB 贴 22 kΩ'), findsOneWidget);
    expect(find.textContaining('实际输出 1.0050 V'), findsOneWidget);
    expect(find.textContaining('误差 +0.503%'), findsOneWidget);

    // VFB 1.23V 预设（Vout 回到 3.3）
    await tester.tap(find.text('3.3V'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.23V'));
    await tester.pumpAndSettle();
    expect(find.textContaining('RT 贴 8.246 kΩ（10 ‖ 47 并联）'), findsOneWidget);
    expect(find.textContaining('RB 贴 4.7 kΩ'), findsOneWidget);
    expect(find.textContaining('实际输出 3.3879 V'), findsOneWidget);
    expect(find.textContaining('误差 +2.663%'), findsOneWidget);
  });

  testWidgets('手机分压页：手动输入非法值防呆，清空后恢复', (tester) async {
    await pumpPhone(tester);
    // 清空 Vout → 结果应消失或提示，不崩溃
    await tester.enterText(find.byType(TextField).first, '');
    await tester.tap(find.text('开始计算'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // 恢复
    await tester.enterText(find.byType(TextField).first, '12');
    await tester.tap(find.text('开始计算'));
    await tester.pumpAndSettle();
    expect(find.textContaining('RT 贴'), findsOneWidget);
  });

  testWidgets('手机拆解页：点预设自动拆解，首选配方与 Python 真源一致', (tester) async {
    await pumpPhone(tester);
    await tester.tap(find.text('拆解'));
    await tester.pumpAndSettle();
    // 默认 68.75k/1%/E6
    expect(find.text('并联 · 误差 0.000%'), findsOneWidget);
    expect(find.textContaining('68.75 kΩ'), findsWidgets);

    // 切到 12.5k 预设
    await tester.tap(find.text('12.5k'));
    await tester.pumpAndSettle();
    expect(find.textContaining('12.5 kΩ'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('手机 K 比例页：点预设自动求解，首选与 Python 真源一致', (tester) async {
    await pumpPhone(tester);
    await tester.tap(find.text('K比例'));
    await tester.pumpAndSettle();
    // 默认 4.5/1%（_fmt 显示 19.31；多条并列 4.4900 属正常）
    expect(find.text('R1 = 19.31 kΩ   R2 = 4.3 kΩ'), findsOneWidget);
    expect(find.textContaining('实际比例 4.4900 · 误差 0.000%'), findsWidgets);

    // 切到 2.0：多条结果并列 2.0000，验证存在且无异常
    await tester.tap(find.text('2.0'));
    await tester.pumpAndSettle();
    expect(find.textContaining('实际比例 2.0000'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('手机横屏（800×360dp）：三页点预设可计算，滚动后结果可见且无溢出', (tester) async {
    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const app.DcdcApp());
    await tester.pumpAndSettle();
    // 360dp 高首屏放不下结果卡；先点 5.0V（chip 在首屏内），再滚动验证结果
    expect(find.text('5.0V').hitTestable(), findsOneWidget);
    await tester.tap(find.text('5.0V'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.textContaining('RT 贴 24.81 kΩ'), findsOneWidget);

    await tester.tap(find.text('拆解'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -1500));
    await tester.pumpAndSettle();
    expect(find.text('并联 · 误差 0.000%'), findsOneWidget);

    await tester.tap(find.text('K比例'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('R1 = 19.31 kΩ   R2 = 4.3 kΩ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
