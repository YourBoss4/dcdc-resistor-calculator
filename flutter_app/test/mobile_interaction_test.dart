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
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dcdc_designer/main.dart' as app;
import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(mockZhLocale);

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
    await scrollUntilVisible(tester, find.textContaining('RT 贴 68 kΩ'));
    expect(find.textContaining('RT 贴 68 kΩ'), findsOneWidget);
    expect(find.textContaining('实际输出 3.2727 V'), findsOneWidget);
    expect(find.textContaining('误差 -0.826%'), findsOneWidget);

    // 5.0V 预设（RT 由 33‖100 并联实现，_fmt 显示 24.81）
    await scrollToTop(tester);
    await tester.tap(find.text('5.0V'));
    await tester.pumpAndSettle();
    await scrollUntilVisible(tester, find.textContaining('RT 贴 24.81 kΩ（33 ‖ 100 并联）'));
    expect(find.textContaining('RT 贴 24.81 kΩ（33 ‖ 100 并联）'), findsOneWidget);
    expect(find.textContaining('RB 贴 4.7 kΩ'), findsOneWidget);
    expect(find.textContaining('实际输出 5.0233 V'), findsOneWidget);
    expect(find.textContaining('误差 +0.466%'), findsOneWidget);

    // 1.0V 预设（并联优先：6.8‖33 优于 2.2+3.3 串联）
    await scrollToTop(tester);
    await tester.tap(find.text('1.0V'));
    await tester.pumpAndSettle();
    await scrollUntilVisible(tester, find.textContaining('RT 贴 5.638 kΩ（6.8 ‖ 33 并联）'));
    expect(find.textContaining('RT 贴 5.638 kΩ（6.8 ‖ 33 并联）'), findsOneWidget);
    expect(find.textContaining('RB 贴 22 kΩ'), findsOneWidget);
    expect(find.textContaining('实际输出 1.0050 V'), findsOneWidget);
    expect(find.textContaining('误差 +0.503%'), findsOneWidget);

    // VFB 1.23V 预设（Vout 回到 3.3）
    await scrollToTop(tester);
    await tester.tap(find.text('3.3V'));
    await tester.pumpAndSettle();
    await scrollToTop(tester);
    await tester.tap(find.text('1.23V'));
    await tester.pumpAndSettle();
    await scrollUntilVisible(tester, find.textContaining('RT 贴 8.246 kΩ（10 ‖ 47 并联）'));
    expect(find.textContaining('RT 贴 8.246 kΩ（10 ‖ 47 并联）'), findsOneWidget);
    expect(find.textContaining('RB 贴 4.7 kΩ'), findsOneWidget);
    expect(find.textContaining('实际输出 3.3879 V'), findsOneWidget);
    expect(find.textContaining('误差 +2.663%'), findsOneWidget);
  });

  testWidgets('手机分压页：手动输入非法值防呆，清空后恢复', (tester) async {
    await pumpPhone(tester);
    // 清空 Vout → 结果应消失或提示，不崩溃
    await tester.enterText(find.byType(TextField).first, '');
    await scrollToTop(tester);
    await tester.tap(find.text('开始计算'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // 恢复
    await tester.enterText(find.byType(TextField).first, '12');
    await scrollToTop(tester);
    await tester.tap(find.text('开始计算'));
    await tester.pumpAndSettle();
    await scrollUntilVisible(tester, find.textContaining('RT 贴'));
    expect(find.textContaining('RT 贴'), findsOneWidget);
  });

  testWidgets('手机拆解页：点预设自动拆解，首选配方与 Python 真源一致', (tester) async {
    await pumpPhone(tester);
    await scrollToTop(tester);
    await tester.tap(find.text('拆解'));
    await tester.pumpAndSettle();
    // 默认 68.75k/1%/E6
    expect(find.text('并联 · 误差 0.000%'), findsOneWidget);
    expect(find.textContaining('68.75 kΩ'), findsWidgets);

    // 切到 12.5k 预设
    await scrollToTop(tester);
    await tester.tap(find.text('12.5k'));
    await tester.pumpAndSettle();
    expect(find.textContaining('12.5 kΩ'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('手机 K 比例页：点预设自动求解，首选与 Python 真源一致', (tester) async {
    await pumpPhone(tester);
    await scrollToTop(tester);
    await tester.tap(find.text('K比例'));
    await tester.pumpAndSettle();
    // 默认 4.5/1%（_fmt 显示 19.31；多条并列 4.4900 属正常）
    expect(find.text('R1 = 19.31 kΩ   R2 = 4.3 kΩ'), findsOneWidget);
    await scrollUntilVisible(tester, find.textContaining('实际比例 4.4900 · 误差 0.000%'));
    expect(find.textContaining('实际比例 4.4900 · 误差 0.000%'), findsWidgets);

    // 切到 2.0：多条结果并列 2.0000，验证存在且无异常
    await scrollToTop(tester);
    await tester.tap(find.text('2.0'));
    await tester.pumpAndSettle();
    await scrollUntilVisible(tester, find.textContaining('实际比例 2.0000'));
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
    await scrollToTop(tester);
    await tester.tap(find.text('5.0V'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    await scrollUntilVisible(tester, find.textContaining('RT 贴 24.81 kΩ'));
    expect(find.textContaining('RT 贴 24.81 kΩ'), findsOneWidget);

    await scrollToTop(tester);
    await tester.tap(find.text('拆解'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -1500));
    await tester.pumpAndSettle();
    expect(find.text('并联 · 误差 0.000%'), findsOneWidget);

    await scrollToTop(tester);
    await tester.tap(find.text('K比例'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('R1 = 19.31 kΩ   R2 = 4.3 kΩ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('持久化：首次启动无存储时保持默认输入（E6/E24 双开，不被 false 覆盖）', (tester) async {
    // setUp 已注入空 mock，等价于全新安装
    await pumpPhone(tester);
    await scrollToTop(tester);
    await tester.tap(find.text('拆解'));
    await tester.pumpAndSettle();
    // 默认 68.75k 应能拆解出配方，证明 E6/E24 默认仍为 true
    expect(find.text('并联 · 误差 0.000%'), findsOneWidget);
    // 切到 12.5k 也应有结果（回归：曾因默认值被 false 覆盖导致「暂无匹配」）
    await scrollToTop(tester);
    await tester.tap(find.text('12.5k'));
    await tester.pumpAndSettle();
    expect(find.textContaining('12.5 kΩ'), findsWidgets);
    expect(find.textContaining('暂无匹配'), findsNothing);
  });

  testWidgets('持久化：修改输入后「重启」，输入被恢复', (tester) async {
    await pumpPhone(tester);
    await scrollToTop(tester);
    await tester.tap(find.text('5.0V'));
    await tester.pumpAndSettle();
    await scrollToTop(tester);
    await tester.tap(find.text('47k'));
    await tester.pumpAndSettle();
    // 读回 mock 中的存储，验证已写入
    final p = await SharedPreferences.getInstance();
    expect(p.getString('mobile.dcdc.vout'), '5.0');
    expect(p.getBool('mobile.dcdc.hasRb'), isTrue);
    expect(p.getDouble('mobile.dcdc.rb'), 47.0);

    // 模拟重启：销毁 widget 树后重新挂载，用同一份 mock 存储
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await pumpPhone(tester);
    final voutCtrl = (find.byType(TextField).first.evaluate().single.widget as TextField).controller!;
    expect(voutCtrl.text, '5.0', reason: '重启后 Vout 应恢复为上次输入');
    // 47k 档位 chip 应处于选中态（RB 固定 47k）
    await scrollUntilVisible(tester, find.textContaining('RB 贴 47 kΩ'));
    expect(find.textContaining('RB 贴 47 kΩ'), findsOneWidget);
  });

  testWidgets('复制：分压页「复制当前」与「复制全部」写入剪贴板', (tester) async {
    await pumpPhone(tester);
    String? clip;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clip = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.drag(find.byType(ListView).first, const Offset(0, -800));
    await tester.pumpAndSettle();
    await tester.tap(find.text('复制当前'));
    await tester.pumpAndSettle();
    expect(clip, contains('【DCDC 分压电阻配方】'));
    expect(clip, contains('RT: 68 kΩ'));
    expect(clip, contains('RB: 22 kΩ'));
    expect(find.textContaining('已复制当前方案配方'), findsOneWidget);

    await tester.tap(find.text('复制全部'));
    await tester.pumpAndSettle();
    expect(clip, contains('【DCDC 分压计算结果汇总】'));
    expect(clip, contains('#1 | Vout=3.2727V'));
  });
}
